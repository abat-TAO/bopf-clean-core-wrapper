"! Shortens the subject of a facade method, i.e. its name without the verb, so that every part stays recognizable.
"! A part appears whole, cut at its end or as its beginning and last word, always with at least three characters; only
"! the outer nodes may be missing. GET_FORMS returns all forms that fit, and ZCL_BFW_FACADE_NAMING chooses one.
CLASS zcl_bfw_name_shortener DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      "! Parts of a subject in lower case; an empty one is left out
      BEGIN OF subject_parts,
        "! Nodes above the own node, joined with underscores, e.g. transportcharges_internal
        outer_nodes TYPE string,
        "! Node of the association, alternative key, action or query, e.g. chargeitem
        own_node    TYPE string,
        "! The association, alternative key, action or query, e.g. to_root; for a node the node itself
        ending      TYPE string,
      END OF subject_parts.

    TYPES:
      BEGIN OF form,
        text    TYPE string,
        "! Only comparable with other forms of the same subject: the higher, the more the form says
        quality TYPE i,
      END OF form,
      forms TYPE HASHED TABLE OF form WITH UNIQUE KEY text.

    "! The whole subject
    METHODS join
      IMPORTING
        parts         TYPE subject_parts
      RETURNING
        VALUE(result) TYPE string.

    "! Beginning of a text with at most MAXIMUM_LENGTH characters; no underscore stays at its end
    METHODS cut
      IMPORTING
        text           TYPE string
        maximum_length TYPE i
      RETURNING
        VALUE(result)  TYPE string.

    "! Forms of a subject with at most MAXIMUM_LENGTH characters; the ending takes the room that the nodes leave
    METHODS get_forms
      IMPORTING
        parts          TYPE subject_parts
        maximum_length TYPE i
      RETURNING
        VALUE(result)  TYPE forms.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! Characters that a shortened part keeps at least
    CONSTANTS minimum_part_length TYPE i VALUE 3.

    CONSTANTS:
      "! Highest quality of a part by the way it is shortened
      BEGIN OF qualities,
        whole         TYPE i VALUE 1000,
        "! e.g. calc_transportation_ch
        beginning     TYPE i VALUE 900,
        "! Beginning and last word, e.g. calc_transport_charges
        and_last_word TYPE i VALUE 850,
        missing       TYPE i VALUE 0,
      END OF qualities.

    CONSTANTS:
      "! The ending says most about a method, the outer nodes least
      BEGIN OF weights,
        outer_nodes TYPE i VALUE 1,
        own_node    TYPE i VALUE 2,
        ending      TYPE i VALUE 4,
      END OF weights.

    "! Forms of the outer nodes, which may also be missing or show only their last word, e.g. internal
    METHODS get_outer_node_forms
      IMPORTING
        outer_nodes   TYPE string
      RETURNING
        VALUE(result) TYPE forms.

    "! Forms of a part of every length
    METHODS get_part_forms
      IMPORTING
        part          TYPE string
      RETURNING
        VALUE(result) TYPE forms.

    "! The whole part if it fits, otherwise its longest beginning and its longest beginning with the last word; none if
    "! the room is too small
    METHODS get_longest_forms
      IMPORTING
        part           TYPE string
        maximum_length TYPE i
      RETURNING
        VALUE(result)  TYPE forms.

    "! Text after the last underscore; empty if there is none
    METHODS get_last_word
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS get_quality
      IMPORTING
        highest_quality TYPE i
        visible_length  TYPE i
        full_length     TYPE i
      RETURNING
        VALUE(result)   TYPE i.

    "! Adds a form, or raises the quality of the same text
    METHODS add_form
      IMPORTING
        text    TYPE string
        quality TYPE i
      CHANGING
        forms   TYPE forms.
ENDCLASS.



