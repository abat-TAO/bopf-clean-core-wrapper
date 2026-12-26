"! Names the methods of a generated facade. A method name is a verb, an underscore and a subject, e.g. READ_ROOT_ITEM.
"! The plain subject joins the entry's node path and member with underscores; actions and queries use their member
"! alone. An entry whose method name would be longer than 30 characters or is taken gets another subject:
"! Entries with the same subject are told apart, an association by to_ in front of its member, an action or query by its
"! node path. A subject that is too long is shortened to the form of ZCL_BFW_NAME_SHORTENER that the fewest other
"! entries could have as well, so that it does not look like the subject of another entry. A number follows only if
"! that form is taken.
"! Fixed subjects, e.g. aliases or the names a facade had before, stay unchanged and no other entry gets them.
CLASS zcl_bfw_facade_naming DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS maximum_length TYPE i VALUE 30.

    CONSTANTS:
      "! How an entry got its subject
      BEGIN OF namings,
        fixed     TYPE string VALUE `fixed`,
        plain     TYPE string VALUE `plain`,
        "! Another one than the plain subject, which is too long or taken
        automatic TYPE string VALUE `automatic`,
      END OF namings.

    TYPES:
      BEGIN OF entry,
        "! Verbs of the entry's methods in lower case: read, or create, update and delete for a writable node
        verbs            TYPE string_table,
        "! Nodes in lower case from the outermost to the entry's own node, e.g. transportcharges, itemchargeelement
        node_path        TYPE string_table,
        "! Rest of the subject in lower case, e.g. item for an association or by_order_id for an alternative key
        member           TYPE string,
        "! The subject starts with the node path (nodes, associations, alternative keys); otherwise it is the member
        "! alone (actions, queries)
        has_path_subject TYPE abap_bool,
        is_association   TYPE abap_bool,
        "! Subject to keep unchanged; empty = named by ASSIGN
        fixed_subject    TYPE string,
        subject          TYPE string,
        "! One of NAMINGS
        naming           TYPE string,
      END OF entry,
      entries TYPE STANDARD TABLE OF entry WITH EMPTY KEY.

    METHODS constructor.

    "! Subject before any shortening, however long
    METHODS get_plain_subject
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

    "! Method names in lower case, one per verb of the entry
    METHODS get_method_names
      IMPORTING
        entry         TYPE entry
        subject       TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    "! Sets SUBJECT and NAMING of all entries. Their order only decides which of two entries with the same candidate
    "! gets a number.
    METHODS assign
      CHANGING
        entries TYPE entries.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES method_names TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    TYPES:
      BEGIN OF name_count,
        name  TYPE string,
        count TYPE i,
      END OF name_count,
      name_counts TYPE HASHED TABLE OF name_count WITH UNIQUE KEY name.

    TYPES:
      "! An entry while it is named
      BEGIN OF work_entry,
        entry       TYPE entry,
        "! What its whole subject consists of
        parts       TYPE zcl_bfw_name_shortener=>subject_parts,
        "! Its whole subject is taken or shared with another entry
        is_clashing TYPE abap_bool,
        forms       TYPE zcl_bfw_name_shortener=>forms,
        "! Subject it gets unless an entry before it has the same candidate
        candidate   TYPE string,
      END OF work_entry,
      work_entries TYPE STANDARD TABLE OF work_entry WITH EMPTY KEY.

    TYPES:
      "! A form as a possible subject
      BEGIN OF option,
        subject     TYPE string,
        is_taken    TYPE abap_bool,
        "! Entries that could have it, this one included
        entry_count TYPE i,
        quality     TYPE i,
      END OF option,
      options TYPE STANDARD TABLE OF option WITH EMPTY KEY.

    DATA shortener TYPE REF TO zcl_bfw_name_shortener.
    "! Method names given so far
    DATA taken_names TYPE method_names.

    "! Names the entries whose whole subject fits and is not shared; marks the ones that clash
    METHODS keep_whole_subjects
      CHANGING
        work TYPE work_entries.

    METHODS shorten_or_number
      CHANGING
        work TYPE work_entries.

    METHODS get_candidate
      IMPORTING
        work_entry    TYPE work_entry
        counts        TYPE name_counts
      RETURNING
        VALUE(result) TYPE string.

    "! The candidate, with a number if it is taken
    METHODS get_free_subject
      IMPORTING
        entry         TYPE entry
        candidate     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS get_plain_parts
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE zcl_bfw_name_shortener=>subject_parts.

    "! Parts that tell the entry apart from others with the same plain subject
    METHODS get_distinct_parts
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE zcl_bfw_name_shortener=>subject_parts.

    "! Node path and member; the ending of a node is the node itself
    METHODS get_all_parts
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE zcl_bfw_name_shortener=>subject_parts.

    "! Characters that the longest verb leaves for the subject
    METHODS get_maximum_subject_length
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE i.

    METHODS fits
      IMPORTING
        entry         TYPE entry
        subject       TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS is_free
      IMPORTING
        names         TYPE string_table
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS count_names
      IMPORTING
        names  TYPE string_table
      CHANGING
        counts TYPE name_counts.

    METHODS get_highest_count
      IMPORTING
        names         TYPE string_table
        counts        TYPE name_counts
      RETURNING
        VALUE(result) TYPE i.

    METHODS set_subject
      IMPORTING
        subject TYPE string
      CHANGING
        entry   TYPE entry.
