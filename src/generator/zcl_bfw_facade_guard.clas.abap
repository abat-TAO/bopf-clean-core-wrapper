"! Keeps objects out of a facade that would not exist everywhere the facade goes. Customer objects, i.e. names with Y
"! or Z, only get into a facade that is one itself; objects of a local package ($...) only get into a facade of a
"! local package. An entry counts as a customer object if a customer enhancement added it to the business object or to
"! one of its dependent objects, or if its class, one of its types or a part of its name starts with Y or Z. Names that
"! a business object of SAP or a partner uses itself, such as YARD_TASK in Yard Logistics, do not count.
CLASS zcl_bfw_facade_guard DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      "! What a facade uses when it gets methods for an entry of a business object
      BEGIN OF entry,
        "! Name in the business object, e.g. ROOT.DELIVER
        name        TYPE string,
        "! Keys that lead to the enhancement that added the entry, see SELECTABLE_NAME of ZCL_BFW_METADATA; empty if
        "! nothing is known about it
        origin_keys TYPE /bobf/t_frw_key,
        "! Class behind an association, action or query, if it has one
        class_name  TYPE string,
        "! Dictionary types in the signatures of the methods
        type_names  TYPE string_table,
      END OF entry.

    "! @parameter package | Package of a new class; an existing class keeps its package
    METHODS constructor
      IMPORTING
        facade_name TYPE csequence
        package     TYPE csequence.

    "! @parameter result | Why the entry must stay out of the facade; empty if the facade may use it
    METHODS get_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES entry_names TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    TYPES:
      BEGIN OF customer_entry,
        entry_key TYPE /bobf/conf_key,
        "! Business object or enhancement with Y or Z that defines the entry
        definer   TYPE string,
      END OF customer_entry,
      customer_entries TYPE SORTED TABLE OF customer_entry WITH NON-UNIQUE KEY entry_key.

    TYPES:
      BEGIN OF local_object,
        name    TYPE string,
        package TYPE string,
      END OF local_object,
      local_objects TYPE SORTED TABLE OF local_object WITH NON-UNIQUE KEY name.

    DATA facade_name TYPE string.
    "! Names with Y or Z that are no customer objects; only read if the facade must not use customer objects
    DATA standard_names TYPE entry_names.
    "! What customers added to business objects; only read if the facade must not use it
    DATA refused_customer_entries TYPE customer_entries.
    "! Classes and types in local packages; only read if the facade must not use them
    DATA refused_local_objects TYPE local_objects.

    METHODS is_local_facade
      IMPORTING
        package       TYPE csequence
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS read_standard_names
      RETURNING
        VALUE(result) TYPE entry_names.

    METHODS read_customer_entries
      RETURNING
        VALUE(result) TYPE customer_entries.

    METHODS read_local_objects
      RETURNING
        VALUE(result) TYPE local_objects.

    METHODS get_customer_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

    "! @parameter result | Business objects and enhancements with Y or Z that the origin keys of an entry lead to
    METHODS get_customer_definers
      IMPORTING
        origin_keys   TYPE /bobf/t_frw_key
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_local_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

    METHODS is_customer_object
      IMPORTING
        name          TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.
ENDCLASS.