CLASS zcl_bfw_name_shortener IMPLEMENTATION.

  METHOD join.
    DATA(nodes) = COND string( WHEN parts-outer_nodes IS INITIAL OR parts-own_node IS INITIAL
                               THEN |{ parts-outer_nodes }{ parts-own_node }|
                               ELSE |{ parts-outer_nodes }_{ parts-own_node }| ).
    result = COND #( WHEN nodes IS INITIAL OR parts-ending IS INITIAL
                     THEN |{ nodes }{ parts-ending }|
                     ELSE |{ nodes }_{ parts-ending }| ).
  ENDMETHOD.


  METHOD cut.
    DATA(length) = nmax( val1 = 0
                         val2 = nmin( val1 = maximum_length
                                      val2 = strlen( text ) ) ).
    result = shift_right( val = substring( val = text
                                           len = length )
                          sub = `_` ).
  ENDMETHOD.


  METHOD get_forms.
    DATA nodes TYPE string.
    DATA ending_length TYPE i.

    DATA(outer_node_forms) = get_outer_node_forms( parts-outer_nodes ).
    DATA(own_node_forms) = get_part_forms( parts-own_node ).
    LOOP AT outer_node_forms ASSIGNING FIELD-SYMBOL(<outer_nodes>).
      LOOP AT own_node_forms ASSIGNING FIELD-SYMBOL(<own_node>).
        nodes = join( VALUE #( outer_nodes = <outer_nodes>-text
                               own_node    = <own_node>-text ) ).
        ending_length = COND #( WHEN nodes IS INITIAL THEN maximum_length
                                ELSE maximum_length - strlen( nodes ) - 1 ).
        LOOP AT get_longest_forms( part           = parts-ending
                                   maximum_length = ending_length ) ASSIGNING FIELD-SYMBOL(<ending>).
          add_form( EXPORTING text    = join( VALUE #( outer_nodes = nodes
                                                       ending      = <ending>-text ) )
                              quality = weights-outer_nodes * <outer_nodes>-quality
                                      + weights-own_node * <own_node>-quality
                                      + weights-ending * <ending>-quality
                    CHANGING  forms   = result ).
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_outer_node_forms.
    result = get_part_forms( outer_nodes ).
    add_form( EXPORTING text    = ``
                        quality = qualities-missing
              CHANGING  forms   = result ).

    DATA(last_word) = get_last_word( outer_nodes ).
    DATA(length) = minimum_part_length.
    WHILE strlen( last_word ) >= length.
      add_form( EXPORTING text    = cut( text           = last_word
                                         maximum_length = length )
                          quality = get_quality( highest_quality = qualities-and_last_word
                                                 visible_length  = length
                                                 full_length     = strlen( last_word ) )
                CHANGING  forms   = result ).
      length = length + 1.
    ENDWHILE.
  ENDMETHOD.


  METHOD get_part_forms.
    " A part with fewer characters than the minimum has only one form, the whole part
    DATA(length) = nmin( val1 = minimum_part_length
                         val2 = strlen( part ) ).
    WHILE strlen( part ) >= length.
      LOOP AT get_longest_forms( part           = part
                                 maximum_length = length ) ASSIGNING FIELD-SYMBOL(<form>).
        add_form( EXPORTING text    = <form>-text
                            quality = <form>-quality
                  CHANGING  forms   = result ).
      ENDLOOP.
      length = length + 1.
    ENDWHILE.
  ENDMETHOD.


  METHOD get_longest_forms.
    DATA(part_length) = strlen( part ).
    IF part_length <= maximum_length.
      result = VALUE #( ( text    = part
                          quality = qualities-whole ) ).
      RETURN.
    ENDIF.

    DATA(beginning) = cut( text           = part
                           maximum_length = maximum_length ).
    IF strlen( beginning ) >= minimum_part_length.
      add_form( EXPORTING text    = beginning
                          quality = get_quality( highest_quality = qualities-beginning
                                                 visible_length  = strlen( beginning )
                                                 full_length     = part_length )
                CHANGING  forms   = result ).
    ENDIF.

    DATA(last_word) = get_last_word( part ).
    beginning = cut( text           = substring_before( val = part
                                                        sub = `_`
                                                        occ = -1 )
                     maximum_length = maximum_length - strlen( last_word ) - 1 ).
    IF last_word IS INITIAL OR strlen( beginning ) < minimum_part_length.
      RETURN.
    ENDIF.
    DATA(both_ends) = |{ beginning }_{ last_word }|.
    add_form( EXPORTING text    = both_ends
                        quality = get_quality( highest_quality = qualities-and_last_word
                                               visible_length  = strlen( both_ends )
                                               full_length     = part_length )
              CHANGING  forms   = result ).
  ENDMETHOD.


  METHOD get_last_word.
    result = substring_after( val = text
                              sub = `_`
                              occ = -1 ).
  ENDMETHOD.


  METHOD get_quality.
    " The first characters say most about a part and each further one adds less, so the root spreads the room over the
    " parts instead of giving all of it to one
    DATA(visible_share) = CONV decfloat34( visible_length ) / full_length.
    result = highest_quality * sqrt( visible_share ).
  ENDMETHOD.


  METHOD add_form.
    ASSIGN forms[ text = text ] TO FIELD-SYMBOL(<known>).
    IF sy-subrc <> 0.
      INSERT VALUE #( text    = text
                      quality = quality ) INTO TABLE forms.
    ELSEIF <known>-quality < quality.
      <known>-quality = quality.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
