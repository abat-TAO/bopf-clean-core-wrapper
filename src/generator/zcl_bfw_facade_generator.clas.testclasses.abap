CLASS ltcl_facade_generator DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS business_object_name TYPE string VALUE `/BOBF/DEMO_SALES_ORDER`.

    DATA generator TYPE REF TO zcl_bfw_facade_generator.

    METHODS setup.
    METHODS build_facade
      IMPORTING
        selection_lines TYPE string_table
      RETURNING
        VALUE(result)   TYPE zcl_bfw_facade_generator=>facade.

    METHODS selection_is_normalized FOR TESTING.
    METHODS missing_name_is_rejected FOR TESTING.
    METHODS unknown_kind_is_rejected FOR TESTING.
    METHODS association_requires_dot FOR TESTING.
    METHODS root_facade_has_identity FOR TESTING.
    METHODS constructor_calls_factory FOR TESTING.
    METHODS selection_method_is_static FOR TESTING.
    METHODS root_read_has_typed_keys FOR TESTING.
    METHODS item_create_changes_rows FOR TESTING.
    METHODS item_update_has_field_filter FOR TESTING.
    METHODS item_delete_has_keys FOR TESTING.
    METHODS associations_use_target_types FOR TESTING.
    METHODS short_text_assoc_has_filter FOR TESTING.
    METHODS item_association_omits_filter FOR TESTING.
    METHODS dependent_nodes_are_qualified FOR TESTING.
    METHODS short_text_read_is_typed FOR TESTING.
    METHODS alternative_key_has_values FOR TESTING.
    METHODS aliases_keep_descriptions FOR TESTING.
    METHODS query_has_optional_filters FOR TESTING.
    METHODS query_forwards_read_options FOR TESTING.
    METHODS deliver_has_parameters FOR TESTING.
    METHODS archive_omits_parameters FOR TESTING.
    METHODS unknown_node_is_reported FOR TESTING.
    METHODS unknown_bo_is_reported FOR TESTING.
    METHODS long_class_name_is_rejected FOR TESTING.
    METHODS long_method_name_is_reported FOR TESTING.
    METHODS duplicate_methods_are_reported FOR TESTING.
    METHODS entry_error_allows_other_nodes FOR TESTING.
    METHODS selection_source_round_trips FOR TESTING.
    METHODS marker_identifies_generated FOR TESTING.
ENDCLASS.