CLASS zcl_bfw_facade_guard IMPLEMENTATION.

  METHOD constructor.
    me->facade_name = to_upper( facade_name ).
    IF is_customer_object( me->facade_name ) = abap_false.
      standard_names = read_standard_names( ).
      refused_customer_entries = read_customer_entries( ).
    ENDIF.
    IF is_local_facade( package ) = abap_false.
      refused_local_objects = read_local_objects( ).
    ENDIF.
  ENDMETHOD.


  METHOD get_problem.
    IF is_customer_object( facade_name ) = abap_false.
      result = get_customer_problem( entry ).
    ENDIF.
    IF result IS INITIAL.
      result = get_local_problem( entry ).
    ENDIF.
  ENDMETHOD.


  METHOD is_local_facade.
    DATA(class_name) = CONV tadir-obj_name( facade_name ).
    SELECT SINGLE devclass FROM tadir
      WHERE pgmid    = 'R3TR'
        AND object   = 'CLAS'
        AND obj_name = @class_name
      INTO @DATA(facade_package).
    IF sy-subrc <> 0.
      facade_package = package.
    ENDIF.
    result = xsdbool( facade_package CP '$*' ).
  ENDMETHOD.


  METHOD read_standard_names.
    " NAME is the business object that defines the entry, or the enhancement that adds it
    SELECT node_name AS entry_name FROM /bobf/obm_node
        WHERE ( node_name LIKE 'Y%' OR node_name LIKE 'Z%' )
          AND name NOT LIKE 'Y%'
          AND name NOT LIKE 'Z%'
      UNION
      SELECT assoc_name AS entry_name FROM /bobf/obm_assoc
        WHERE ( assoc_name LIKE 'Y%' OR assoc_name LIKE 'Z%' )
          AND name NOT LIKE 'Y%'
          AND name NOT LIKE 'Z%'
      UNION
      SELECT altkey_name AS entry_name FROM /bobf/obm_altkey
        WHERE ( altkey_name LIKE 'Y%' OR altkey_name LIKE 'Z%' )
          AND name NOT LIKE 'Y%'
          AND name NOT LIKE 'Z%'
      UNION
      SELECT act_name AS entry_name FROM /bobf/act_list
        WHERE ( act_name LIKE 'Y%' OR act_name LIKE 'Z%' )
          AND name NOT LIKE 'Y%'
          AND name NOT LIKE 'Z%'
      UNION
      SELECT query_name AS entry_name FROM /bobf/obm_query
        WHERE ( query_name LIKE 'Y%' OR query_name LIKE 'Z%' )
          AND name NOT LIKE 'Y%'
          AND name NOT LIKE 'Z%'
      INTO TABLE @result.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.


  METHOD read_customer_entries.
    " NAME is the business object that defines the entry, or the enhancement that adds it
    SELECT node_key AS entry_key, name AS definer FROM /bobf/obm_node
        WHERE name LIKE 'Y%' OR name LIKE 'Z%'
      UNION
      SELECT assoc_key AS entry_key, name AS definer FROM /bobf/obm_assoc
        WHERE name LIKE 'Y%' OR name LIKE 'Z%'
      UNION
      SELECT altkey_key AS entry_key, name AS definer FROM /bobf/obm_altkey
        WHERE name LIKE 'Y%' OR name LIKE 'Z%'
      UNION
      SELECT act_key AS entry_key, name AS definer FROM /bobf/act_list
        WHERE name LIKE 'Y%' OR name LIKE 'Z%'
      UNION
      SELECT query_key AS entry_key, name AS definer FROM /bobf/obm_query
        WHERE name LIKE 'Y%' OR name LIKE 'Z%'
      INTO TABLE @result.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.


  METHOD read_local_objects.
    " A class and a dictionary type cannot have the same name, so the name alone identifies an object
    SELECT obj_name, devclass FROM tadir
      WHERE pgmid    = 'R3TR'
        AND object   IN ( 'CLAS', 'DTEL', 'TABL', 'TTYP' )
        AND devclass LIKE '$%'
      INTO TABLE @result.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.


  METHOD get_customer_problem.
    SPLIT entry-name AT `.` INTO TABLE DATA(name_parts).
    DATA(object_names) = VALUE string_table(
                           ( LINES OF FILTER #( name_parts EXCEPT IN standard_names WHERE table_line = table_line ) )
                           ( LINES OF get_customer_definers( entry-origin_keys ) )
                           ( entry-class_name )
                           ( LINES OF entry-type_names ) ).
    LOOP AT object_names ASSIGNING FIELD-SYMBOL(<object_name>).
      IF is_customer_object( <object_name> ) = abap_true.
        result = |{ <object_name> } is a customer object (Y or Z), which { facade_name } must not use|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_customer_definers.
    result = VALUE #( FOR origin_key IN origin_keys
                      FOR customer_entry IN refused_customer_entries WHERE ( entry_key = origin_key-key )
                      ( customer_entry-definer ) ).
  ENDMETHOD.


  METHOD get_local_problem.
    DATA(object_names) = VALUE string_table( ( entry-class_name )
                                             ( LINES OF entry-type_names ) ).
    LOOP AT object_names ASSIGNING FIELD-SYMBOL(<object_name>).
      IF line_exists( refused_local_objects[ name = <object_name> ] ).
        result = |{ <object_name> } is in the local package | &&
                 |{ refused_local_objects[ name = <object_name> ]-package } | &&
                 |and would not be transported with { facade_name }|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD is_customer_object.
    result = xsdbool( name CP 'Y*' OR name CP 'Z*' ).
  ENDMETHOD.
ENDCLASS.