ENDCLASS.



CLASS zcl_bfw_facade_naming IMPLEMENTATION.

  METHOD constructor.
    shortener = NEW #( ).
  ENDMETHOD.


  METHOD get_plain_subject.
    result = shortener->join( get_plain_parts( entry ) ).
  ENDMETHOD.


  METHOD get_method_names.
    result = VALUE #( FOR verb IN entry-verbs ( |{ verb }_{ subject }| ) ).
  ENDMETHOD.


  METHOD assign.
    CLEAR taken_names.
    DATA(work) = VALUE work_entries( FOR given IN entries ( entry = VALUE #( BASE given
                                                                             subject = ``
                                                                             naming  = `` )
                                                            parts = get_plain_parts( given ) ) ).
    LOOP AT work ASSIGNING FIELD-SYMBOL(<work>) WHERE entry-fixed_subject IS NOT INITIAL.
      set_subject( EXPORTING subject = <work>-entry-fixed_subject
                   CHANGING  entry   = <work>-entry ).
    ENDLOOP.

    keep_whole_subjects( CHANGING work = work ).
    LOOP AT work ASSIGNING <work> WHERE entry-naming IS INITIAL AND is_clashing = abap_true.
      <work>-parts = get_distinct_parts( <work>-entry ).
    ENDLOOP.
    keep_whole_subjects( CHANGING work = work ).
    shorten_or_number( CHANGING work = work ).
    entries = VALUE #( FOR named IN work ( named-entry ) ).
  ENDMETHOD.


  METHOD keep_whole_subjects.
    DATA counts TYPE name_counts.
    DATA subject TYPE string.
    DATA names TYPE string_table.

    LOOP AT work ASSIGNING FIELD-SYMBOL(<work>).
      subject = shortener->join( <work>-parts ).
      " A named entry leaves its whole subject to others; one that is too long counts, because nobody can have it
      IF <work>-entry-naming IS INITIAL OR fits( entry   = <work>-entry
                                                 subject = subject ) = abap_false.
        count_names( EXPORTING names  = get_method_names( entry   = <work>-entry
                                                          subject = subject )
                     CHANGING  counts = counts ).
      ENDIF.
    ENDLOOP.

    " A subject that two entries share stays with neither of them
    LOOP AT work ASSIGNING <work> WHERE entry-naming IS INITIAL.
      subject = shortener->join( <work>-parts ).
      names = get_method_names( entry   = <work>-entry
                                subject = subject ).
      <work>-is_clashing = xsdbool( is_free( names ) = abap_false
                                 OR get_highest_count( names  = names
                                                       counts = counts ) > 1 ).
      IF <work>-is_clashing = abap_false AND fits( entry   = <work>-entry
                                                   subject = subject ) = abap_true.
        set_subject( EXPORTING subject = subject
                     CHANGING  entry   = <work>-entry ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD shorten_or_number.
    DATA counts TYPE name_counts.

    IF NOT line_exists( work[ entry-naming = `` ] ).
      RETURN.
    ENDIF.

    " The named entries count as well: a form that could stand for one of them would mislead
    LOOP AT work ASSIGNING FIELD-SYMBOL(<work>).
      <work>-forms = shortener->get_forms( parts          = <work>-parts
                                           maximum_length = get_maximum_subject_length( <work>-entry ) ).
      LOOP AT <work>-forms ASSIGNING FIELD-SYMBOL(<form>).
        count_names( EXPORTING names  = get_method_names( entry   = <work>-entry
                                                          subject = <form>-text )
                     CHANGING  counts = counts ).
      ENDLOOP.
    ENDLOOP.

    " All entries choose before the first one is named: if two want the same form, the second one gets a number and not
    " a slightly different form that looks like the first one
    LOOP AT work ASSIGNING <work> WHERE entry-naming IS INITIAL.
      <work>-candidate = get_candidate( work_entry = <work>
                                        counts     = counts ).
    ENDLOOP.
    LOOP AT work ASSIGNING <work> WHERE entry-naming IS INITIAL.
      set_subject( EXPORTING subject = get_free_subject( entry     = <work>-entry
                                                         candidate = <work>-candidate )
                   CHANGING  entry   = <work>-entry ).
    ENDLOOP.
  ENDMETHOD.


  METHOD get_candidate.
    DATA options TYPE options.
    DATA names TYPE string_table.

    " A whole subject that fits but is taken needs a number, not a shorter form
    result = shortener->join( work_entry-parts ).
    IF fits( entry   = work_entry-entry
             subject = result ) = abap_true.
      RETURN.
    ENDIF.

    LOOP AT work_entry-forms ASSIGNING FIELD-SYMBOL(<form>).
      names = get_method_names( entry   = work_entry-entry
                                subject = <form>-text ).
      INSERT VALUE #( subject     = <form>-text
                      is_taken    = xsdbool( is_free( names ) = abap_false )
                      entry_count = get_highest_count( names  = names
                                                       counts = counts )
                      quality     = <form>-quality ) INTO TABLE options.
    ENDLOOP.
    " Sorting by the subject as well gives equally good forms the same order in every run
    SORT options BY is_taken entry_count quality DESCENDING subject.
    result = options[ 1 ]-subject.
  ENDMETHOD.


  METHOD get_free_subject.
    DATA(maximum_subject_length) = get_maximum_subject_length( entry ).
    " The entry that has the candidate without a number counts as the first
    DATA(number) = 1.
    result = candidate.
    WHILE is_free( get_method_names( entry   = entry
                                     subject = result ) ) = abap_false.
      number = number + 1.
      result = shortener->cut( text           = candidate
                               maximum_length = maximum_subject_length - strlen( |_{ number }| ) ) && |_{ number }|.
    ENDWHILE.
  ENDMETHOD.


  METHOD get_plain_parts.
    result = COND #( WHEN entry-has_path_subject = abap_true
                     THEN get_all_parts( entry )
                     ELSE VALUE #( ending = entry-member ) ).
  ENDMETHOD.


  METHOD get_distinct_parts.
    result = get_all_parts( entry ).
    IF entry-is_association = abap_true.
      result-ending = |to_{ result-ending }|.
    ENDIF.
  ENDMETHOD.


  METHOD get_all_parts.
    DATA(last_node) = lines( entry-node_path ).
    DATA(own_node) = VALUE string( entry-node_path[ last_node ] OPTIONAL ).
    DATA(outer_nodes) = concat_lines_of( table = VALUE string_table( FOR node IN entry-node_path TO last_node - 1
                                                                     ( node ) )
                                         sep   = `_` ).
    result = COND #( WHEN entry-member IS INITIAL
                     THEN VALUE #( outer_nodes = outer_nodes
                                   ending      = own_node )
                     ELSE VALUE #( outer_nodes = outer_nodes
                                   own_node    = own_node
                                   ending      = entry-member ) ).
  ENDMETHOD.


  METHOD get_maximum_subject_length.
    DATA(verb_length) = REDUCE i( INIT length = 0
                                  FOR verb IN entry-verbs
                                  NEXT length = nmax( val1 = length
                                                      val2 = strlen( verb ) ) ).
    result = maximum_length - verb_length - 1.
  ENDMETHOD.


  METHOD fits.
    result = xsdbool( strlen( subject ) <= get_maximum_subject_length( entry ) ).
  ENDMETHOD.


  METHOD is_free.
    LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
      IF line_exists( taken_names[ table_line = <name> ] ).
        RETURN.
      ENDIF.
    ENDLOOP.
    result = abap_true.
  ENDMETHOD.


  METHOD count_names.
    FIELD-SYMBOLS <count> TYPE name_count.

    LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
      ASSIGN counts[ name = <name> ] TO <count>.
      IF sy-subrc = 0.
        <count>-count = <count>-count + 1.
      ELSE.
        INSERT VALUE #( name  = <name>
                        count = 1 ) INTO TABLE counts.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_highest_count.
    result = REDUCE i( INIT highest = 0
                       FOR name IN names
                       NEXT highest = nmax( val1 = highest
                                            val2 = VALUE i( counts[ name = name ]-count OPTIONAL ) ) ).
  ENDMETHOD.


  METHOD set_subject.
    entry-subject = subject.
    entry-naming = COND #( WHEN entry-fixed_subject IS NOT INITIAL THEN namings-fixed
                           WHEN get_plain_subject( entry ) = subject THEN namings-plain
                           ELSE namings-automatic ).
    DATA(names) = get_method_names( entry   = entry
                                    subject = subject ).
    " Two fixed subjects may give the same name; the generator reports that
    LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
      INSERT <name> INTO TABLE taken_names.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