CLASS ltcl_facade_generator IMPLEMENTATION.

  METHOD setup.
    " Given a fresh generator using the real classic BOPF configuration
    generator = NEW #( ).
  ENDMETHOD.


  METHOD build_facade.
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `zcl_bfw_order_facade`
                  selection       = selection_lines
        IMPORTING facade          = result
                  errors          = DATA(errors) ).
    cl_abap_unit_assert=>assert_initial( errors ).
  ENDMETHOD.


  METHOD selection_is_normalized.
    " Given mixed case, extra blanks, aliases and empty lines
    DATA(selection_lines) = VALUE string_table( ( `  NoDe   rOoT  =  HeAdEr  ` )
                                                ( `` )
                                                ( `   ` )
                                                ( `  WrItAbLe_NoDe  iTeM = ItEmS  ` )
                                                ( ` Association  root.item = OrderItems ` )
                                                ( ` node root_text ` ) ).

    " When parsing the selection
    generator->parse_selection(
        EXPORTING selection = selection_lines
        IMPORTING entries   = DATA(entries)
                  errors    = DATA(errors) ).

    " Then names are uppercase, kinds and aliases lowercase, and blank lines disappear
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_equals(
        act = entries
        exp = VALUE zcl_bfw_facade_generator=>selection_entries(
            ( kind = `node`          name = `ROOT`      alias = `header` )
            ( kind = `writable_node` name = `ITEM`      alias = `items` )
            ( kind = `association`   name = `ROOT.ITEM` alias = `orderitems` )
            ( kind = `node`          name = `ROOT_TEXT` ) ) ).
  ENDMETHOD.


  METHOD missing_name_is_rejected.
    " Given a kind without its required name
    DATA(selection_lines) = VALUE string_table( ( `node` ) ).

    " When parsing the incomplete line
    generator->parse_selection(
        EXPORTING selection = selection_lines
        IMPORTING entries   = DATA(entries)
                  errors    = DATA(errors) ).

    " Then the line contributes one error and no entry
    cl_abap_unit_assert=>assert_initial( entries ).
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Line "node" does not have the form: kind name [= alias]` ) ) ).
  ENDMETHOD.


  METHOD unknown_kind_is_rejected.
    " Given a name with an unsupported kind
    DATA(selection_lines) = VALUE string_table( ( `table ROOT` ) ).

    " When parsing the unsupported line
    generator->parse_selection(
        EXPORTING selection = selection_lines
        IMPORTING entries   = DATA(entries)
                  errors    = DATA(errors) ).

    " Then the line contributes one error and no entry
    cl_abap_unit_assert=>assert_initial( entries ).
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Line "table ROOT": unknown kind table` ) ) ).
  ENDMETHOD.


  METHOD association_requires_dot.
    " Given an association without a node.member name
    DATA(selection_lines) = VALUE string_table( ( `association ROOT` ) ).

    " When parsing the unqualified association
    generator->parse_selection(
        EXPORTING selection = selection_lines
        IMPORTING entries   = DATA(entries)
                  errors    = DATA(errors) ).

    " Then the line contributes one error and no entry
    cl_abap_unit_assert=>assert_initial( entries ).
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Line "association ROOT": association needs a name of the form node.name` ) ) ).
  ENDMETHOD.


  METHOD root_facade_has_identity.
    " Given lowercase names surrounded by blanks
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When building a root facade from the real configuration
    generator->build(
        EXPORTING business_object = `  /bobf/demo_sales_order  `
                  class_name      = `  zcl_bfw_order_facade  `
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then the normalized identity and private engine describe the sales-order facade
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-class_name
        exp = `ZCL_BFW_ORDER_FACADE` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-business_object
        exp = business_object_name ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-description
        exp = `Generated facade of /BOBF/DEMO_SALES_ORDER` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-attributes
        exp = VALUE zcl_bfw_facade_generator=>facade_attributes(
            ( name           = `ENGINE`
              interface_name = `ZIF_BFW_BUSINESS_OBJECT` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        act = lines( facade-methods )
        exp = 3 ).
  ENDMETHOD.


  METHOD constructor_calls_factory.
    " Given a selection containing the root node
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When building its facade
    DATA(facade) = build_facade( selection_lines ).

    " Then the instance constructor obtains exactly the selected business object
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `CONSTRUCTOR` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `CONSTRUCTOR`
            description = `Business object /BOBF/DEMO_SALES_ORDER`
            source      = VALUE #( ( `    engine = zcl_bfw_factory=>get_business_object( ``/BOBF/DEMO_SALES_ORDER`` ).` ) ) ) ).
  ENDMETHOD.


  METHOD selection_method_is_static.
    " Given two selections whose names and alias need normalization
    DATA(selection_lines) = VALUE string_table( ( ` NoDe root ` )
                                                ( ` node root_text = TeXtS ` ) ).

    " When building the selection method
    DATA(facade) = build_facade( selection_lines ).

    " Then a static method returns STRING_TABLE and stores the marker before the exact selection source
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `GET_SELECTION` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `GET_SELECTION`
            description = `Selection the class was generated from`
            is_static   = abap_true
            parameters  = VALUE #( ( name      = `RESULT`
                                     direction = 'R'
                                     type_name = `STRING_TABLE` ) )
            source      = VALUE #( ( |    { zcl_bfw_facade_generator=>marker }| )
                                   ( `    result = VALUE #( ( ``node ROOT`` )` )
                                   ( `                      ( ``node ROOT_TEXT = texts`` ) ).` ) ) ) ).
  ENDMETHOD.


  METHOD root_read_has_typed_keys.
    " Given a root-node selection
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When building its read method
    DATA(facade) = build_facade( selection_lines ).

    " Then BOPF keys are converted and the aligned engine call returns the configured root table
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `READ_ROOT`
            description = `Node ROOT`
            parameters  = VALUE #( ( name      = `KEYS`
                                     direction = 'I'
                                     type_name = `/BOBF/T_FRW_KEY` )
                                   ( name      = `RESULT`
                                     direction = 'R'
                                     type_name = `/BOBF/T_DEMO_SALES_ORDER_HDR_K` ) )
            source      = VALUE #( ( `    engine->read( EXPORTING node = ``ROOT``` )
                                   ( `                            keys = CORRESPONDING #( keys )` )
                                   ( `                  IMPORTING rows = result ).` ) ) ) ).
  ENDMETHOD.


  METHOD item_create_changes_rows.
    " Given a writable node with an alias
    DATA(selection_lines) = VALUE string_table( ( `writable_node ITEM = items` ) ).

    " When building its create method
    DATA(facade) = build_facade( selection_lines ).

    " Then rows are changing, outputs are typed, and engine failed keys are converted after the exact call
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `CREATE_ITEMS` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `CREATE_ITEMS`
            description = `Node ITEM`
            parameters  = VALUE #( ( name      = `FAILED_KEYS`
                                     direction = 'E'
                                     type_name = `/BOBF/T_FRW_KEY` )
                                   ( name      = `MESSAGES`
                                     direction = 'E'
                                     type_name = `ZIF_BFW_BUSINESS_OBJECT=>MESSAGES` )
                                   ( name      = `ROWS`
                                     direction = 'C'
                                     type_name = `/BOBF/T_DEMO_SALES_ORDER_ITM_K` ) )
            source      = VALUE #( ( `    DATA engine_failed_keys TYPE zif_bfw_business_object=>keys.` )
                                   ( `` )
                                   ( `    engine->create( EXPORTING node        = ``ITEM``` )
                                   ( `                    IMPORTING failed_keys = engine_failed_keys` )
                                   ( `                              messages    = messages` )
                                   ( `                    CHANGING  rows        = rows ).` )
                                   ( `    failed_keys = CORRESPONDING #( engine_failed_keys ).` ) ) ) ).
  ENDMETHOD.


  METHOD item_update_has_field_filter.
    " Given a writable item selection
    DATA(selection_lines) = VALUE string_table( ( `writable_node ITEM = items` ) ).

    " When building its update method
    DATA(facade) = build_facade( selection_lines ).

    " Then only CHANGED_FIELDS is optional and rows remain an importing item table
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `UPDATE_ITEMS` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name      = `ROWS`
              direction = 'I'
              type_name = `/BOBF/T_DEMO_SALES_ORDER_ITM_K` )
            ( name        = `CHANGED_FIELDS`
              direction   = 'I'
              type_name   = `ZIF_BFW_BUSINESS_OBJECT=>FIELD_NAMES`
              is_optional = abap_true )
            ( name      = `FAILED_KEYS`
              direction = 'E'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `MESSAGES`
              direction = 'E'
              type_name = `ZIF_BFW_BUSINESS_OBJECT=>MESSAGES` ) ) ).
  ENDMETHOD.


  METHOD item_delete_has_keys.
    " Given a writable item selection
    DATA(selection_lines) = VALUE string_table( ( `writable_node ITEM = items` ) ).

    " When building its delete method
    DATA(facade) = build_facade( selection_lines ).

    " Then required keys are importing and the failure and message outputs have their public types
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `DELETE_ITEMS` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name      = `KEYS`
              direction = 'I'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `FAILED_KEYS`
              direction = 'E'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `MESSAGES`
              direction = 'E'
              type_name = `ZIF_BFW_BUSINESS_OBJECT=>MESSAGES` ) ) ).
  ENDMETHOD.


  METHOD associations_use_target_types.
    " Given local, cross-BO and dependent-object associations
    DATA(selection_lines) = VALUE string_table( ( `association ROOT.ITEM` )
                                                ( `association ROOT.CUSTOMER_ROOT` )
                                                ( `association ROOT.ROOT_LONG_TEXT` ) ).

    " When building all three association readers
    DATA(facade) = build_facade( selection_lines ).

    " Then each returning parameter uses the target configuration rather than the source root type
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_ITEM` ]-parameters[ name = `RESULT` ]
        exp = VALUE zcl_bfw_facade_generator=>method_parameter(
            name      = `RESULT`
            direction = 'R'
            type_name = `/BOBF/T_DEMO_SALES_ORDER_ITM_K` ) ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_CUSTOMER_ROOT` ]-parameters[ name = `RESULT` ]
        exp = VALUE zcl_bfw_facade_generator=>method_parameter(
            name      = `RESULT`
            direction = 'R'
            type_name = `/BOBF/T_DEMO_CUSTOMER_HDR_K` ) ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_ROOT_LONG_TEXT` ]-parameters[ name = `RESULT` ]
        exp = VALUE zcl_bfw_facade_generator=>method_parameter(
            name      = `RESULT`
            direction = 'R'
            type_name = `/BOBF/T_DEMO_LONGTEXT_HDR_K` ) ).
  ENDMETHOD.


  METHOD short_text_assoc_has_filter.
    " Given the parameterized ROOT.ROOT_TEXT association
    DATA(selection_lines) = VALUE string_table( ( `association ROOT.ROOT_TEXT` ) ).

    " When building its association reader
    DATA(facade) = build_facade( selection_lines ).

    " Then the optional language filter has the configured type and is passed to the engine
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_ROOT_TEXT` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `READ_ROOT_ROOT_TEXT`
            description = `Association ROOT.ROOT_TEXT`
            parameters  = VALUE #( ( name      = `KEYS`
                                     direction = 'I'
                                     type_name = `/BOBF/T_FRW_KEY` )
                                   ( name        = `FILTER`
                                     direction   = 'I'
                                     type_name   = `/BOBF/S_DEMO_LANGUAGE_CODE`
                                     is_optional = abap_true )
                                   ( name      = `RESULT`
                                     direction = 'R'
                                     type_name = `/BOBF/T_DEMO_SHORT_TEXT_K` ) )
            source      = VALUE #( ( `    engine->read_by_association( EXPORTING node        = ``ROOT``` )
                                   ( `                                           association = ``ROOT_TEXT``` )
                                   ( `                                           keys        = CORRESPONDING #( keys )` )
                                   ( `                                           filter      = filter` )
                                   ( `                                 IMPORTING rows        = result ).` ) ) ) ).
  ENDMETHOD.


  METHOD item_association_omits_filter.
    " Given ROOT.ITEM without association parameters
    DATA(selection_lines) = VALUE string_table( ( `association ROOT.ITEM` ) ).

    " When building its association reader
    DATA(facade) = build_facade( selection_lines ).

    " Then neither the signature nor the engine call contains a filter
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_ITEM` ]
        exp = VALUE zcl_bfw_facade_generator=>facade_method(
            name        = `READ_ROOT_ITEM`
            description = `Association ROOT.ITEM`
            parameters  = VALUE #( ( name      = `KEYS`
                                     direction = 'I'
                                     type_name = `/BOBF/T_FRW_KEY` )
                                   ( name      = `RESULT`
                                     direction = 'R'
                                     type_name = `/BOBF/T_DEMO_SALES_ORDER_ITM_K` ) )
            source      = VALUE #( ( `    engine->read_by_association( EXPORTING node        = ``ROOT``` )
                                   ( `                                           association = ``ITEM``` )
                                   ( `                                           keys        = CORRESPONDING #( keys )` )
                                   ( `                                 IMPORTING rows        = result ).` ) ) ) ).
  ENDMETHOD.


  METHOD dependent_nodes_are_qualified.
    " Given the delegated long-text root and its qualified child
    DATA(selection_lines) = VALUE string_table( ( `node ROOT_LONG_TEXT` )
                                                ( `node ROOT_LONG_TEXT.CONTENT` ) ).

    " When building readers for both dependent-object nodes
    DATA(facade) = build_facade( selection_lines ).

    " Then dots become underscores in method names and each node retains its own table type
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_LONG_TEXT` ]-parameters[ name = `RESULT` ]-type_name
        exp = `/BOBF/T_DEMO_LONGTEXT_HDR_K` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_LONG_TEXT_CONTENT` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name      = `KEYS`
              direction = 'I'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `RESULT`
              direction = 'R'
              type_name = `/BOBF/T_DEMO_LONGTEXT_ITEM_K` ) ) ).
  ENDMETHOD.


  METHOD short_text_read_is_typed.
    " Given the sales order's short-text node
    DATA(selection_lines) = VALUE string_table( ( `node ROOT_TEXT` ) ).

    " When building its reader
    DATA(facade) = build_facade( selection_lines ).

    " Then its returning type comes from the short-text configuration
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_TEXT` ]-parameters[ name = `RESULT` ]
        exp = VALUE zcl_bfw_facade_generator=>method_parameter(
            name      = `RESULT`
            direction = 'R'
            type_name = `/BOBF/T_DEMO_SHORT_TEXT_K` ) ).
  ENDMETHOD.


  METHOD alternative_key_has_values.
    " Given the root's ORDER_ID alternative key
    DATA(selection_lines) = VALUE string_table( ( `alternative_key ROOT.ORDER_ID` ) ).

    " When building its conversion method
    DATA(facade) = build_facade( selection_lines ).

    " Then VALUES imports the configured alternative-key table and RESULT returns sales-order roots
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_BY_ORDER_ID` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name      = `VALUES`
              direction = 'I'
              type_name = `/BOBF/T_DEMO_SALES_ORDER_ID` )
            ( name      = `RESULT`
              direction = 'R'
              type_name = `/BOBF/T_DEMO_SALES_ORDER_HDR_K` ) ) ).
  ENDMETHOD.


  METHOD aliases_keep_descriptions.
    " Given the same alternative key, action and query with and without aliases
    DATA(selection_lines) = VALUE string_table( ( `alternative_key ROOT.ORDER_ID` )
                                                ( `action ROOT.DELIVER` )
                                                ( `query ROOT.SELECT_ALL` ) ).
    DATA(aliased_lines) = VALUE string_table( ( `alternative_key ROOT.ORDER_ID = by_id` )
                                              ( `action ROOT.DELIVER = ship` )
                                              ( `query ROOT.SELECT_ALL = all_orders` ) ).

    " When building both facades
    DATA(facade) = build_facade( selection_lines ).
    DATA(aliased_facade) = build_facade( aliased_lines ).

    " Then each description identifies the original entry under either method name
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `READ_ROOT_BY_ORDER_ID` ]-description
        exp = `Alternative key ROOT.ORDER_ID` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `EXECUTE_DELIVER` ]-description
        exp = `Action ROOT.DELIVER` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `QUERY_SELECT_ALL` ]-description
        exp = `Query ROOT.SELECT_ALL` ).
    cl_abap_unit_assert=>assert_equals(
        act = aliased_facade-methods[ name = `READ_BY_ID` ]-description
        exp = `Alternative key ROOT.ORDER_ID` ).
    cl_abap_unit_assert=>assert_equals(
        act = aliased_facade-methods[ name = `EXECUTE_SHIP` ]-description
        exp = `Action ROOT.DELIVER` ).
    cl_abap_unit_assert=>assert_equals(
        act = aliased_facade-methods[ name = `QUERY_ALL_ORDERS` ]-description
        exp = `Query ROOT.SELECT_ALL` ).
  ENDMETHOD.


  METHOD query_has_optional_filters.
    " Given both configured root queries
    DATA(selection_lines) = VALUE string_table( ( `query ROOT.SELECT_ALL` )
                                                ( `query ROOT.SELECT_BY_ELEMENTS` ) ).
    DATA(expected_parameters) = VALUE zcl_bfw_facade_generator=>method_parameters(
        ( name        = `SELECTION_PARAMETERS`
          direction   = 'I'
          type_name   = `ZIF_BFW_BUSINESS_OBJECT=>SELECTION_PARAMETERS`
          is_optional = abap_true )
        ( name        = `FILTER_KEYS`
          direction   = 'I'
          type_name   = `/BOBF/T_FRW_KEY`
          is_optional = abap_true )
        ( name          = `MAXIMUM_ROWS`
          direction     = 'I'
          type_name     = `I`
          default_value = `0` )
        ( name        = `SORTING`
          direction   = 'I'
          type_name   = `ZIF_BFW_BUSINESS_OBJECT=>SORTING`
          is_optional = abap_true )
        ( name        = `PAGING`
          direction   = 'I'
          type_name   = `ZIF_BFW_BUSINESS_OBJECT=>PAGING`
          is_optional = abap_true )
        ( name      = `RESULT`
          direction = 'R'
          type_name = `/BOBF/T_DEMO_SALES_ORDER_HDR_K` ) ).

    " When building their query methods
    DATA(facade) = build_facade( selection_lines ).

    " Then filters are optional, the row limit defaults to zero and results use the root table
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `QUERY_SELECT_ALL` ]-parameters
        exp = expected_parameters ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `QUERY_SELECT_BY_ELEMENTS` ]-parameters
        exp = expected_parameters ).
  ENDMETHOD.


  METHOD query_forwards_read_options.
    " Given the element-filter query with the optional read options
    DATA(selection_lines) = VALUE string_table( ( `query ROOT.SELECT_BY_ELEMENTS` ) ).

    " When building its query method
    DATA(facade) = build_facade( selection_lines ).

    " Then filter keys are converted and selection, limit, sorting and paging reach the engine
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `QUERY_SELECT_BY_ELEMENTS` ]-source
        exp = VALUE string_table(
            ( `    engine->query( EXPORTING node                 = ``ROOT``` )
            ( `                             query                = ``SELECT_BY_ELEMENTS``` )
            ( `                             selection_parameters = selection_parameters` )
            ( `                             filter_keys          = CORRESPONDING #( filter_keys )` )
            ( `                             maximum_rows         = maximum_rows` )
            ( `                             sorting              = sorting` )
            ( `                             paging               = paging` )
            ( `                   IMPORTING rows                 = result ).` ) ) ).
  ENDMETHOD.


  METHOD deliver_has_parameters.
    " Given the configured DELIVER action with parameters and no result
    DATA(selection_lines) = VALUE string_table( ( `action ROOT.DELIVER` ) ).

    " When building its action method
    DATA(facade) = build_facade( selection_lines ).

    " Then keys and parameters are optional and only failure keys and messages are exported
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `EXECUTE_DELIVER` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name        = `KEYS`
              direction   = 'I'
              type_name   = `/BOBF/T_FRW_KEY`
              is_optional = abap_true )
            ( name        = `PARAMETERS`
              direction   = 'I'
              type_name   = `/BOBF/S_DEMO_SALES_ORDER_HDR_D`
              is_optional = abap_true )
            ( name      = `FAILED_KEYS`
              direction = 'E'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `MESSAGES`
              direction = 'E'
              type_name = `ZIF_BFW_BUSINESS_OBJECT=>MESSAGES` ) ) ).
  ENDMETHOD.


  METHOD archive_omits_parameters.
    " Given the configured ARCHIVE action without parameters or a result
    DATA(selection_lines) = VALUE string_table( ( `action ROOT.ARCHIVE` ) ).

    " When building its action method
    DATA(facade) = build_facade( selection_lines ).

    " Then neither PARAMETERS nor ROWS occurs in the signature
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ name = `EXECUTE_ARCHIVE` ]-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name        = `KEYS`
              direction   = 'I'
              type_name   = `/BOBF/T_FRW_KEY`
              is_optional = abap_true )
            ( name      = `FAILED_KEYS`
              direction = 'E'
              type_name = `/BOBF/T_FRW_KEY` )
            ( name      = `MESSAGES`
              direction = 'E'
              type_name = `ZIF_BFW_BUSINESS_OBJECT=>MESSAGES` ) ) ).
  ENDMETHOD.


  METHOD unknown_node_is_reported.
    " Given a syntactically valid node name absent from the configuration
    DATA(selection_lines) = VALUE string_table( ( `node MISSING_NODE` ) ).

    " When building the facade
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then one contextual error is returned and only the two scaffold methods remain
    cl_abap_unit_assert=>assert_equals(
        act = lines( errors )
        exp = 1 ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( errors[ 1 ] CP 'node MISSING_NODE: *' )
        exp = abap_true ).
    cl_abap_unit_assert=>assert_equals(
        act = lines( facade-methods )
        exp = 2 ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( line_exists( facade-methods[ name = `READ_MISSING_NODE` ] ) )
        exp = abap_false ).
  ENDMETHOD.


  METHOD unknown_bo_is_reported.
    " Given a business object that does not exist
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When the factory cannot resolve its configuration
    generator->build(
        EXPORTING business_object = `ZBFW_UNKNOWN_BUSINESS_OBJECT`
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then an error identifies the missing business object and no facade is produced
    cl_abap_unit_assert=>assert_equals(
        act = lines( errors )
        exp = 1 ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( errors[ 1 ] CS `ZBFW_UNKNOWN_BUSINESS_OBJECT` )
        exp = abap_true ).
    cl_abap_unit_assert=>assert_initial( facade ).
  ENDMETHOD.


  METHOD long_class_name_is_rejected.
    " Given a class name just beyond the thirty-character limit
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When validating the requested class name
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `Z123456789012345678901234567890`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then validation returns its exact error before producing a facade
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Class name Z123456789012345678901234567890 must have 1 to 30 characters` ) ) ).
    cl_abap_unit_assert=>assert_initial( facade ).
  ENDMETHOD.


  METHOD long_method_name_is_reported.
    " Given an alias whose READ_ method name has thirty-one characters
    DATA(selection_lines) = VALUE string_table( ( `node ROOT = abcdefghijklmnopqrstuvwxyz` ) ).

    " When checking the generated method names
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then the overlong method is reported without hiding the model
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Method name READ_ABCDEFGHIJKLMNOPQRSTUVWXYZ is longer than 30 characters; shorten its alias` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( line_exists( facade-methods[ name = `READ_ABCDEFGHIJKLMNOPQRSTUVWXYZ` ] ) )
        exp = abap_true ).
  ENDMETHOD.


  METHOD duplicate_methods_are_reported.
    " Given two different nodes with the same method alias
    DATA(selection_lines) = VALUE string_table( ( `node ROOT = rows` )
                                                ( `node ITEM = rows` ) ).

    " When checking the generated method names
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then the collision is reported even though both entries resolve to valid nodes
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Method name READ_ROWS is generated twice; change the alias of one of its entries` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        act = lines( facade-methods )
        exp = 4 ).
  ENDMETHOD.


  METHOD entry_error_allows_other_nodes.
    " Given valid nodes before and after an unknown node
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` )
                                                ( `node MISSING_NODE` )
                                                ( `node ITEM` ) ).

    " When one entry fails during metadata resolution
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  selection       = selection_lines
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors) ).

    " Then both valid entries still contribute methods and only the unknown node contributes an error
    cl_abap_unit_assert=>assert_equals(
        act = lines( errors )
        exp = 1 ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( errors[ 1 ] CP 'node MISSING_NODE: *' )
        exp = abap_true ).
    cl_abap_unit_assert=>assert_equals(
        act = lines( facade-methods )
        exp = 4 ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( line_exists( facade-methods[ name = `READ_ROOT` ] ) )
        exp = abap_true ).
    cl_abap_unit_assert=>assert_equals(
        act = xsdbool( line_exists( facade-methods[ name = `READ_ITEM` ] ) )
        exp = abap_true ).
  ENDMETHOD.


  METHOD selection_source_round_trips.
    " Given a built facade with mixed-case selections, an alias and empty lines
    DATA(facade) = build_facade( VALUE #( ( ` NoDe  root ` )
                                         ( `` )
                                         ( ` Association root.item = ItEmS ` )
                                         ( `   ` )
                                         ( ` Query root.select_by_elements ` ) ) ).

    " When reading the generated GET_SELECTION source
    DATA(selection_lines) = generator->get_selection_from_source( facade-methods[ name = `GET_SELECTION` ]-source ).

    " Then the normalized lines preserve order and aliases without empty entries
    cl_abap_unit_assert=>assert_equals(
        act = selection_lines
        exp = VALUE string_table( ( `node ROOT` )
                                  ( `association ROOT.ITEM = items` )
                                  ( `query ROOT.SELECT_BY_ELEMENTS` ) ) ).
  ENDMETHOD.


  METHOD marker_identifies_generated.
    " Given generated source, empty source and source without the marker
    DATA(facade) = build_facade( VALUE #( ( `node ROOT` ) ) ).
    DATA(empty_source_lines) = VALUE string_table( ).
    DATA(unmarked_source_lines) = VALUE string_table( ( `    result = VALUE #( ( ``node ROOT`` ) ).` ) ).

    " When recognizing the three method bodies
    DATA(generated) = generator->is_generated_source( facade-methods[ name = `GET_SELECTION` ]-source ).
    DATA(empty_generated) = generator->is_generated_source( empty_source_lines ).
    DATA(unmarked_generated) = generator->is_generated_source( unmarked_source_lines ).

    " Then only the body starting with the generator marker is recognized
    cl_abap_unit_assert=>assert_equals(
        act = generated
        exp = abap_true ).
    cl_abap_unit_assert=>assert_equals(
        act = empty_generated
        exp = abap_false ).
    cl_abap_unit_assert=>assert_equals(
        act = unmarked_generated
        exp = abap_false ).
  ENDMETHOD.
ENDCLASS.



CLASS ltcl_build_with_guard DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES directory_entries TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.

    CONSTANTS business_object_name TYPE string VALUE `/BOBF/DEMO_SALES_ORDER`.
    CONSTANTS local_class_problem TYPE string
      VALUE `/BOBF/CL_DEMO_SAM_SALES_ORDER is in the local package $TMP and would not be transported with ZCL_ORDER_FACADE`.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.
    DATA generator TYPE REF TO zcl_bfw_facade_generator.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS insert_local_action_class.

    METHODS pattern_skips_local_actions FOR TESTING.
    METHODS explicit_local_action_fails FOR TESTING.
    METHODS local_facade_keeps_actions FOR TESTING.
    METHODS local_node_type_is_rejected FOR TESTING.
    METHODS namespace_allows_demo_entries FOR TESTING.
    METHODS customer_bo_is_rejected FOR TESTING.
ENDCLASS.



CLASS ltcl_build_with_guard IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'TADIR' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.


  METHOD setup.
    environment->clear_doubles( ).
    generator = NEW #( ).
  ENDMETHOD.


  METHOD insert_local_action_class.
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid    = 'R3TR'
          object   = 'CLAS'
          obj_name = '/BOBF/CL_DEMO_SAM_SALES_ORDER'
          devclass = '$TMP' ) ) ).
  ENDMETHOD.


  METHOD pattern_skips_local_actions.
    " Given the shared class of ARCHIVE and DELIVER in $TMP
    insert_local_action_class( ).

    " When a transportable facade selects all root actions by pattern
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_ORDER_FACADE`
                  package         = `ZORDER`
                  selection       = VALUE #( ( `action ROOT.*` ) )
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors)
                  notes           = DATA(notes) ).

    " Then both actions are omitted and each omission is explained in the notes
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_ARCHIVE` ] ) )
        msg = `EXECUTE_ARCHIVE must be omitted` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_DELIVER` ] ) )
        msg = `EXECUTE_DELIVER must be omitted` ).
    cl_abap_unit_assert=>assert_equals(
        act = notes-left_out
        exp = VALUE string_table( ( |action ROOT.ARCHIVE: { local_class_problem }| )
                                  ( |action ROOT.DELIVER: { local_class_problem }| ) ) ).
  ENDMETHOD.


  METHOD explicit_local_action_fails.
    " Given the class behind DELIVER in $TMP
    insert_local_action_class( ).

    " When a transportable facade selects DELIVER explicitly
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_ORDER_FACADE`
                  package         = `ZORDER`
                  selection       = VALUE #( ( `action ROOT.DELIVER` ) )
        IMPORTING errors          = DATA(errors)
                  notes           = DATA(notes) ).

    " Then the local class causes one error and no omission note
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( |action ROOT.DELIVER: { local_class_problem }| ) ) ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
  ENDMETHOD.


  METHOD local_facade_keeps_actions.
    " Given the shared class of ARCHIVE and DELIVER in $TMP
    insert_local_action_class( ).

    " When a local facade selects all root actions by pattern
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_ORDER_FACADE`
                  package         = `$TMP`
                  selection       = VALUE #( ( `action ROOT.*` ) )
        IMPORTING facade          = DATA(facade)
                  errors          = DATA(errors)
                  notes           = DATA(notes) ).

    " Then both methods are generated and nothing is left out
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_ARCHIVE` ] ) )
        msg = `EXECUTE_ARCHIVE must be generated` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_DELIVER` ] ) )
        msg = `EXECUTE_DELIVER must be generated` ).
  ENDMETHOD.


  METHOD local_node_type_is_rejected.
    " Given the root node's table type in $TMP
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid    = 'R3TR'
          object   = 'TTYP'
          obj_name = '/BOBF/T_DEMO_SALES_ORDER_HDR_K'
          devclass = '$TMP' ) ) ).

    " When a transportable facade selects the root node explicitly
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `ZCL_ORDER_FACADE`
                  package         = `ZORDER`
                  selection       = VALUE #( ( `node ROOT` ) )
        IMPORTING errors          = DATA(errors) ).

    " Then the only error identifies the local type in the method signature
    cl_abap_unit_assert=>assert_equals(
        act = lines( errors )
        exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp(
        act = errors[ 1 ]
        exp = `*/BOBF/T_DEMO_SALES_ORDER_HDR_K*` ).
  ENDMETHOD.


  METHOD namespace_allows_demo_entries.
    " Given an empty object directory and patterns covering the sales order
    DATA(selection_lines) = VALUE string_table( ( `node *` )
                                                ( `association *` )
                                                ( `alternative_key *` )
                                                ( `action *` )
                                                ( `query *` ) ).

    " When building a transportable facade in a namespace
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = `/ABCD/CL_ORDER_FACADE`
                  package         = `/ABCD/ORDER`
                  selection       = selection_lines
        IMPORTING errors          = DATA(errors)
                  notes           = DATA(notes) ).

    " Then no entry is left out because of its namespace or package
    cl_abap_unit_assert=>assert_initial( errors ).
    LOOP AT notes-left_out ASSIGNING FIELD-SYMBOL(<reason>).
      cl_abap_unit_assert=>assert_char_np(
          act = <reason>
          exp = `*customer object*` ).
      cl_abap_unit_assert=>assert_char_np(
          act = <reason>
          exp = `*local package*` ).
    ENDLOOP.
  ENDMETHOD.


  METHOD customer_bo_is_rejected.
    " Given a customer business object that does not exist
    DATA(selection_lines) = VALUE string_table( ( `node ROOT` ) ).

    " When requesting a facade in a namespace with both names in lower case
    generator->build(
        EXPORTING business_object = `zorder`
                  class_name      = `/abcd/cl_order_facade`
                  package         = `/ABCD/ORDER`
                  selection       = selection_lines
        IMPORTING errors          = DATA(errors) ).

    " Then the customer name is rejected before the configuration lookup
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `ZORDER is a customer object (Y or Z), which /ABCD/CL_ORDER_FACADE must not use` ) ) ).
  ENDMETHOD.
ENDCLASS.



CLASS ltcl_build_with_enhancement DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES directory_entries TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.

    CONSTANTS business_object_name TYPE string VALUE `/BOBF/DEMO_SALES_ORDER`.
    CONSTANTS deliver_problem TYPE string
      VALUE `action ROOT.DELIVER: added by the customer enhancement ZENH_ORDER, which is not included`.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.
    DATA generator TYPE REF TO zcl_bfw_facade_generator.
    DATA facade TYPE zcl_bfw_facade_generator=>facade.
    DATA errors TYPE string_table.
    DATA notes TYPE zcl_bfw_facade_generator=>generation_notes.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS build_facade
      IMPORTING
        selection_lines TYPE string_table
        class_name      TYPE string DEFAULT `/ABCD/CL_ORDER_FACADE`
        package         TYPE string DEFAULT `/ABCD/ORDER`.
    METHODS assert_delivery_left_out.
    METHODS assert_delivery_generated.
    METHODS assert_order_enhancement
      IMPORTING
        enhancements TYPE zcl_bfw_enhancements=>enhancements.
    METHODS get_used_enhancements
      IMPORTING
        selection     TYPE string_table
      RETURNING
        VALUE(result) TYPE zcl_bfw_enhancements=>enhancements.

    METHODS pattern_skips_enhanced_action FOR TESTING.
    METHODS explicit_enhanced_action_fails FOR TESTING.
    METHODS z_facade_skips_enhanced_action FOR TESTING.
    METHODS name_includes_pattern_match FOR TESTING.
    METHODS name_enables_explicit_action FOR TESTING.
    METHODS star_includes_pattern_match FOR TESTING.
    METHODS star_enables_explicit_action FOR TESTING.
    METHODS prefix_includes_pattern_match FOR TESTING.
    METHODS prefix_enables_explicit_action FOR TESTING.
    METHODS exclusion_overrides_wildcard FOR TESTING.
    METHODS exclusion_includes_nothing FOR TESTING.
    METHODS unrelated_exclusion_adds_none FOR TESTING.
    METHODS item_associations_are_left_out FOR TESTING.
    METHODS explicit_item_is_rejected FOR TESTING.
    METHODS inclusion_allows_item FOR TESTING.
    METHODS inclusion_allows_item_assocs FOR TESTING.
    METHODS unknown_enhancement_fails FOR TESTING.
    METHODS unmatched_pattern_fails FOR TESTING.
    METHODS enhancement_lines_round_trip FOR TESTING.
    METHODS lowercase_bo_finds_enhancement FOR TESTING.
    METHODS unknown_bo_raises_access FOR TESTING.
    METHODS action_uses_enhancement FOR TESTING.
    METHODS association_uses_node_origin FOR TESTING.
    METHODS shared_enhancement_occurs_once FOR TESTING.
    METHODS archive_uses_no_enhancement FOR TESTING.
    METHODS pattern_uses_no_enhancement FOR TESTING.
    METHODS excluded_action_uses_none FOR TESTING.
    METHODS empty_selection_uses_none FOR TESTING.
ENDCLASS.



CLASS ltcl_build_with_enhancement IMPLEMENTATION.

  METHOD class_setup.
    DATA actions TYPE STANDARD TABLE OF /bobf/act_list WITH EMPTY KEY.
    DATA business_objects TYPE STANDARD TABLE OF /bobf/obm_bo WITH EMPTY KEY.
    DATA nodes TYPE STANDARD TABLE OF /bobf/obm_node WITH EMPTY KEY.

    " BOPF reads these tables too, so copy its complete configuration before creating the doubles
    SELECT FROM /bobf/act_list
      FIELDS *
      ORDER BY PRIMARY KEY
      INTO TABLE @actions.
    cl_abap_unit_assert=>assert_subrc( msg = `The BOPF action configuration must be available` ).
    SELECT FROM /bobf/obm_bo
      FIELDS *
      ORDER BY PRIMARY KEY
      INTO TABLE @business_objects.
    cl_abap_unit_assert=>assert_subrc( msg = `The BOPF business objects must be available` ).
    SELECT FROM /bobf/obm_node
      FIELDS *
      ORDER BY PRIMARY KEY
      INTO TABLE @nodes.
    cl_abap_unit_assert=>assert_subrc( msg = `The BOPF nodes must be available` ).

    " Leave SUPER_BO_KEY initial so BOPF itself does not load the synthetic enhancement
    INSERT VALUE #( bo_name       = 'ZENH_ORDER'
                    extension     = abap_true
                    super_bo_name = business_object_name ) INTO TABLE business_objects.
    INSERT VALUE #( name      = 'ZENH_ORDER'
                    extension = abap_true
                    act_key   = /bobf/if_demo_sales_order_c=>sc_action-root-deliver
                    act_name  = 'DELIVER' ) INTO TABLE actions.
    INSERT VALUE #( name      = 'ZENH_ORDER'
                    extension = abap_true
                    node_key  = /bobf/if_demo_sales_order_c=>sc_node-item
                    node_name = 'ITEM' ) INTO TABLE nodes.

    environment = cl_osql_test_environment=>create(
        i_dependency_list = VALUE #( ( 'TADIR' )
                                     ( '/BOBF/ACT_LIST' )
                                     ( '/BOBF/OBM_BO' )
                                     ( '/BOBF/OBM_NODE' ) ) ).
    environment->insert_test_data( i_data = business_objects ).
    environment->insert_test_data( i_data = actions ).
    environment->insert_test_data( i_data = nodes ).
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'BOBX' obj_name = 'ZENH_ORDER' devclass = 'ZORDER_ENH' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.


  METHOD setup.
    generator = NEW #( ).
  ENDMETHOD.


  METHOD build_facade.
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = class_name
                  package         = package
                  selection       = selection_lines
        IMPORTING facade          = facade
                  errors          = errors
                  notes           = notes ).
  ENDMETHOD.


  METHOD assert_delivery_left_out.
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_ARCHIVE` ] ) )
        msg = `EXECUTE_ARCHIVE must be generated` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_DELIVER` ] ) )
        msg = `EXECUTE_DELIVER must be omitted` ).
    cl_abap_unit_assert=>assert_equals(
        act = notes-left_out
        exp = VALUE string_table( ( deliver_problem ) ) ).
  ENDMETHOD.


  METHOD assert_delivery_generated.
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ name = `EXECUTE_DELIVER` ] ) )
        msg = `EXECUTE_DELIVER must be generated` ).
  ENDMETHOD.


  METHOD assert_order_enhancement.
    cl_abap_unit_assert=>assert_equals(
        act = enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name            = `ZENH_ORDER`
              enhanced_object = business_object_name
              package         = `ZORDER_ENH`
              is_customer     = abap_true ) ) ).
  ENDMETHOD.


  METHOD get_used_enhancements.
    result = generator->get_used_enhancements( business_object = business_object_name
                                               selection       = selection ).
  ENDMETHOD.


  METHOD pattern_skips_enhanced_action.
    " Given the sales order with DELIVER added by ZENH_ORDER
    " When a facade in a namespace selects all root actions
    build_facade( VALUE #( ( `action ROOT.*` ) ) ).

    " Then ARCHIVE remains available and the only omission names the enhancement behind DELIVER
    assert_delivery_left_out( ).
  ENDMETHOD.


  METHOD explicit_enhanced_action_fails.
    " Given the sales order with DELIVER added by ZENH_ORDER
    " When a facade in a namespace selects DELIVER explicitly
    build_facade( VALUE #( ( `action ROOT.DELIVER` ) ) ).

    " Then the enhancement causes the only error and no omission note
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( deliver_problem ) ) ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( facade-methods[ name = `EXECUTE_DELIVER` ] ) ) ).
  ENDMETHOD.


  METHOD z_facade_skips_enhanced_action.
    " Given a Z facade without an enhancement selection
    " When selecting all root actions
    build_facade( selection_lines = VALUE #( ( `action ROOT.*` ) )
                  class_name      = `ZCL_ORDER_FACADE`
                  package         = `ZORDER` ).

    " Then DELIVER is omitted for the same reason as in a namespace
    assert_delivery_left_out( ).
  ENDMETHOD.


  METHOD name_includes_pattern_match.
    " Given a namespaced facade including ZENH_ORDER by name
    " When selecting all root actions
    build_facade( VALUE #( ( `customer_enhancement ZENH_ORDER` )
                           ( `action ROOT.*` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD name_enables_explicit_action.
    " Given a namespaced facade including ZENH_ORDER by name
    " When selecting DELIVER explicitly
    build_facade( VALUE #( ( `customer_enhancement ZENH_ORDER` )
                           ( `action ROOT.DELIVER` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD star_includes_pattern_match.
    " Given a namespaced facade including all customer enhancements
    " When selecting all root actions
    build_facade( VALUE #( ( `customer_enhancement *` )
                           ( `action ROOT.*` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD star_enables_explicit_action.
    " Given a namespaced facade including all customer enhancements
    " When selecting DELIVER explicitly
    build_facade( VALUE #( ( `customer_enhancement *` )
                           ( `action ROOT.DELIVER` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD prefix_includes_pattern_match.
    " Given a namespaced facade including enhancements starting with ZENH
    " When selecting all root actions
    build_facade( VALUE #( ( `customer_enhancement ZENH*` )
                           ( `action ROOT.*` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD prefix_enables_explicit_action.
    " Given a namespaced facade including enhancements starting with ZENH
    " When selecting DELIVER explicitly
    build_facade( VALUE #( ( `customer_enhancement ZENH*` )
                           ( `action ROOT.DELIVER` ) ) ).

    " Then DELIVER is generated without errors or omissions
    assert_delivery_generated( ).
  ENDMETHOD.


  METHOD exclusion_overrides_wildcard.
    " Given a selection including all enhancements except ZENH_ORDER
    " When selecting all root actions
    build_facade( VALUE #( ( `customer_enhancement *` )
                           ( `exclude customer_enhancement ZENH_ORDER` )
                           ( `action ROOT.*` ) ) ).

    " Then the exclusion keeps DELIVER out
    assert_delivery_left_out( ).
  ENDMETHOD.


  METHOD exclusion_includes_nothing.
    " Given an exclusion without an inclusion
    " When selecting all root actions
    build_facade( VALUE #( ( `exclude customer_enhancement ZENH_ORDER` )
                           ( `action ROOT.*` ) ) ).

    " Then the enhancement behind DELIVER is still missing
    assert_delivery_left_out( ).
  ENDMETHOD.


  METHOD unrelated_exclusion_adds_none.
    " Given only an exclusion that does not match ZENH_ORDER
    " When selecting all root actions
    build_facade( VALUE #( ( `exclude customer_enhancement Y*` )
                           ( `action ROOT.*` ) ) ).

    " Then the other enhancements are not implicitly included
    assert_delivery_left_out( ).
  ENDMETHOD.


  METHOD item_associations_are_left_out.
    " Given an enhancement that added ITEM but none of its associations
    " When selecting all associations of that node without the enhancement
    build_facade( VALUE #( ( `association ITEM.*` ) ) ).

    " Then only the constructor and selection remain and every omission names the node's enhancement
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_equals(
        act = VALUE string_table( FOR method IN facade-methods ( method-name ) )
        exp = VALUE string_table( ( `CONSTRUCTOR` ) ( `GET_SELECTION` ) ) ).
    cl_abap_unit_assert=>assert_not_initial( notes-left_out ).
    LOOP AT notes-left_out ASSIGNING FIELD-SYMBOL(<reason>).
      cl_abap_unit_assert=>assert_char_cp(
          act = <reason>
          exp = `association ITEM.*: added by the customer enhancement ZENH_ORDER, which is not included` ).
    ENDLOOP.
  ENDMETHOD.


  METHOD explicit_item_is_rejected.
    " Given the ITEM node added by ZENH_ORDER
    " When selecting ITEM by name without the enhancement
    build_facade( VALUE #( ( `node ITEM` ) ) ).

    " Then the missing enhancement causes an error and no reader is generated
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `node ITEM: added by the customer enhancement ZENH_ORDER, which is not included` ) ) ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( facade-methods[ name = `READ_ITEM` ] ) ) ).
  ENDMETHOD.


  METHOD inclusion_allows_item.
    " Given the enhancement that added ITEM
    " When including it alongside the node
    build_facade( VALUE #( ( `customer_enhancement ZENH_ORDER` )
                           ( `node ITEM` ) ) ).

    " Then the facade can read ITEM
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( facade-methods[ name = `READ_ITEM` ] ) ) ).
  ENDMETHOD.


  METHOD inclusion_allows_item_assocs.
    " Given an enhancement that added ITEM but none of its associations
    " When including it alongside the association pattern
    build_facade( VALUE #( ( `customer_enhancement ZENH_ORDER` )
                           ( `association ITEM.*` ) ) ).

    " Then the facade can navigate from ITEM and no association is omitted
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_initial( notes-left_out ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ description = `Association ITEM.TO_ROOT` ] ) )
        msg = `The facade must navigate from ITEM to ROOT` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ description = `Association ITEM.TO_PARENT` ] ) )
        msg = `The facade must navigate from ITEM to its parent` ).
  ENDMETHOD.


  METHOD unknown_enhancement_fails.
    " Given a sales order enhanced only by ZENH_ORDER
    " When including another enhancement by name
    build_facade( VALUE #( ( `customer_enhancement ZENH_OTHER` ) ) ).

    " Then the error names the unmatched line and the business object
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Line "customer_enhancement ZENH_OTHER": matches no customer enhancement of /BOBF/DEMO_SALES_ORDER` ) ) ).
  ENDMETHOD.


  METHOD unmatched_pattern_fails.
    " Given a sales order without enhancements starting with Y
    " When including a pattern limited to those enhancements
    build_facade( VALUE #( ( `customer_enhancement Y*` ) ) ).

    " Then the error names the unmatched pattern and the business object
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Line "customer_enhancement Y*": matches no customer enhancement of /BOBF/DEMO_SALES_ORDER` ) ) ).
  ENDMETHOD.


  METHOD enhancement_lines_round_trip.
    " Given a facade with an enhancement inclusion and exclusion
    build_facade( VALUE #( ( `Customer_Enhancement zenh_order` )
                           ( `action ROOT.*` )
                           ( `EXCLUDE customer_enhancement zenh_order` ) ) ).
    cl_abap_unit_assert=>assert_initial( errors ).

    " When reading the selection stored in the facade
    DATA(selection_lines) = generator->get_selection_from_source( facade-methods[ name = `GET_SELECTION` ]-source ).

    " Then both lines survive normalization in their original positions
    cl_abap_unit_assert=>assert_equals(
        act = selection_lines
        exp = VALUE string_table( ( `customer_enhancement ZENH_ORDER` )
                                  ( `action ROOT.*` )
                                  ( `exclude customer_enhancement ZENH_ORDER` ) ) ).
  ENDMETHOD.


  METHOD lowercase_bo_finds_enhancement.
    " Given the enhanced sales order
    " When requesting its customer enhancements by lower-case business object name
    DATA(customer_enhancements) = generator->get_customer_enhancements( `/bobf/demo_sales_order` ).

    " Then the only enhancement names the order and its package
    assert_order_enhancement( customer_enhancements ).
  ENDMETHOD.


  METHOD unknown_bo_raises_access.
    " Given a name outside the BOPF configuration
    " When requesting customer enhancements
    TRY.
        generator->get_customer_enhancements( `ZBFW_UNKNOWN_BUSINESS_OBJECT` ).
      CATCH zcx_bfw_access.
        " Then the generator reports the unknown business object
        RETURN.
    ENDTRY.
    cl_abap_unit_assert=>fail( `An unknown business object must raise ZCX_BFW_ACCESS` ).
  ENDMETHOD.


  METHOD action_uses_enhancement.
    " Given the explicitly selected action added by ZENH_ORDER
    " When looking up its enhancements
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ( `action ROOT.DELIVER` ) ) ).

    " Then the action needs the order enhancement
    assert_order_enhancement( used_enhancements ).
  ENDMETHOD.


  METHOD association_uses_node_origin.
    " Given an association defined on ITEM but absent from the enhancement itself
    " When looking up its enhancements
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ( `association ITEM.TO_ROOT` ) ) ).

    " Then the association needs the enhancement that added its source node
    assert_order_enhancement( used_enhancements ).
  ENDMETHOD.


  METHOD shared_enhancement_occurs_once.
    " Given an action and an association whose source node came from the same enhancement
    DATA(selection_lines) = VALUE string_table( ( `action ROOT.DELIVER` )
                                                ( `association ITEM.TO_ROOT` ) ).

    " When looking up enhancements for both entries
    DATA(used_enhancements) = get_used_enhancements( selection_lines ).

    " Then the enhancement occurs only once
    assert_order_enhancement( used_enhancements ).
  ENDMETHOD.


  METHOD archive_uses_no_enhancement.
    " Given the action defined by the sales order itself
    " When looking up its enhancements
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ( `action ROOT.ARCHIVE` ) ) ).

    " Then the enhancement behind DELIVER is unnecessary
    cl_abap_unit_assert=>assert_initial( used_enhancements ).
  ENDMETHOD.


  METHOD pattern_uses_no_enhancement.
    " Given a pattern that would match the enhanced action
    " When looking up enhancements without resolving that pattern
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ( `action *` ) ) ).

    " Then the pattern alone requires no enhancement
    cl_abap_unit_assert=>assert_initial( used_enhancements ).
  ENDMETHOD.


  METHOD excluded_action_uses_none.
    " Given an exclusion naming the enhanced action
    " When looking up the enhancements in use
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ( `exclude action ROOT.DELIVER` ) ) ).

    " Then excluding the action does not require the enhancement
    cl_abap_unit_assert=>assert_initial( used_enhancements ).
  ENDMETHOD.


  METHOD empty_selection_uses_none.
    " Given an enhanced sales order
    " When looking up enhancements for an empty selection
    DATA(used_enhancements) = get_used_enhancements( VALUE #( ) ).

    " Then no enhancement is needed
    cl_abap_unit_assert=>assert_initial( used_enhancements ).
  ENDMETHOD.
ENDCLASS.



CLASS ltcl_build_from_patterns DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA generator TYPE REF TO zcl_bfw_facade_generator.
    DATA facade TYPE zcl_bfw_facade_generator=>facade.
    DATA errors TYPE string_table.

    METHODS setup.
    METHODS build_facade
      IMPORTING
        selection_lines TYPE string_table.

    METHODS assert_method_names
      IMPORTING
        VALUE(expected_names) TYPE string_table.

    METHODS assert_nodes_with_root_text.
    METHODS assert_has_entry
      IMPORTING
        description TYPE string.

    METHODS assert_no_entry_matches
      IMPORTING
        pattern TYPE string.

    METHODS parse_invalid_line
      IMPORTING
        line TYPE string.

    METHODS assert_alias_error
      IMPORTING
        line TYPE string.

    METHODS all_nodes_get_readers FOR TESTING.
    METHODS only_business_actions_match FOR TESTING.
    METHODS plus_matches_one_character FOR TESTING.
    METHODS plus_requires_a_character FOR TESTING.
    METHODS lock_pattern_matches_nothing FOR TESTING.
    METHODS explicit_lock_is_generated FOR TESTING.
    METHODS named_action_wins_over_pattern FOR TESTING.
    METHODS exclusion_removes_delivery FOR TESTING.
    METHODS exclusion_removes_all_parents FOR TESTING.
    METHODS node_exclusion_keeps_writes FOR TESTING.
    METHODS named_action_ignores_exclusion FOR TESTING.
    METHODS named_node_ignores_object_list FOR TESTING.
    METHODS all_matches_may_be_excluded FOR TESTING.
    METHODS object_list_limits_nodes FOR TESTING.
    METHODS object_exclusion_spans_kinds FOR TESTING.
    METHODS object_exclusion_wins FOR TESTING.
    METHODS missing_object_is_reported FOR TESTING.
    METHODS filters_are_normalized FOR TESTING.
    METHODS pattern_rejects_alias FOR TESTING.
    METHODS exclusion_rejects_alias FOR TESTING.
    METHODS dependent_object_rejects_alias FOR TESTING.
    METHODS enhancement_rejects_alias FOR TESTING.
    METHODS wildcard_needs_no_enhancement FOR TESTING.
    METHODS no_enhancements_are_used FOR TESTING.
    METHODS unknown_keyword_is_rejected FOR TESTING.
    METHODS pattern_selection_round_trips FOR TESTING.
    METHODS wildcards_identify_patterns FOR TESTING.
ENDCLASS.



CLASS ltcl_build_from_patterns IMPLEMENTATION.

  METHOD setup.
    generator = NEW #( ).
  ENDMETHOD.


  METHOD build_facade.
    generator->build(
        EXPORTING business_object = `/BOBF/DEMO_SALES_ORDER`
                  class_name      = `ZCL_BFW_ORDER_FACADE`
                  package         = `$TMP`
                  selection       = selection_lines
        IMPORTING facade          = facade
                  errors          = errors ).
  ENDMETHOD.


  METHOD assert_method_names.
    cl_abap_unit_assert=>assert_initial( errors ).
    DATA(method_names) = VALUE string_table( FOR method IN facade-methods
                                             WHERE ( name <> `CONSTRUCTOR`
                                                 AND name <> `GET_SELECTION`
                                                 AND name <> `GET_RESOLVED_SELECTION` )
                                             ( method-name ) ).
    SORT method_names BY table_line.
    SORT expected_names BY table_line.
    cl_abap_unit_assert=>assert_equals(
        act = method_names
        exp = expected_names ).
  ENDMETHOD.


  METHOD assert_nodes_with_root_text.
    assert_method_names( VALUE #( ( `READ_ROOT` )
                                  ( `READ_ROOT_TEXT` )
                                  ( `READ_ITEM` )
                                  ( `READ_ITEM_TEXT` )
                                  ( `READ_ROOT_LONG_TEXT` )
                                  ( `READ_ROOT_LONG_TEXT_CONTENT` ) ) ).
  ENDMETHOD.


  METHOD assert_has_entry.
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ description = description ] ) )
        msg = |Missing method for { description }| ).
  ENDMETHOD.


  METHOD assert_no_entry_matches.
    DATA(matches) = VALUE string_table( FOR method IN facade-methods WHERE ( description CP pattern )
                                       ( method-description ) ).
    cl_abap_unit_assert=>assert_initial( matches ).
  ENDMETHOD.


  METHOD parse_invalid_line.
    generator->parse_selection(
        EXPORTING selection = VALUE #( ( line ) )
        IMPORTING entries   = DATA(entries)
                  errors    = errors ).
    cl_abap_unit_assert=>assert_initial( entries ).
  ENDMETHOD.


  METHOD assert_alias_error.
    CONSTANTS reason TYPE string
      VALUE `a pattern, an exclusion, a dependent object or a customer enhancement has no alias`.

    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( |Line "{ line }": { reason }| ) ) ).
  ENDMETHOD.


  METHOD all_nodes_get_readers.
    " Given the sales order with both text collections
    " When selecting every node for reading
    build_facade( VALUE #( ( `node *` ) ) ).

    " Then each of the eight nodes has exactly one reader
    assert_method_names( VALUE #( ( `READ_ROOT` )
                                  ( `READ_ROOT_TEXT` )
                                  ( `READ_ITEM` )
                                  ( `READ_ITEM_TEXT` )
                                  ( `READ_ROOT_LONG_TEXT` )
                                  ( `READ_ROOT_LONG_TEXT_CONTENT` )
                                  ( `READ_ITEM_LONG_TEXT` )
                                  ( `READ_ITEM_LONG_TEXT_CONTENT` ) ) ).
  ENDMETHOD.


  METHOD only_business_actions_match.
    " Given business and framework actions on the sales order
    " When selecting all actions across all nodes
    build_facade( VALUE #( ( `action *` ) ) ).

    " Then the facade exposes exactly the two business actions
    assert_method_names( VALUE #( ( `EXECUTE_ARCHIVE` )
                                  ( `EXECUTE_DELIVER` ) ) ).
  ENDMETHOD.


  METHOD plus_matches_one_character.
    " Given ROOT_TEXT and ROOT_LONG_TEXT
    " When allowing one character between ROOT and TEXT
    build_facade( VALUE #( ( `node ROOT+TEXT` ) ) ).

    " Then only the short text matches
    assert_method_names( VALUE #( ( `READ_ROOT_TEXT` ) ) ).
  ENDMETHOD.


  METHOD plus_requires_a_character.
    " Given ROOT and its longer node names
    " When requiring one character after ROOT
    build_facade( VALUE #( ( `node ROOT+` ) ) ).

    " Then ROOT alone cannot satisfy the pattern
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Line "node ROOT+": the pattern matches no name of /BOBF/DEMO_SALES_ORDER` ) ) ).
  ENDMETHOD.


  METHOD lock_pattern_matches_nothing.
    " Given a pattern that would only match a framework action
    " When expanding it against selectable actions
    build_facade( VALUE #( ( `action ROOT.LOCK*` ) ) ).

    " Then the generator reports an unmatched pattern
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Line "action ROOT.LOCK*": the pattern matches no name of /BOBF/DEMO_SALES_ORDER` ) ) ).
  ENDMETHOD.


  METHOD explicit_lock_is_generated.
    " Given the framework action for locking the root
    " When selecting it by its full name
    build_facade( VALUE #( ( `action ROOT.LOCK_ROOT` ) ) ).

    " Then the facade can execute it
    assert_method_names( VALUE #( ( `EXECUTE_LOCK_ROOT` ) ) ).
  ENDMETHOD.


  METHOD named_action_wins_over_pattern.
    " Given a pattern followed by an alias for one of its matches
    DATA(selection_lines) = VALUE string_table( ( `action ROOT.*` )
                                                ( `action ROOT.DELIVER = ship` ) ).

    " When building both entries together
    build_facade( selection_lines ).

    " Then DELIVER occurs only once under the chosen name
    assert_method_names( VALUE #( ( `EXECUTE_ARCHIVE` )
                                  ( `EXECUTE_SHIP` ) ) ).
    DATA(delivery_methods) = VALUE string_table( FOR method IN facade-methods
                                                 WHERE ( description = `Action ROOT.DELIVER` )
                                                 ( method-name ) ).
    SORT delivery_methods BY table_line.
    cl_abap_unit_assert=>assert_equals(
        act = delivery_methods
        exp = VALUE string_table( ( `EXECUTE_SHIP` ) ) ).
  ENDMETHOD.


  METHOD exclusion_removes_delivery.
    " Given a pattern for both root actions
    " When excluding DELIVER by name
    build_facade( VALUE #( ( `action ROOT.*` )
                           ( `exclude action ROOT.DELIVER` ) ) ).

    " Then the other action remains
    assert_method_names( VALUE #( ( `EXECUTE_ARCHIVE` ) ) ).
  ENDMETHOD.


  METHOD exclusion_removes_all_parents.
    " Given associations to parents at several nodes
    " When excluding parent navigation from all associations
    build_facade( VALUE #( ( `association *` )
                           ( `exclude association *.TO_PARENT` ) ) ).

    " Then no parent association remains and other navigation still works
    cl_abap_unit_assert=>assert_initial( errors ).
    assert_no_entry_matches( `Association *.TO_PARENT` ).
    assert_has_entry( `Association ROOT.ITEM` ).
    assert_has_entry( `Association ITEM.TO_ROOT` ).
  ENDMETHOD.


  METHOD node_exclusion_keeps_writes.
    " Given read and write patterns for the same nodes
    " When excluding ITEM from the read pattern
    build_facade( VALUE #( ( `node *` )
                           ( `writable_node *` )
                           ( `exclude node ITEM` ) ) ).

    " Then ITEM can still be created but has no reader
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( facade-methods[ name = `READ_ITEM` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( facade-methods[ name = `CREATE_ITEM` ] ) ) ).
  ENDMETHOD.


  METHOD named_action_ignores_exclusion.
    " Given DELIVER selected by name
    " When the same name is also excluded from patterns
    build_facade( VALUE #( ( `action ROOT.DELIVER` )
                           ( `exclude action ROOT.DELIVER` ) ) ).

    " Then the explicit action remains
    assert_method_names( VALUE #( ( `EXECUTE_DELIVER` ) ) ).
  ENDMETHOD.


  METHOD named_node_ignores_object_list.
    " Given the item text collection selected by name
    " When limiting patterns to the root text collection
    build_facade( VALUE #( ( `node ITEM_LONG_TEXT` )
                           ( `dependent_object ROOT_LONG_TEXT` ) ) ).

    " Then the explicitly selected node remains
    assert_method_names( VALUE #( ( `READ_ITEM_LONG_TEXT` ) ) ).
  ENDMETHOD.


  METHOD all_matches_may_be_excluded.
    " Given a pattern matching both root actions
    " When excluding every match
    build_facade( VALUE #( ( `action ROOT.*` )
                           ( `exclude action ROOT.*` ) ) ).

    " Then the pattern is valid and contributes no methods
    assert_method_names( VALUE #( ) ).
  ENDMETHOD.


  METHOD object_list_limits_nodes.
    " Given a pattern covering every node
    " When including only the root text collection
    build_facade( VALUE #( ( `node *` )
                           ( `dependent_object ROOT_LONG_TEXT` ) ) ).

    " Then the four sales-order nodes and both nodes of that collection remain
    assert_nodes_with_root_text( ).
  ENDMETHOD.


  METHOD object_exclusion_spans_kinds.
    " Given patterns for all six kinds of entry
    " When excluding dependent objects whose names start with ITEM
    build_facade( VALUE #( ( `node *` )
                           ( `writable_node *` )
                           ( `association *` )
                           ( `alternative_key *` )
                           ( `action *` )
                           ( `query *` )
                           ( `exclude dependent_object ITEM*` ) ) ).

    " Then no node or outgoing association of the item text collection remains
    cl_abap_unit_assert=>assert_initial( errors ).
    assert_no_entry_matches( `Node ITEM_LONG_TEXT` ).
    assert_no_entry_matches( `* ITEM_LONG_TEXT.*` ).

    " The item itself and the other text collection are still available
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( facade-methods[ name = `READ_ITEM` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( facade-methods[ name = `CREATE_ITEM` ] ) ) ).
    assert_has_entry( `Association ITEM.ITEM_TEXT` ).
    assert_has_entry( `Node ROOT_LONG_TEXT` ).
    assert_has_entry( `Node ROOT_LONG_TEXT.CONTENT` ).
    assert_has_entry( `Association ROOT_LONG_TEXT.CONTENT` ).
  ENDMETHOD.


  METHOD object_exclusion_wins.
    " Given a pattern including both dependent objects
    " When also excluding the item text collection
    build_facade( VALUE #( ( `node *` )
                           ( `dependent_object *` )
                           ( `exclude dependent_object ITEM_LONG_TEXT` ) ) ).

    " Then the exclusion takes precedence over the inclusion
    assert_nodes_with_root_text( ).
  ENDMETHOD.


  METHOD missing_object_is_reported.
    " Given a dependent object absent from the sales order
    " When limiting the node pattern to that object
    build_facade( VALUE #( ( `node *` )
                           ( `dependent_object MISSING_TEXT` ) ) ).

    " Then the error identifies the unmatched dependent object
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table(
            ( `Line "dependent_object MISSING_TEXT": matches no dependent object of /BOBF/DEMO_SALES_ORDER` ) ) ).
  ENDMETHOD.


  METHOD filters_are_normalized.
    " Given mixed-case inclusions and exclusions
    DATA(selection_lines) = VALUE string_table( ( `ExClUdE AsSoCiaTion *.to_Parent` )
                                                ( `Dependent_Object root_Long_Text` )
                                                ( `exclude DEPENDENT_OBJECT Item*` ) ).

    " When parsing the filters
    generator->parse_selection(
        EXPORTING selection = selection_lines
        IMPORTING entries   = DATA(entries)
                  errors    = errors ).

    " Then kinds are lowercase, names uppercase and only the exclusions are marked
    cl_abap_unit_assert=>assert_initial( errors ).
    cl_abap_unit_assert=>assert_equals(
        act = entries
        exp = VALUE zcl_bfw_facade_generator=>selection_entries(
            ( kind = `association`      name = `*.TO_PARENT`    exclusion = abap_true )
            ( kind = `dependent_object` name = `ROOT_LONG_TEXT` )
            ( kind = `dependent_object` name = `ITEM*`          exclusion = abap_true ) ) ).
  ENDMETHOD.


  METHOD pattern_rejects_alias.
    " Given an alias on an action pattern
    DATA(line) = `Action Root.* = ship`.

    " When parsing the line
    parse_invalid_line( line ).

    " Then the alias error quotes the original pattern
    assert_alias_error( line ).
  ENDMETHOD.


  METHOD exclusion_rejects_alias.
    " Given an alias on an exclusion without wildcards
    DATA(line) = `Exclude action Root.Deliver = ship`.

    " When parsing the line
    parse_invalid_line( line ).

    " Then the alias error quotes the original exclusion
    assert_alias_error( line ).
  ENDMETHOD.


  METHOD dependent_object_rejects_alias.
    " Given an alias on a named dependent object
    DATA(line) = `Dependent_Object Root_Long_Text = texts`.

    " When parsing the line
    parse_invalid_line( line ).

    " Then the alias error quotes the original dependent object line
    assert_alias_error( line ).
  ENDMETHOD.


  METHOD enhancement_rejects_alias.
    " Given an alias on a named customer enhancement
    DATA(line) = `customer_enhancement ZENH_ORDER = order`.

    " When parsing the line
    parse_invalid_line( line ).

    " Then the alias error quotes the original enhancement line
    assert_alias_error( line ).
  ENDMETHOD.


  METHOD wildcard_needs_no_enhancement.
    " Given the demo sales order without customer enhancements
    cl_abap_unit_assert=>assert_initial( generator->get_customer_enhancements( `/BOBF/DEMO_SALES_ORDER` ) ).

    " When including all customer enhancements alongside an action
    build_facade( VALUE #( ( `customer_enhancement *` )
                           ( `action ROOT.DELIVER` ) ) ).

    " Then the empty match is valid and the action remains available
    assert_method_names( VALUE #( ( `EXECUTE_DELIVER` ) ) ).
  ENDMETHOD.


  METHOD no_enhancements_are_used.
    " Given the demo sales order without customer enhancements
    DATA(selection_lines) = VALUE string_table( ( `action ROOT.DELIVER` ) ).

    " When looking up the enhancements needed by the action
    DATA(used_enhancements) = generator->get_used_enhancements(
        business_object = `/BOBF/DEMO_SALES_ORDER`
        selection       = selection_lines ).

    " Then no enhancement is needed
    cl_abap_unit_assert=>assert_initial( used_enhancements ).
  ENDMETHOD.


  METHOD unknown_keyword_is_rejected.
    " Given an unsupported keyword before a valid node entry
    " When parsing the line
    parse_invalid_line( `include node ROOT` ).

    " Then the error identifies the keyword
    cl_abap_unit_assert=>assert_equals(
        act = errors
        exp = VALUE string_table( ( `Line "include node ROOT": unknown keyword include` ) ) ).
  ENDMETHOD.


  METHOD pattern_selection_round_trips.
    " Given patterns interleaved with exclusions and a dependent object
    build_facade( VALUE #( ( ` Action root.* ` )
                           ( `eXclude ACTION root.deliver` )
                           ( `Dependent_Object root_long_text` )
                           ( `NODE root+text` )
                           ( `EXCLUDE dependent_object item*` ) ) ).
    cl_abap_unit_assert=>assert_initial( errors ).

    " When reading the selection that the facade stores for editing
    DATA(selection_lines) = generator->get_selection_from_source( facade-methods[ name = `GET_SELECTION` ]-source ).

    " Then the normalized filters and patterns retain their original order
    cl_abap_unit_assert=>assert_equals(
        act = selection_lines
        exp = VALUE string_table( ( `action ROOT.*` )
                                  ( `exclude action ROOT.DELIVER` )
                                  ( `dependent_object ROOT_LONG_TEXT` )
                                  ( `node ROOT+TEXT` )
                                  ( `exclude dependent_object ITEM*` ) ) ).
  ENDMETHOD.


  METHOD wildcards_identify_patterns.
    " Given two wildcard names and a plain qualified name
    " When classifying the names
    DATA(with_star) = generator->is_pattern( `ROOT.*` ).
    DATA(with_plus) = generator->is_pattern( `ROOT+TEXT` ).
    DATA(plain_name) = generator->is_pattern( `ROOT.DELIVER` ).

    " Then either wildcard makes a pattern
    cl_abap_unit_assert=>assert_true( with_star ).
    cl_abap_unit_assert=>assert_true( with_plus ).
    cl_abap_unit_assert=>assert_false( plain_name ).
  ENDMETHOD.
ENDCLASS.



CLASS ltcl_regeneration DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS business_object_name TYPE string VALUE `/BOBF/DEMO_SALES_ORDER`.
    CONSTANTS facade_name TYPE string VALUE `ZCL_BFW_ORDER_FACADE`.
    CONSTANTS package TYPE string VALUE `$TMP`.

    DATA generator TYPE REF TO zcl_bfw_facade_generator.
    DATA facade TYPE zcl_bfw_facade_generator=>facade.
    DATA notes TYPE zcl_bfw_facade_generator=>generation_notes.

    METHODS setup.
    METHODS build_facade
      IMPORTING
        selection_lines TYPE string_table.

    METHODS regenerate
      IMPORTING
        selection_lines TYPE string_table
        previous        TYPE string_table.

    METHODS get_previous_selection
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_resolved_selection
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_method_names
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_content_entries
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_all_patterns
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS assert_changes
      IMPORTING
        VALUE(new_methods)  TYPE string_table OPTIONAL
        VALUE(gone_methods) TYPE string_table OPTIONAL.

    METHODS resolved_selection_is_static FOR TESTING.
    METHODS pattern_lists_resolved_actions FOR TESTING.
    METHODS resolution_keeps_own_alias FOR TESTING.
    METHODS plain_facade_omits_resolution FOR TESTING.
    METHODS content_readers_are_distinct FOR TESTING.
    METHODS automatic_name_is_recorded FOR TESTING.
    METHODS association_keeps_its_name FOR TESTING.
    METHODS auto_name_survives_node_loss FOR TESTING.
    METHODS alias_replaces_automatic_name FOR TESTING.
    METHODS removed_alias_is_forgotten FOR TESTING.
    METHODS changed_actions_are_reported FOR TESTING.
    METHODS first_build_has_no_changes FOR TESTING.
    METHODS all_methods_survive_rebuild FOR TESTING.
    METHODS all_names_are_unique_and_fit FOR TESTING.
ENDCLASS.



CLASS ltcl_regeneration IMPLEMENTATION.

  METHOD setup.
    generator = NEW #( ).
  ENDMETHOD.


  METHOD build_facade.
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = facade_name
                  package         = package
                  selection       = selection_lines
        IMPORTING facade          = facade
                  errors          = DATA(errors)
                  notes           = notes ).
    cl_abap_unit_assert=>assert_initial( errors ).
  ENDMETHOD.


  METHOD regenerate.
    generator->build(
        EXPORTING business_object = business_object_name
                  class_name      = facade_name
                  package         = package
                  selection       = selection_lines
                  previous        = previous
        IMPORTING facade          = facade
                  errors          = DATA(errors)
                  notes           = notes ).
    cl_abap_unit_assert=>assert_initial( errors ).
  ENDMETHOD.


  METHOD get_previous_selection.
    DATA(method_name) = COND string( WHEN line_exists( facade-methods[ name = `GET_RESOLVED_SELECTION` ] )
                                     THEN `GET_RESOLVED_SELECTION`
                                     ELSE `GET_SELECTION` ).
    result = generator->get_selection_from_source( facade-methods[ name = method_name ]-source ).
  ENDMETHOD.


  METHOD get_resolved_selection.
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( facade-methods[ name = `GET_RESOLVED_SELECTION` ] ) )
        msg = `The facade must store its resolved selection` ).
    result = generator->get_selection_from_source( facade-methods[ name = `GET_RESOLVED_SELECTION` ]-source ).
    SORT result BY table_line.
  ENDMETHOD.


  METHOD get_method_names.
    result = VALUE #( FOR method IN facade-methods
                      WHERE ( name <> `CONSTRUCTOR`
                          AND name <> `GET_SELECTION`
                          AND name <> `GET_RESOLVED_SELECTION` )
                      ( method-name ) ).
    SORT result BY table_line.
  ENDMETHOD.


  METHOD get_content_entries.
    result = VALUE #( ( `node ROOT_LONG_TEXT.CONTENT` )
                      ( `association ROOT_LONG_TEXT.CONTENT` ) ).
  ENDMETHOD.


  METHOD get_all_patterns.
    result = VALUE #( ( `node *` )
                      ( `writable_node *` )
                      ( `association *` )
                      ( `alternative_key *` )
                      ( `action *` )
                      ( `query *` ) ).
  ENDMETHOD.


  METHOD assert_changes.
    SORT notes-new_methods BY table_line.
    SORT notes-gone_methods BY table_line.
    SORT new_methods BY table_line.
    SORT gone_methods BY table_line.
    cl_abap_unit_assert=>assert_equals(
        act = notes-new_methods
        exp = new_methods
        msg = `New methods` ).
    cl_abap_unit_assert=>assert_equals(
        act = notes-gone_methods
        exp = gone_methods
        msg = `Gone methods` ).
  ENDMETHOD.


  METHOD resolved_selection_is_static.
    " Given a pattern for root actions
    " When generating the facade
    build_facade( VALUE #( ( `action ROOT.*` ) ) ).

    " Then the resolved selection is available as a static method returning STRING_TABLE
    DATA(resolution) = facade-methods[ name = `GET_RESOLVED_SELECTION` ].
    cl_abap_unit_assert=>assert_true( resolution-is_static ).
    cl_abap_unit_assert=>assert_equals(
        act = resolution-parameters
        exp = VALUE zcl_bfw_facade_generator=>method_parameters(
            ( name      = `RESULT`
              direction = 'R'
              type_name = `STRING_TABLE` ) ) ).
  ENDMETHOD.


  METHOD pattern_lists_resolved_actions.
    " Given a facade built from a root action pattern
    build_facade( VALUE #( ( `action ROOT.*` ) ) ).

    " When reading its resolved selection
    DATA(resolved_lines) = get_resolved_selection( ).

    " Then each action has its own concrete line
    cl_abap_unit_assert=>assert_equals(
        act = resolved_lines
        exp = VALUE string_table( ( `action ROOT.ARCHIVE` )
                                  ( `action ROOT.DELIVER` ) ) ).
  ENDMETHOD.


  METHOD resolution_keeps_own_alias.
    " Given a named action with an alias and a pattern that includes it
    build_facade( VALUE #( ( `action ROOT.DELIVER = ship` )
                           ( `action ROOT.*` ) ) ).

    " When reading the resolved selection
    DATA(resolved_lines) = get_resolved_selection( ).

    " Then the alias stays on its action without an automatic name marker
    cl_abap_unit_assert=>assert_equals(
        act = resolved_lines
        exp = VALUE string_table( ( `action ROOT.ARCHIVE` )
                                  ( `action ROOT.DELIVER = ship` ) ) ).
  ENDMETHOD.


  METHOD plain_facade_omits_resolution.
    " Given only explicit names and an alias chosen by the caller
    " When building the facade without any automatic names
    build_facade( VALUE #( ( `node ROOT = header` )
                           ( `action ROOT.DELIVER` ) ) ).

    " Then the original selection is sufficient for regeneration
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( facade-methods[ name = `GET_RESOLVED_SELECTION` ] ) ) ).
  ENDMETHOD.


  METHOD content_readers_are_distinct.
    " Given a node and an association with the same qualified name
    " When selecting both for the first time
    build_facade( get_content_entries( ) ).

    " Then the node keeps the plain name and the association gains TO
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ description = `Node ROOT_LONG_TEXT.CONTENT` ]-name
        exp = `READ_ROOT_LONG_TEXT_CONTENT` ).
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ description = `Association ROOT_LONG_TEXT.CONTENT` ]-name
        exp = `READ_ROOT_LONG_TEXT_TO_CONTENT` ).
  ENDMETHOD.


  METHOD automatic_name_is_recorded.
    " Given a collision between the content node and its association
    " When the generator names the association
    build_facade( get_content_entries( ) ).

    " Then the resolved selection marks the automatic alias and the notes give its method name
    cl_abap_unit_assert=>assert_equals(
        act = get_resolved_selection( )
        exp = VALUE string_table( ( `auto association ROOT_LONG_TEXT.CONTENT = root_long_text_to_content` )
                                  ( `node ROOT_LONG_TEXT.CONTENT` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        act = notes-automatic_names
        exp = VALUE string_table( ( `association ROOT_LONG_TEXT.CONTENT: READ_ROOT_LONG_TEXT_TO_CONTENT` ) ) ).
  ENDMETHOD.


  METHOD association_keeps_its_name.
    " Given the association already owns the plain reader name
    build_facade( VALUE #( ( `association ROOT_LONG_TEXT.CONTENT` ) ) ).
    DATA(association_name) = facade-methods[ description = `Association ROOT_LONG_TEXT.CONTENT` ]-name.
    cl_abap_unit_assert=>assert_equals(
        act = association_name
        exp = `READ_ROOT_LONG_TEXT_CONTENT` ).

    " When adding the node with the same qualified name
    regenerate( selection_lines = get_content_entries( )
                previous        = get_previous_selection( ) ).

    " Then the association keeps its name and only the distinct node reader is new
    cl_abap_unit_assert=>assert_equals(
        act = facade-methods[ description = `Association ROOT_LONG_TEXT.CONTENT` ]-name
        exp = association_name ).
    DATA(node_name) = facade-methods[ description = `Node ROOT_LONG_TEXT.CONTENT` ]-name.
    cl_abap_unit_assert=>assert_not_initial( node_name ).
    cl_abap_unit_assert=>assert_differs(
        act = node_name
        exp = association_name ).
    assert_changes( new_methods = VALUE #( ( node_name ) ) ).
  ENDMETHOD.


  METHOD auto_name_survives_node_loss.
    " Given the association received an automatic name because of the content node
    build_facade( get_content_entries( ) ).

    " When keeping only the association
    regenerate( selection_lines = VALUE #( ( `association ROOT_LONG_TEXT.CONTENT` ) )
                previous        = get_previous_selection( ) ).

    " Then its automatic name and marker survive and only the node reader is gone
    cl_abap_unit_assert=>assert_equals(
        act = get_method_names( )
        exp = VALUE string_table( ( `READ_ROOT_LONG_TEXT_TO_CONTENT` ) ) ).
    cl_abap_unit_assert=>assert_equals(
        act = get_resolved_selection( )
        exp = VALUE string_table( ( `auto association ROOT_LONG_TEXT.CONTENT = root_long_text_to_content` ) ) ).
    assert_changes( gone_methods = VALUE #( ( `READ_ROOT_LONG_TEXT_CONTENT` ) ) ).
  ENDMETHOD.


  METHOD alias_replaces_automatic_name.
    " Given a facade with an automatically named content association
    build_facade( get_content_entries( ) ).

    " When the caller gives the remaining association an alias
    regenerate( selection_lines = VALUE #( ( `association ROOT_LONG_TEXT.CONTENT = content` ) )
                previous        = get_previous_selection( ) ).

    " Then the alias replaces the previous automatic name
    cl_abap_unit_assert=>assert_equals(
        act = get_method_names( )
        exp = VALUE string_table( ( `READ_CONTENT` ) ) ).
  ENDMETHOD.


  METHOD removed_alias_is_forgotten.
    " Given a root reader with a user alias in GET_SELECTION
    build_facade( VALUE #( ( `node ROOT = header` ) ) ).

    " When removing the alias
    regenerate( selection_lines = VALUE #( ( `node ROOT` ) )
                previous        = get_previous_selection( ) ).

    " Then the plain reader replaces the aliased one in the facade and in the change list
    cl_abap_unit_assert=>assert_equals(
        act = get_method_names( )
        exp = VALUE string_table( ( `READ_ROOT` ) ) ).
    assert_changes( new_methods  = VALUE #( ( `READ_ROOT` ) )
                    gone_methods = VALUE #( ( `READ_HEADER` ) ) ).
  ENDMETHOD.


  METHOD changed_actions_are_reported.
    " Given a former resolved selection from before DELIVER replaced CANCEL
    DATA(previous_lines) = VALUE string_table( ( `action ROOT.ARCHIVE` )
                                               ( `action ROOT.CANCEL` ) ).

    " When expanding the same pattern against the current sales order
    regenerate( selection_lines = VALUE #( ( `action ROOT.*` ) )
                previous        = previous_lines ).

    " Then ARCHIVE stays and the change list reflects both changes without resolving CANCEL again
    cl_abap_unit_assert=>assert_equals(
        act = get_method_names( )
        exp = VALUE string_table( ( `EXECUTE_ARCHIVE` )
                                  ( `EXECUTE_DELIVER` ) ) ).
    assert_changes( new_methods  = VALUE #( ( `EXECUTE_DELIVER` ) )
                    gone_methods = VALUE #( ( `EXECUTE_CANCEL` ) ) ).
  ENDMETHOD.


  METHOD first_build_has_no_changes.
    " Given a nonempty selection with no previous facade
    " When generating the action methods for the first time
    build_facade( VALUE #( ( `action ROOT.*` ) ) ).

    " Then no methods are reported as new or gone
    assert_changes( ).
  ENDMETHOD.


  METHOD all_methods_survive_rebuild.
    " Given a facade generated from all six patterns
    DATA(selection_lines) = get_all_patterns( ).
    build_facade( selection_lines ).
    DATA(original_names) = get_method_names( ).
    DATA(original_methods) = facade-methods.
    DATA(previous_lines) = get_previous_selection( ).
    cl_abap_unit_assert=>assert_not_initial( original_names ).
    cl_abap_unit_assert=>assert_not_initial( previous_lines ).

    " When generating it again with the same selection and its stored names
    regenerate( selection_lines = selection_lines
                previous        = previous_lines ).

    " Then every name still refers to the same method and the change list is empty
    cl_abap_unit_assert=>assert_equals(
        act = get_method_names( )
        exp = original_names ).
    LOOP AT original_names ASSIGNING FIELD-SYMBOL(<name>).
      cl_abap_unit_assert=>assert_equals(
          act = facade-methods[ name = <name> ]
          exp = original_methods[ name = <name> ]
          msg = |Method { <name> } changed during regeneration| ).
    ENDLOOP.
    assert_changes( ).
  ENDMETHOD.


  METHOD all_names_are_unique_and_fit.
    " Given all six patterns, including entries that compete for the same name
    " When building the complete facade
    build_facade( get_all_patterns( ) ).
    DATA(method_names) = get_method_names( ).

    " Then every generated entry has a distinct method name of at most thirty characters
    cl_abap_unit_assert=>assert_not_initial( method_names ).
    DATA(unique_names) = method_names.
    DELETE ADJACENT DUPLICATES FROM unique_names COMPARING table_line.
    cl_abap_unit_assert=>assert_equals(
        act = method_names
        exp = unique_names ).
    LOOP AT method_names ASSIGNING FIELD-SYMBOL(<name>).
      cl_abap_unit_assert=>assert_true(
          act = xsdbool( strlen( <name> ) <= 30 )
          msg = |Method name { <name> } exceeds 30 characters| ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
