"! Enhancements of classic BOPF business objects and what they added, read from the tables of the BOPF configuration.
"! An enhancement has a name of its own, e.g. OINSC_TD_TOR_ENH for the business object /SCMTMS/TOR, and can be enhanced
"! again. If the name starts with Y or Z, it is a customer enhancement; all others come from SAP or a partner.
CLASS zcl_bfw_enhancements DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF enhancement,
        name            TYPE string,
        "! Business object or enhancement that it enhances
        enhanced_object TYPE string,
        package         TYPE string,
        "! The name starts with Y or Z
        is_customer     TYPE abap_bool,
      END OF enhancement,
      enhancements TYPE SORTED TABLE OF enhancement WITH UNIQUE KEY name.

    "! @parameter business_objects | The business object of a facade and those of its dependent objects
    METHODS constructor
      IMPORTING
        business_objects TYPE string_table.

    METHODS get_customer_enhancements
      RETURNING
        VALUE(result) TYPE enhancements.

    "! Enhancements that added an entry
    "! @parameter origin_keys | Keys that lead to them, see SELECTABLE_NAME of ZCL_BFW_METADATA
    "! @parameter result      | Empty if the business object itself defines the entry
    METHODS get_origins
      IMPORTING
        origin_keys   TYPE /bobf/t_frw_key
      RETURNING
        VALUE(result) TYPE enhancements.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF added_entry,
        entry_key   TYPE /bobf/conf_key,
        enhancement TYPE string,
      END OF added_entry,
      added_entries TYPE SORTED TABLE OF added_entry WITH NON-UNIQUE KEY entry_key.

    DATA known_enhancements TYPE enhancements.
    "! Nodes, associations, alternative keys, actions and queries that the known enhancements added
    DATA enhancement_entries TYPE added_entries.

    METHODS read_enhancements
      IMPORTING
        business_objects TYPE string_table
      RETURNING
        VALUE(result)    TYPE enhancements.

    METHODS read_enhancement_entries
      RETURNING
        VALUE(result) TYPE added_entries.
ENDCLASS.



CLASS zcl_bfw_enhancements IMPLEMENTATION.

  METHOD constructor.
    known_enhancements = read_enhancements( business_objects ).
    IF known_enhancements IS NOT INITIAL.
      enhancement_entries = read_enhancement_entries( ).
    ENDIF.
  ENDMETHOD.


  METHOD get_customer_enhancements.
    result = VALUE #( FOR known IN known_enhancements WHERE ( is_customer = abap_true ) ( known ) ).
  ENDMETHOD.


  METHOD get_origins.
    LOOP AT origin_keys ASSIGNING FIELD-SYMBOL(<origin_key>).
      LOOP AT enhancement_entries ASSIGNING FIELD-SYMBOL(<enhancement_entry>) WHERE entry_key = <origin_key>-key.
        " Several keys can lead to the same enhancement; the unique key keeps it once
        INSERT known_enhancements[ name = <enhancement_entry>-enhancement ] INTO TABLE result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD read_enhancements.
    " Few rows, so the enhancements of all business objects are read once instead of level by level
    SELECT enhancement~bo_name AS name, enhancement~super_bo_name AS enhanced_object, tadir~devclass AS package
      FROM /bobf/obm_bo AS enhancement
        LEFT OUTER JOIN tadir
          ON tadir~pgmid = 'R3TR' AND tadir~object = 'BOBX' AND tadir~obj_name = enhancement~bo_name
      WHERE enhancement~extension = @abap_true
      ORDER BY enhancement~bo_name
      INTO TABLE @DATA(all_enhancements).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(enhanced_objects) = business_objects.
    LOOP AT enhanced_objects ASSIGNING FIELD-SYMBOL(<enhanced_object>).
      LOOP AT all_enhancements ASSIGNING FIELD-SYMBOL(<enhancement>) WHERE enhanced_object = <enhanced_object>.
        INSERT VALUE #( name            = <enhancement>-name
                        enhanced_object = <enhancement>-enhanced_object
                        package         = <enhancement>-package
                        is_customer     = xsdbool( <enhancement>-name CP 'Y*' OR <enhancement>-name CP 'Z*' ) )
               INTO TABLE result.
        " Like BOPF, also find the enhancements of an enhancement
        IF sy-subrc = 0.
          INSERT CONV #( <enhancement>-name ) INTO TABLE enhanced_objects.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD read_enhancement_entries.
    TYPES name_range TYPE RANGE OF /bobf/obm_name.

    DATA(names) = VALUE name_range( FOR known IN known_enhancements ( sign   = 'I'
                                                                      option = 'EQ'
                                                                      low    = known-name ) ).
    SELECT node_key AS entry_key, name AS enhancement FROM /bobf/obm_node
        WHERE extension = @abap_true AND name IN @names
      UNION
      SELECT assoc_key AS entry_key, name AS enhancement FROM /bobf/obm_assoc
        WHERE extension = @abap_true AND name IN @names
      UNION
      SELECT altkey_key AS entry_key, name AS enhancement FROM /bobf/obm_altkey
        WHERE extension = @abap_true AND name IN @names
      UNION
      SELECT act_key AS entry_key, name AS enhancement FROM /bobf/act_list
        WHERE extension = @abap_true AND name IN @names
      UNION
      SELECT query_key AS entry_key, name AS enhancement FROM /bobf/obm_query
        WHERE extension = @abap_true AND name IN @names
      INTO TABLE @result.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
