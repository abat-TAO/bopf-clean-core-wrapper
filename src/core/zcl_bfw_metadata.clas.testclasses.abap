CLASS ltcl_metadata DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF name_list,
        kind  TYPE string,
        names TYPE zcl_bfw_metadata=>selectable_names,
      END OF name_list,
      name_lists TYPE SORTED TABLE OF name_list WITH UNIQUE KEY kind.

    CONSTANTS second_deliver_key TYPE /bobf/act_key VALUE '00000000000000000000000000000002'.

    DATA configuration TYPE REF TO /bobf/if_frw_configuration.
    DATA metadata TYPE REF TO zcl_bfw_metadata.

    METHODS setup RAISING /bobf/cx_frw /bobf/cx_frw_contrct_violation.
    METHODS get_config_with_extra_deliver
      RETURNING
        VALUE(result) TYPE REF TO /bobf/if_frw_configuration.
    METHODS get_all_name_lists
      RETURNING
        VALUE(result) TYPE name_lists.

    METHODS nodes_include_business_nodes FOR TESTING.
    METHODS nodes_include_dependent_nodes FOR TESTING.
    METHODS nodes_have_table_type_info FOR TESTING.
    METHODS root_has_no_class FOR TESTING.
    METHODS nodes_exclude_technical_nodes FOR TESTING.
    METHODS associations_are_qualified FOR TESTING.
    METHODS associations_have_node_targets FOR TESTING.
    METHODS text_assoc_has_parameter_type FOR TESTING.
    METHODS item_assoc_has_no_parameters FOR TESTING.
    METHODS dependent_assocs_are_listed FOR TESTING.
    METHODS cross_bo_targets_name_objects FOR TESTING.
    METHODS customer_assoc_has_class FOR TESTING.
    METHODS technical_assocs_are_excluded FOR TESTING.
    METHODS alternative_keys_are_qualified FOR TESTING.
    METHODS deliver_has_parameter_info FOR TESTING.
    METHODS deliver_has_action_class FOR TESTING.
    METHODS archive_has_no_parameter_info FOR TESTING.
    METHODS queries_are_qualified FOR TESTING.
    METHODS select_all_has_no_class FOR TESTING.
    METHODS root_keeps_node_key FOR TESTING.
    METHODS customer_assoc_keeps_own_key FOR TESTING.
    METHODS order_id_keeps_altkey_key FOR TESTING.
    METHODS deliver_keeps_action_key FOR TESTING.
    METHODS duplicate_action_keeps_keys FOR TESTING.
    METHODS select_all_keeps_query_key FOR TESTING.
    METHODS long_text_uses_root_key FOR TESTING.
    METHODS text_nodes_keep_original_keys FOR TESTING.
    METHODS text_assoc_keeps_original_key FOR TESTING.
    METHODS item_text_uses_own_root FOR TESTING.
    METHODS dependent_object_has_root_key FOR TESTING.
    METHODS every_name_has_origin_key FOR TESTING.
    METHODS unknown_kind_has_no_names FOR TESTING.
    METHODS only_own_actions_are_listed FOR TESTING.
    METHODS lock_root_is_resolved_by_name FOR TESTING.
    METHODS text_collections_are_listed FOR TESTING.
    METHODS own_nodes_have_no_dependency FOR TESTING.
    METHODS associations_follow_source FOR TESTING.
ENDCLASS.



