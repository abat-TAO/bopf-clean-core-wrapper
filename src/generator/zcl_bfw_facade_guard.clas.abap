"! Keeps objects out of a facade that would not exist everywhere the facade goes. What a customer enhancement added to
"! the business object or to one of its dependent objects only gets into a facade that includes this enhancement. Other
"! customer objects only get into a facade that is one itself: a business object, a class, a type or a part of a name
"! with Y or Z, unless a business object of SAP or a partner uses the name, such as YARD_TASK in Yard Logistics.
"! Objects of a local package ($...) only get into a facade of a local package.
CLASS zcl_bfw_facade_guard DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      "! What a facade uses when it gets methods for an entry of a business object
      BEGIN OF entry,
        "! Name in the business object, e.g. ROOT.DELIVER
        name            TYPE string,
        "! Enhancements that added the entry or the node it belongs to; empty if the business object defines both
        enhancements    TYPE zcl_bfw_enhancements=>enhancements,
        "! Business object that defines the dependent object of the entry; empty if it belongs to none
        business_object TYPE string,
        "! Class behind an association, action or query, if it has one
        class_name      TYPE string,
        "! Dictionary types that the methods need
        type_names      TYPE string_table,
      END OF entry.

    "! @parameter package | Package of a new class; an existing class keeps its package
    METHODS constructor
      IMPORTING
        facade_name TYPE csequence
        package     TYPE csequence.

    "! Lets the facade use what these customer enhancements added; what any other one added stays out
    METHODS include_enhancements
      IMPORTING
        names TYPE string_table.

    "! @parameter result | Why the entry must stay out of the facade; empty if the facade may use it
    METHODS get_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES name_set TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.

    TYPES:
      BEGIN OF local_object,
        name    TYPE string,
        package TYPE string,
      END OF local_object,
      local_objects TYPE SORTED TABLE OF local_object WITH NON-UNIQUE KEY name.

    DATA facade_name TYPE string.
    "! The facade is in a local package
    DATA is_local TYPE abap_bool.
    DATA included_enhancements TYPE string_table.
    "! Names with Y or Z that are no customer objects; only read if the facade must not use customer objects
    DATA standard_names TYPE name_set.
    "! Classes and types in local packages; only read if the facade must not use them
    DATA refused_local_objects TYPE local_objects.

    METHODS is_local_facade
      IMPORTING
        package       TYPE csequence
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS read_standard_names
      RETURNING
        VALUE(result) TYPE name_set.

    METHODS read_local_objects
      RETURNING
        VALUE(result) TYPE local_objects.

    METHODS get_enhancement_problem
      IMPORTING
        enhancements  TYPE zcl_bfw_enhancements=>enhancements
      RETURNING
        VALUE(result) TYPE string.

    METHODS get_customer_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

    METHODS get_local_problem
      IMPORTING
        entry         TYPE entry
      RETURNING
        VALUE(result) TYPE string.

    METHODS describe_local_object
      IMPORTING
        name          TYPE string
        package       TYPE string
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
    ENDIF.
    is_local = is_local_facade( package ).
    IF is_local = abap_false.
      refused_local_objects = read_local_objects( ).
    ENDIF.
  ENDMETHOD.


  METHOD include_enhancements.
    INSERT LINES OF names INTO TABLE included_enhancements.
  ENDMETHOD.


  METHOD get_problem.
    result = get_enhancement_problem( entry-enhancements ).
    " What an included customer enhancement added has classes, types and names with Y or Z itself
    IF result IS INITIAL
        AND is_customer_object( facade_name ) = abap_false
        AND NOT line_exists( entry-enhancements[ is_customer = abap_true ] ).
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


  METHOD get_enhancement_problem.
    LOOP AT enhancements ASSIGNING FIELD-SYMBOL(<enhancement>).
      IF is_local = abap_false AND <enhancement>-package CP '$*'.
        result = describe_local_object( name    = <enhancement>-name
                                        package = <enhancement>-package ).
      ELSEIF <enhancement>-is_customer = abap_true
          AND NOT line_exists( included_enhancements[ table_line = <enhancement>-name ] ).
        result = |added by the customer enhancement { <enhancement>-name }, which is not included|.
      ENDIF.
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_customer_problem.
    SPLIT entry-name AT `.` INTO TABLE DATA(name_parts).
    DATA(object_names) = VALUE string_table(
                           ( LINES OF FILTER #( name_parts EXCEPT IN standard_names WHERE table_line = table_line ) )
                           ( entry-business_object )
                           ( entry-class_name )
                           ( LINES OF entry-type_names ) ).
    LOOP AT object_names ASSIGNING FIELD-SYMBOL(<object_name>).
      IF is_customer_object( <object_name> ) = abap_true.
        result = |{ <object_name> } is a customer object (Y or Z), which { facade_name } must not use|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_local_problem.
    DATA(object_names) = VALUE string_table( ( entry-class_name )
                                             ( LINES OF entry-type_names ) ).
    LOOP AT object_names ASSIGNING FIELD-SYMBOL(<object_name>).
      IF line_exists( refused_local_objects[ name = <object_name> ] ).
        result = describe_local_object( name    = <object_name>
                                        package = refused_local_objects[ name = <object_name> ]-package ).
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD describe_local_object.
    result = |{ name } is in the local package { package } and would not be transported with { facade_name }|.
  ENDMETHOD.


  METHOD is_customer_object.
    result = xsdbool( name CP 'Y*' OR name CP 'Z*' ).
  ENDMETHOD.
ENDCLASS.