CLASS ltcl_metadata IMPLEMENTATION.

  METHOD setup.
    " Given fresh metadata from the real sales-order configuration without instance data
    configuration = /bobf/cl_frw_factory=>get_configuration(
        /bobf/cl_frw_factory=>query_bo( '/BOBF/DEMO_SALES_ORDER' ) ).
    metadata = NEW #( configuration ).
  ENDMETHOD.


  METHOD get_config_with_extra_deliver.
    configuration->get_node_tab( IMPORTING et_node = DATA(nodes) ).
    configuration->get_assoc_tab( IMPORTING et_assoc = DATA(associations) ).
    configuration->get_act_tab( IMPORTING et_action = DATA(actions) ).

    DATA(deliver) = actions[ act_key = /bobf/if_demo_sales_order_c=>sc_action-root-deliver ].
    deliver-act_key = second_deliver_key.
    INSERT deliver INTO TABLE actions.
    cl_abap_unit_assert=>assert_subrc( msg = `The configuration must contain both DELIVER actions` ).

    result = CAST /bobf/if_frw_configuration( cl_abap_testdouble=>create( '/BOBF/IF_FRW_CONFIGURATION' ) ).
    cl_abap_testdouble=>configure_call( result )->set_parameter( name  = 'ET_NODE'
                                                                 value = nodes ).
    result->get_node_tab( ).
    cl_abap_testdouble=>configure_call( result )->set_parameter( name  = 'ET_ASSOC'
                                                                 value = associations ).
    result->get_assoc_tab( ).
    cl_abap_testdouble=>configure_call( result )->set_parameter( name  = 'ET_ACTION'
                                                                 value = actions ).
    result->get_act_tab( ).
  ENDMETHOD.


  METHOD get_all_name_lists.
    DATA(kinds) = VALUE string_table( ( zcl_bfw_metadata=>selectable_kinds-node )
                                      ( zcl_bfw_metadata=>selectable_kinds-association )
                                      ( zcl_bfw_metadata=>selectable_kinds-alternative_key )
                                      ( zcl_bfw_metadata=>selectable_kinds-action )
                                      ( zcl_bfw_metadata=>selectable_kinds-query )
                                      ( zcl_bfw_metadata=>selectable_kinds-dependent_object ) ).
    result = VALUE #( FOR kind IN kinds
                      ( kind  = kind
                        names = metadata->get_selectable_names( kind ) ) ).
  ENDMETHOD.


  METHOD nodes_include_business_nodes.
    " Given the sales-order configuration
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then root, item and their short-text nodes are selectable
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT` ] ) )
        msg = `ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM` ] ) )
        msg = `ITEM must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT_TEXT` ] ) )
        msg = `ROOT_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM_TEXT` ] ) )
        msg = `ITEM_TEXT must be selectable` ).
  ENDMETHOD.


  METHOD nodes_include_dependent_nodes.
    " Given the sales-order configuration with root and item long-text dependent objects
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then each dependent root and its qualified content node are selectable
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT_LONG_TEXT` ] ) )
        msg = `ROOT_LONG_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT_LONG_TEXT.CONTENT` ] ) )
        msg = `ROOT_LONG_TEXT.CONTENT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM_LONG_TEXT` ] ) )
        msg = `ITEM_LONG_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM_LONG_TEXT.CONTENT` ] ) )
        msg = `ITEM_LONG_TEXT.CONTENT must be selectable` ).
  ENDMETHOD.


  METHOD nodes_have_table_type_info.
    " Given the sales-order configuration
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then every returned node includes its table type
    cl_abap_unit_assert=>assert_not_initial( names ).
    LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
      cl_abap_unit_assert=>assert_not_initial(
          act = <name>-info
          msg = |Node { <name>-name } must include its table type| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD root_has_no_class.
    " Given the root node of the sales order
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then ROOT has no implementing class
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT` ] ) )
        msg = `ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_initial( names[ name = `ROOT` ]-class_name ).
  ENDMETHOD.


  METHOD nodes_exclude_technical_nodes.
    " Given the sales-order configuration with message, property and lock nodes
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then technical nodes are omitted
    cl_abap_unit_assert=>assert_not_initial( names ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( names[ name = `ROOT_MESSAGE` ] ) )
        msg = `ROOT_MESSAGE must be omitted` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( names[ name = `ROOT_PROPERTY` ] ) )
        msg = `ROOT_PROPERTY must be omitted` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( names[ name = `ROOT_LOCK` ] ) )
        msg = `ROOT_LOCK must be omitted` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( names[ name = `ITEM_MESSAGE` ] ) )
        msg = `ITEM_MESSAGE must be omitted` ).
    cl_abap_unit_assert=>assert_false(
        act = xsdbool( line_exists( names[ name = `ITEM_PROPERTY` ] ) )
        msg = `ITEM_PROPERTY must be omitted` ).
  ENDMETHOD.


  METHOD associations_are_qualified.
    " Given the sales-order configuration with navigation and short-text associations
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then each association is qualified by its source node
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ITEM` ] ) )
        msg = `ROOT.ITEM must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ROOT_TEXT` ] ) )
        msg = `ROOT.ROOT_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ROOT_TEXT_IN_LOGON_LANG` ] ) )
        msg = `ROOT.ROOT_TEXT_IN_LOGON_LANG must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM.ITEM_TEXT` ] ) )
        msg = `ITEM.ITEM_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM.TO_PARENT` ] ) )
        msg = `ITEM.TO_PARENT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM.TO_ROOT` ] ) )
        msg = `ITEM.TO_ROOT must be selectable` ).
  ENDMETHOD.


  METHOD associations_have_node_targets.
    " Given the sales-order configuration with root-to-item and item-to-parent navigation
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then their info identifies the respective target node
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ITEM` ] ) )
        msg = `ROOT.ITEM must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.ITEM` ]-info
        exp = `ITEM` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM.TO_PARENT` ] ) )
        msg = `ITEM.TO_PARENT must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ITEM.TO_PARENT` ]-info
        exp = `ROOT` ).
  ENDMETHOD.


  METHOD text_assoc_has_parameter_type.
    " Given the parameterized short-text association of ROOT
    " When resolving its metadata from the demo configuration
    DATA(association) = metadata->get_association( node = metadata->get_node( `ROOT` )
                                                   name = `ROOT_TEXT` ).

    " Then its filter type is the configured language structure
    cl_abap_unit_assert=>assert_bound( association-parameter_type ).
    cl_abap_unit_assert=>assert_equals(
        act = association-parameter_type->get_relative_name( )
        exp = `/BOBF/S_DEMO_LANGUAGE_CODE` ).
  ENDMETHOD.


  METHOD item_assoc_has_no_parameters.
    " Given the parameterless composition from ROOT to ITEM
    " When resolving its metadata from the demo configuration
    DATA(association) = metadata->get_association( node = metadata->get_node( `ROOT` )
                                                   name = `ITEM` ).

    " Then no filter type is bound
    cl_abap_unit_assert=>assert_not_bound( association-parameter_type ).
  ENDMETHOD.


  METHOD dependent_assocs_are_listed.
    " Given the sales-order configuration with the root long-text dependent object
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then its object association targets the dependent root and its content association is qualified
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ROOT_LONG_TEXT` ] ) )
        msg = `ROOT.ROOT_LONG_TEXT must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.ROOT_LONG_TEXT` ]-info
        exp = `ROOT_LONG_TEXT` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT_LONG_TEXT.CONTENT` ] ) )
        msg = `ROOT_LONG_TEXT.CONTENT must be selectable` ).
  ENDMETHOD.


  METHOD cross_bo_targets_name_objects.
    " Given the sales-order configuration with customer and product associations
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then their info identifies the foreign business object
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.CUSTOMER_ROOT` ] ) )
        msg = `ROOT.CUSTOMER_ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( names[ name = `ROOT.CUSTOMER_ROOT` ]-info CP '/BOBF/DEMO_CUSTOMER*' )
        msg = `ROOT.CUSTOMER_ROOT must identify /BOBF/DEMO_CUSTOMER` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ITEM.PRODUCT_ROOT` ] ) )
        msg = `ITEM.PRODUCT_ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( names[ name = `ITEM.PRODUCT_ROOT` ]-info CP '/BOBF/DEMO_PRODUCT*' )
        msg = `ITEM.PRODUCT_ROOT must identify /BOBF/DEMO_PRODUCT` ).
  ENDMETHOD.


  METHOD customer_assoc_has_class.
    " Given the association from the sales order to its customer
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then CUSTOMER_ROOT names its implementing class
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.CUSTOMER_ROOT` ] ) )
        msg = `ROOT.CUSTOMER_ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.CUSTOMER_ROOT` ]-class_name
        exp = `/BOBF/CL_C_DEMO_CUSTOMER_XBO` ).
  ENDMETHOD.


  METHOD technical_assocs_are_excluded.
    " Given the sales-order configuration with associations originating at technical nodes
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then no association originates at a root message, property or lock node
    cl_abap_unit_assert=>assert_not_initial( names ).
    LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
      cl_abap_unit_assert=>assert_false(
          act = xsdbool( <name>-name CP 'ROOT_MESSAGE.*' )
          msg = |Association { <name>-name } must not originate at ROOT_MESSAGE| ).
      cl_abap_unit_assert=>assert_false(
          act = xsdbool( <name>-name CP 'ROOT_PROPERTY.*' )
          msg = |Association { <name>-name } must not originate at ROOT_PROPERTY| ).
      cl_abap_unit_assert=>assert_false(
          act = xsdbool( <name>-name CP 'ROOT_LOCK.*' )
          msg = |Association { <name>-name } must not originate at ROOT_LOCK| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD alternative_keys_are_qualified.
    " Given the sales-order configuration with the order-id alternative key
    " When listing selectable alternative keys
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-alternative_key ).

    " Then the alternative key is qualified by its node
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ORDER_ID` ] ) )
        msg = `ROOT.ORDER_ID must be selectable` ).
  ENDMETHOD.


  METHOD deliver_has_parameter_info.
    " Given the sales-order configuration with the parameterized DELIVER action and no result
    " When listing selectable actions
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then DELIVER info contains exactly its parameter structure
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.DELIVER` ] ) )
        msg = `ROOT.DELIVER must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.DELIVER` ]-info
        exp = `/BOBF/S_DEMO_SALES_ORDER_HDR_D` ).
  ENDMETHOD.


  METHOD deliver_has_action_class.
    " Given the DELIVER action of the sales order
    " When listing selectable actions
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then DELIVER names its implementing class
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.DELIVER` ] ) )
        msg = `ROOT.DELIVER must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.DELIVER` ]-class_name
        exp = `/BOBF/CL_DEMO_SAM_SALES_ORDER` ).
  ENDMETHOD.


  METHOD archive_has_no_parameter_info.
    " Given the sales-order configuration with the parameterless ARCHIVE action
    " When listing selectable actions
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then ARCHIVE remains selectable with empty info
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ARCHIVE` ] ) )
        msg = `ROOT.ARCHIVE must be selectable` ).
    cl_abap_unit_assert=>assert_initial( names[ name = `ROOT.ARCHIVE` ]-info ).
  ENDMETHOD.


  METHOD queries_are_qualified.
    " Given the sales-order configuration with select-all and element-filter queries
    " When listing selectable queries
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-query ).

    " Then both queries are qualified by the root node
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.SELECT_ALL` ] ) )
        msg = `ROOT.SELECT_ALL must be selectable` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.SELECT_BY_ELEMENTS` ] ) )
        msg = `ROOT.SELECT_BY_ELEMENTS must be selectable` ).
  ENDMETHOD.


  METHOD select_all_has_no_class.
    " Given the SELECT_ALL query of the sales order
    " When listing selectable queries
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-query ).

    " Then SELECT_ALL has no implementing class
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.SELECT_ALL` ] ) )
        msg = `ROOT.SELECT_ALL must be selectable` ).
    cl_abap_unit_assert=>assert_initial( names[ name = `ROOT.SELECT_ALL` ]-class_name ).
  ENDMETHOD.


  METHOD root_keeps_node_key.
    " Given the root node of the sales order
    " When listing selectable nodes
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then the configured root node key is its only origin key
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT` ] ) )
        msg = `ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_node-root ) ) ).
  ENDMETHOD.


  METHOD customer_assoc_keeps_own_key.
    " Given the association from the sales order to its customer
    " When listing selectable associations
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then its only origin key is the association key defined on the sales order
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.CUSTOMER_ROOT` ] ) )
        msg = `ROOT.CUSTOMER_ROOT must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.CUSTOMER_ROOT` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_association-root-customer_root ) ) ).
  ENDMETHOD.


  METHOD order_id_keeps_altkey_key.
    " Given the alternative key for the sales order ID
    " When listing selectable alternative keys
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-alternative_key ).

    " Then its only origin key identifies ORDER_ID in the configuration
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.ORDER_ID` ] ) )
        msg = `ROOT.ORDER_ID must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.ORDER_ID` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_alternative_key-root-order_id ) ) ).
  ENDMETHOD.


  METHOD deliver_keeps_action_key.
    " Given the DELIVER action of the sales order
    " When listing selectable actions
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then the configured action key is its only origin key
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.DELIVER` ] ) )
        msg = `ROOT.DELIVER must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.DELIVER` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_action-root-deliver ) ) ).
  ENDMETHOD.


  METHOD duplicate_action_keeps_keys.
    " Given a second DELIVER on the same node with a different action key
    DATA(originals) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).
    DATA(enhanced_metadata) = NEW zcl_bfw_metadata( get_config_with_extra_deliver( ) ).

    " When listing the enhanced sales order's actions
    DATA(actions) = enhanced_metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then every name still occurs once and DELIVER carries both keys in either order
    cl_abap_unit_assert=>assert_equals(
        act = VALUE string_table( FOR action IN actions ( action-name ) )
        exp = VALUE string_table( FOR original IN originals ( original-name ) ) ).
    DATA(keys) = actions[ name = `ROOT.DELIVER` ]-origin_keys.
    cl_abap_unit_assert=>assert_equals(
        act = lines( keys )
        exp = 2 ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_sales_order_c=>sc_action-root-deliver )
        table = keys ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = second_deliver_key )
        table = keys ).
  ENDMETHOD.


  METHOD select_all_keeps_query_key.
    " Given the SELECT_ALL query of the sales order
    " When listing selectable queries
    DATA(names) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-query ).

    " Then the configured query key is its only origin key
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( names[ name = `ROOT.SELECT_ALL` ] ) )
        msg = `ROOT.SELECT_ALL must be selectable` ).
    cl_abap_unit_assert=>assert_equals(
        act = names[ name = `ROOT.SELECT_ALL` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_query-root-select_all ) ) ).
  ENDMETHOD.


  METHOD long_text_uses_root_key.
    " Given the root long text as a dependent object of the sales order
    " When listing selectable names of every kind
    DATA(lists) = get_all_name_lists( ).
    DATA(nodes) = lists[ kind = zcl_bfw_metadata=>selectable_kinds-node ]-names.

    " Then the dependent object includes both its root and its content node
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( nodes[ name             = `ROOT_LONG_TEXT`
                                          dependent_object = `ROOT_LONG_TEXT` ] ) )
        msg = `ROOT_LONG_TEXT must belong to the root long text` ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( nodes[ name             = `ROOT_LONG_TEXT.CONTENT`
                                          dependent_object = `ROOT_LONG_TEXT` ] ) )
        msg = `ROOT_LONG_TEXT.CONTENT must belong to the root long text` ).

    " Every entry of this dependent object includes the root key from the sales order
    LOOP AT lists ASSIGNING FIELD-SYMBOL(<list>).
      LOOP AT <list>-names ASSIGNING FIELD-SYMBOL(<name>) WHERE dependent_object = `ROOT_LONG_TEXT`.
        cl_abap_unit_assert=>assert_table_contains(
            line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_sales_order_c=>sc_node-root_long_text )
            table = <name>-origin_keys
            msg   = |{ <list>-kind } { <name>-name } must include the key of ROOT_LONG_TEXT| ).
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD text_nodes_keep_original_keys.
    " Given the text collection attached to the sales order root
    DATA(content) = metadata->get_node( `ROOT_LONG_TEXT.CONTENT` ).

    " When listing its selectable nodes
    DATA(nodes) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then both nodes retain their text collection keys and CONTENT keeps its runtime key
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_textcollection_c=>sc_node-root )
        table = nodes[ name = `ROOT_LONG_TEXT` ]-origin_keys
        msg   = `ROOT_LONG_TEXT must include the root key of the text collection` ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_textcollection_c=>sc_node-content )
        table = nodes[ name = `ROOT_LONG_TEXT.CONTENT` ]-origin_keys
        msg   = `ROOT_LONG_TEXT.CONTENT must include the content key of the text collection` ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = content-key )
        table = nodes[ name = `ROOT_LONG_TEXT.CONTENT` ]-origin_keys
        msg   = `ROOT_LONG_TEXT.CONTENT must include its runtime node key` ).
  ENDMETHOD.


  METHOD text_assoc_keeps_original_key.
    " Given the association from the root of the text collection to its content
    DATA(association) = metadata->get_association( node = metadata->get_node( `ROOT_LONG_TEXT` )
                                                   name = `CONTENT` ).

    " When listing selectable associations
    DATA(associations) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then the association retains its original key alongside its runtime key
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_textcollection_c=>sc_association-root-content )
        table = associations[ name = `ROOT_LONG_TEXT.CONTENT` ]-origin_keys
        msg   = `ROOT_LONG_TEXT.CONTENT must include the association key of the text collection` ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = association-key )
        table = associations[ name = `ROOT_LONG_TEXT.CONTENT` ]-origin_keys
        msg   = `ROOT_LONG_TEXT.CONTENT must include its runtime association key` ).
  ENDMETHOD.


  METHOD item_text_uses_own_root.
    " Given the same text collection attached to both the sales order root and its items
    " When listing the origin keys of the item text content
    DATA(nodes) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).
    DATA(origin_keys) = nodes[ name = `ITEM_LONG_TEXT.CONTENT` ]-origin_keys.

    " Then the shared content key belongs with the item text root alone
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_textcollection_c=>sc_node-content )
        table = origin_keys ).
    cl_abap_unit_assert=>assert_table_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_sales_order_c=>sc_node-item_long_text )
        table = origin_keys ).
    cl_abap_unit_assert=>assert_table_not_contains(
        line  = VALUE /bobf/s_frw_key( key = /bobf/if_demo_sales_order_c=>sc_node-root_long_text )
        table = origin_keys ).
  ENDMETHOD.


  METHOD dependent_object_has_root_key.
    " Given the text collection attached to the sales order root
    " When listing selectable dependent objects
    DATA(objects) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-dependent_object ).

    " Then the dependent object itself has only its root key in the sales order
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( line_exists( objects[ name = `ROOT_LONG_TEXT` ] ) )
        msg = `ROOT_LONG_TEXT must be a selectable dependent object` ).
    cl_abap_unit_assert=>assert_equals(
        act = objects[ name = `ROOT_LONG_TEXT` ]-origin_keys
        exp = VALUE /bobf/t_frw_key( ( key = /bobf/if_demo_sales_order_c=>sc_node-root_long_text ) ) ).
  ENDMETHOD.


  METHOD every_name_has_origin_key.
    " Given the sales order and its dependent objects
    " When listing selectable names of every kind
    DATA(lists) = get_all_name_lists( ).

    " Then every selectable entry has at least one key and every key is populated
    LOOP AT lists ASSIGNING FIELD-SYMBOL(<list>).
      cl_abap_unit_assert=>assert_not_initial(
          act = <list>-names
          msg = |The sales order must have selectable entries of kind { <list>-kind }| ).
      LOOP AT <list>-names ASSIGNING FIELD-SYMBOL(<name>).
        cl_abap_unit_assert=>assert_not_initial(
            act = <name>-origin_keys
            msg = |{ <list>-kind } { <name>-name } must have an origin key| ).
        LOOP AT <name>-origin_keys ASSIGNING FIELD-SYMBOL(<origin>).
          cl_abap_unit_assert=>assert_not_initial(
              act = <origin>-key
              msg = |{ <list>-kind } { <name>-name } must have no initial origin keys| ).
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD unknown_kind_has_no_names.
    " Given the sales-order configuration and an unsupported selectable kind
    " When listing names for that kind
    DATA(names) = metadata->get_selectable_names( `unknown_kind` ).

    " Then no names are returned
    cl_abap_unit_assert=>assert_initial( names ).
  ENDMETHOD.


  METHOD only_own_actions_are_listed.
    " Given the sales order with business and framework actions
    " When listing selectable actions across all nodes
    DATA(actions) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-action ).

    " Then only the two business actions are offered
    cl_abap_unit_assert=>assert_equals(
        act = VALUE string_table( FOR action IN actions ( action-name ) )
        exp = VALUE string_table( ( `ROOT.ARCHIVE` )
                                  ( `ROOT.DELIVER` ) ) ).
  ENDMETHOD.


  METHOD lock_root_is_resolved_by_name.
    " Given the root node of the sales order
    DATA(root) = metadata->get_node( `ROOT` ).

    " When requesting its framework lock action explicitly
    DATA(action) = metadata->get_action( node = root
                                         name = `LOCK_ROOT` ).

    " Then the configured key is still available
    cl_abap_unit_assert=>assert_equals(
        act = action-key
        exp = /bobf/if_demo_sales_order_c=>sc_action-root-lock_root ).
  ENDMETHOD.


  METHOD text_collections_are_listed.
    " Given the same text collection attached at the root and at the item
    " When listing selectable dependent objects
    DATA(objects) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-dependent_object ).

    " Then both attachments are listed under their own names with the defining business object
    cl_abap_unit_assert=>assert_equals(
        act = VALUE zcl_bfw_metadata=>selectable_names( FOR object IN objects
                                                       ( name = object-name
                                                         info = object-info ) )
        exp = VALUE zcl_bfw_metadata=>selectable_names(
            ( name = `ITEM_LONG_TEXT` info = `/BOBF/DEMO_TEXT_COLLECTION` )
            ( name = `ROOT_LONG_TEXT` info = `/BOBF/DEMO_TEXT_COLLECTION` ) ) ).
  ENDMETHOD.


  METHOD own_nodes_have_no_dependency.
    " Given the sales order and its own short-text node
    " When listing selectable nodes
    DATA(nodes) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-node ).

    " Then neither node belongs to a dependent object
    cl_abap_unit_assert=>assert_initial( nodes[ name = `ROOT` ]-dependent_object ).
    cl_abap_unit_assert=>assert_initial( nodes[ name = `ROOT_TEXT` ]-dependent_object ).
  ENDMETHOD.


  METHOD associations_follow_source.
    " Given associations starting in the sales order and in its root text collection
    " When listing selectable associations
    DATA(associations) = metadata->get_selectable_names( zcl_bfw_metadata=>selectable_kinds-association ).

    " Then only the association from the text collection names a dependent object
    cl_abap_unit_assert=>assert_equals(
        act = associations[ name = `ROOT_LONG_TEXT.CONTENT` ]-dependent_object
        exp = `ROOT_LONG_TEXT` ).
    cl_abap_unit_assert=>assert_initial( associations[ name = `ROOT.ITEM` ]-dependent_object ).
  ENDMETHOD.
ENDCLASS.
