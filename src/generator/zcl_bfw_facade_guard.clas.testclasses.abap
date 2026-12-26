CLASS ltcl_facade_guard DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES directory_entries TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    TYPES nodes TYPE STANDARD TABLE OF /bobf/obm_node WITH EMPTY KEY.
    TYPES associations TYPE STANDARD TABLE OF /bobf/obm_assoc WITH EMPTY KEY.
    TYPES alternative_keys TYPE STANDARD TABLE OF /bobf/obm_altkey WITH EMPTY KEY.
    TYPES actions TYPE STANDARD TABLE OF /bobf/act_list WITH EMPTY KEY.
    TYPES queries TYPE STANDARD TABLE OF /bobf/obm_query WITH EMPTY KEY.

    CONSTANTS order_association_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000001'.
    CONSTANTS log_root_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000009'.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS get_namespaced_guard
      RETURNING
        VALUE(result) TYPE REF TO zcl_bfw_facade_guard.
    METHODS insert_yard_entries.
    METHODS insert_order_association.
    METHODS insert_log_root.
    METHODS get_log_association
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_guard=>entry.
    METHODS insert_local_type
      IMPORTING
        type_name TYPE tadir-obj_name.
    METHODS insert_facade_and_local_type
      IMPORTING
        package TYPE tadir-devclass.

    METHODS standard_action_is_allowed FOR TESTING.
    METHODS customer_action_is_rejected FOR TESTING.
    METHODS customer_node_is_rejected FOR TESTING.
    METHODS customer_class_is_rejected FOR TESTING.
    METHODS second_type_is_checked FOR TESTING.
    METHODS inner_y_and_z_are_allowed FOR TESTING.
    METHODS sap_yard_names_are_allowed FOR TESTING.
    METHODS sap_node_type_is_checked FOR TESTING.
    METHODS enhancement_node_is_rejected FOR TESTING.
    METHODS association_definer_is_checked FOR TESTING.
    METHODS node_definer_is_checked FOR TESTING.
    METHODS altkey_definer_is_checked FOR TESTING.
    METHODS action_definer_is_checked FOR TESTING.
    METHODS query_definer_is_checked FOR TESTING.
    METHODS sap_definer_is_allowed FOR TESTING.
    METHODS unknown_origin_is_allowed FOR TESTING.
    METHODS empty_origin_keys_are_allowed FOR TESTING.
    METHODS second_key_finds_enhancement FOR TESTING.
    METHODS third_key_finds_enhancement FOR TESTING.
    METHODS unknown_origins_are_allowed FOR TESTING.
    METHODS first_matching_key_wins FOR TESTING.
    METHODS name_precedes_definer FOR TESTING.
    METHODS definer_precedes_class FOR TESTING.
    METHODS class_precedes_type FOR TESTING.
    METHODS customer_allows_enhancement FOR TESTING.
    METHODS facade_name_is_uppercase FOR TESTING.
    METHODS customer_facade_allows_y_names FOR TESTING.
    METHODS local_type_is_rejected FOR TESTING.
    METHODS local_action_class_is_rejected FOR TESTING.
    METHODS local_facade_allows_local_type FOR TESTING.
    METHODS local_namespace_allows_type FOR TESTING.
    METHODS local_namespace_checks_names FOR TESTING.
    METHODS existing_facade_keeps_zmain FOR TESTING.
    METHODS existing_facade_stays_local FOR TESTING.
ENDCLASS.



CLASS ltcl_facade_guard IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create(
        i_dependency_list = VALUE #( ( 'TADIR' )
                                     ( '/BOBF/OBM_NODE' )
                                     ( '/BOBF/OBM_ASSOC' )
                                     ( '/BOBF/OBM_ALTKEY' )
                                     ( '/BOBF/ACT_LIST' )
                                     ( '/BOBF/OBM_QUERY' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.


  METHOD setup.
    environment->clear_doubles( ).
  ENDMETHOD.


  METHOD get_namespaced_guard.
    result = NEW #( facade_name = `/ABCD/CL_FACADE`
                    package     = `/ABCD/MAIN` ).
  ENDMETHOD.


  METHOD insert_yard_entries.
    environment->insert_test_data( i_data = VALUE nodes(
        ( name = '/SAPYL/YARD_ORDER' node_name = 'YARD_TASK' )
        ( name = 'ZENH_YARD'         node_name = 'YARD_PLAN' ) ) ).
    environment->insert_test_data( i_data = VALUE associations(
        ( name = '/SAPYL/YARD_ORDER' assoc_name = 'YARD_TU' ) ) ).
    environment->insert_test_data( i_data = VALUE alternative_keys(
        ( name = '/SAPYL/YARD_ORDER' altkey_name = 'YARD_ORDER_NO' ) ) ).
    environment->insert_test_data( i_data = VALUE actions(
        ( name = '/SAPYL/YARD_ORDER' act_name = 'YARD_CHECK' ) ) ).
    environment->insert_test_data( i_data = VALUE queries(
        ( name = '/SAPYL/YARD_ORDER' query_name = 'YARD_QUERY' ) ) ).
  ENDMETHOD.


  METHOD insert_order_association.
    environment->insert_test_data( i_data = VALUE associations(
        ( name = 'ZENH_ORDER' assoc_key = order_association_key assoc_name = 'TO_ROOT' ) ) ).
  ENDMETHOD.


  METHOD insert_log_root.
    environment->insert_test_data( i_data = VALUE nodes(
        ( name = 'ZENH_STATUS' node_key = log_root_key node_name = 'STATUS_LOG' ) ) ).
  ENDMETHOD.


  METHOD get_log_association.
    CONSTANTS runtime_key TYPE /bobf/conf_key VALUE '0000000000000000000000000000000A'.

    " A dependent association has its runtime key, the root key in the host and its original association key
    result = VALUE #( name        = `STATUS_LOG.TO_ROOT`
                      origin_keys = VALUE #( ( key = runtime_key )
                                             ( key = log_root_key )
                                             ( key = order_association_key ) ) ).
  ENDMETHOD.


  METHOD insert_local_type.
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'TTYP' obj_name = type_name devclass = '$TMP' ) ) ).
  ENDMETHOD.


  METHOD insert_facade_and_local_type.
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'CLAS' obj_name = 'ZCL_FACADE' devclass = package )
        ( pgmid = 'R3TR' object = 'TTYP' obj_name = 'ZT_TEST'    devclass = '$TMP' ) ) ).
  ENDMETHOD.


  METHOD standard_action_is_allowed.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When checking a standard action with its class and key table
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT.DELIVER`
                                                 class_name = `/BOBF/CL_DEMO`
                                                 type_names = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the facade may use the action
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD customer_action_is_rejected.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When a customer action belongs to a standard node
    DATA(problem) = guard->get_problem( VALUE #( name = `ROOT.YTM_A_COPY` ) ).

    " Then the problem identifies the action and the facade
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `YTM_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD customer_node_is_rejected.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When only the source node of an association has a customer name
    DATA(problem) = guard->get_problem( VALUE #( name = `ZROOT_TEXT.TEXT` ) ).

    " Then the problem identifies the source node
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZROOT_TEXT*` ).
  ENDMETHOD.


  METHOD customer_class_is_rejected.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When a customer class implements an action with a standard name
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT.UPDATE_TEXT`
                                                 class_name = `ZCL_A_UPDATE_TEXT` ) ).

    " Then the problem identifies the implementing class
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZCL_A_UPDATE_TEXT*` ).
  ENDMETHOD.


  METHOD second_type_is_checked.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When the second type in a signature is a customer type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT.PRIORITY`
                                                 type_names = VALUE #( ( `/BOBF/T_FRW_KEY` )
                                                                       ( `ZT_PRIORITY` ) ) ) ).

    " Then the problem identifies that type
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZT_PRIORITY*` ).
  ENDMETHOD.


  METHOD inner_y_and_z_are_allowed.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When Y and Z occur inside a name
    DATA(problem) = guard->get_problem( VALUE #( name = `ROOT.QUARTZ_YARD` ) ).

    " Then neither letter makes the entry a customer object
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD sap_yard_names_are_allowed.
    " Given a yard order whose SAP configuration defines names starting with Y
    insert_yard_entries( ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the node and each kind of entry on it
    DATA(node_problem) = guard->get_problem( VALUE #( name = `YARD_TASK` ) ).
    DATA(association_problem) = guard->get_problem( VALUE #( name = `YARD_TASK.YARD_TU` ) ).
    DATA(key_problem) = guard->get_problem( VALUE #( name = `YARD_TASK.YARD_ORDER_NO` ) ).
    DATA(action_problem) = guard->get_problem( VALUE #( name = `YARD_TASK.YARD_CHECK` ) ).
    DATA(query_problem) = guard->get_problem( VALUE #( name = `YARD_TASK.YARD_QUERY` ) ).

    " Then the facade may use all five names
    cl_abap_unit_assert=>assert_initial( node_problem ).
    cl_abap_unit_assert=>assert_initial( association_problem ).
    cl_abap_unit_assert=>assert_initial( key_problem ).
    cl_abap_unit_assert=>assert_initial( action_problem ).
    cl_abap_unit_assert=>assert_initial( query_problem ).
  ENDMETHOD.


  METHOD sap_node_type_is_checked.
    " Given a node whose name SAP defines
    insert_yard_entries( ).
    DATA(guard) = get_namespaced_guard( ).

    " When its signature uses a customer type
    DATA(problem) = guard->get_problem( VALUE #( name       = `YARD_TASK`
                                                 type_names = VALUE #( ( `ZT_YARD_TASK` ) ) ) ).

    " Then the problem identifies the customer type
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZT_YARD_TASK*` ).
  ENDMETHOD.


  METHOD enhancement_node_is_rejected.
    " Given a yard order extended by ZENH_YARD
    insert_yard_entries( ).
    DATA(guard) = get_namespaced_guard( ).

    " When only the customer enhancement defines the node
    DATA(problem) = guard->get_problem( VALUE #( name = `YARD_PLAN` ) ).

    " Then the node still counts as a customer object
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*YARD_PLAN*` ).
  ENDMETHOD.


  METHOD association_definer_is_checked.
    " Given an association added by ZENH_ORDER
    insert_order_association( ).
    DATA(guard) = get_namespaced_guard( ).

    " When only its origin key reveals the enhancement
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG.TO_ROOT`
                                                 origin_keys = VALUE #( ( key = order_association_key ) )
                                                 type_names  = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the problem identifies the enhancement and the facade
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_ORDER is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD node_definer_is_checked.
    " Given a node added by a customer enhancement starting with Y
    CONSTANTS status_log_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000002'.
    environment->insert_test_data( i_data = VALUE nodes(
        ( name = 'YENH_ORDER' node_key = status_log_key node_name = 'STATUS_LOG' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the neutral node name with its node key
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG`
                                                 origin_keys = VALUE #( ( key = status_log_key ) ) ) ).

    " Then the problem names the enhancement that defines the node
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*YENH_ORDER*` ).
  ENDMETHOD.


  METHOD altkey_definer_is_checked.
    " Given an alternative key added by ZENH_ORDER
    CONSTANTS order_number_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000003'.
    environment->insert_test_data( i_data = VALUE alternative_keys(
        ( name = 'ZENH_ORDER' altkey_key = order_number_key altkey_name = 'ORDER_NUMBER' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the neutral name with the alternative key's own key
    DATA(problem) = guard->get_problem( VALUE #( name        = `ROOT.ORDER_NUMBER`
                                                 origin_keys = VALUE #( ( key = order_number_key ) ) ) ).

    " Then the problem names the enhancement that defines the alternative key
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZENH_ORDER*` ).
  ENDMETHOD.


  METHOD action_definer_is_checked.
    " Given an action added by ZENH_ORDER
    CONSTANTS release_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000004'.
    environment->insert_test_data( i_data = VALUE actions(
        ( name = 'ZENH_ORDER' act_key = release_key act_name = 'RELEASE' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the neutral action name with its action key
    DATA(problem) = guard->get_problem( VALUE #( name        = `ROOT.RELEASE`
                                                 origin_keys = VALUE #( ( key = release_key ) ) ) ).

    " Then the problem names the enhancement that defines the action
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZENH_ORDER*` ).
  ENDMETHOD.


  METHOD query_definer_is_checked.
    " Given a query added by ZENH_ORDER
    CONSTANTS open_orders_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000005'.
    environment->insert_test_data( i_data = VALUE queries(
        ( name = 'ZENH_ORDER' query_key = open_orders_key query_name = 'OPEN_ORDERS' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the neutral query name with its query key
    DATA(problem) = guard->get_problem( VALUE #( name        = `ROOT.OPEN_ORDERS`
                                                 origin_keys = VALUE #( ( key = open_orders_key ) ) ) ).

    " Then the problem names the enhancement that defines the query
    cl_abap_unit_assert=>assert_char_cp(
        act = problem
        exp = `*ZENH_ORDER*` ).
  ENDMETHOD.


  METHOD sap_definer_is_allowed.
    " Given the association defined by the SAP business object /SCMTMS/TOR
    CONSTANTS transportation_order_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000006'.
    environment->insert_test_data( i_data = VALUE associations(
        ( name = '/SCMTMS/TOR' assoc_key = transportation_order_key assoc_name = 'TO_ROOT' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When checking the association with its origin key
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG.TO_ROOT`
                                                 origin_keys = VALUE #( ( key = transportation_order_key ) )
                                                 type_names  = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the facade may use the association
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD unknown_origin_is_allowed.
    " Given a customer association with the same name but a different key
    CONSTANTS unknown_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000007'.
    insert_order_association( ).
    DATA(guard) = get_namespaced_guard( ).

    " When no configuration entry has the supplied origin key
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG.TO_ROOT`
                                                 origin_keys = VALUE #( ( key = unknown_key ) )
                                                 type_names  = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the matching name alone does not implicate the enhancement
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD empty_origin_keys_are_allowed.
    " Given a customer association with an initial key
    environment->insert_test_data( i_data = VALUE associations(
        ( name = 'ZENH_ORDER' assoc_name = 'TO_ROOT' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When the entry has no origin keys
    DATA(problem) = guard->get_problem( VALUE #( name       = `STATUS_LOG.TO_ROOT`
                                                 type_names = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the initial key cannot link the entry to the enhancement
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD second_key_finds_enhancement.
    " Given an enhancement that added the dependent root to the host
    insert_log_root( ).
    DATA(guard) = get_namespaced_guard( ).

    " When only the second origin key identifies an enhancement
    DATA(problem) = guard->get_problem( get_log_association( ) ).

    " Then the problem names the enhancement that added the root
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_STATUS is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD third_key_finds_enhancement.
    " Given an enhancement that added the association to the dependent object's own business object
    insert_order_association( ).
    DATA(guard) = get_namespaced_guard( ).

    " When only the third origin key identifies an enhancement
    DATA(problem) = guard->get_problem( get_log_association( ) ).

    " Then the problem names the enhancement that added the association
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_ORDER is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD unknown_origins_are_allowed.
    " Given a facade in a namespace and an empty configuration
    DATA(guard) = get_namespaced_guard( ).

    " When all three origin keys of the association are unknown
    DATA(problem) = guard->get_problem( get_log_association( ) ).

    " Then the facade may use the association
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD first_matching_key_wins.
    " Given separate customer enhancements for the dependent root and its association
    insert_log_root( ).
    insert_order_association( ).
    DATA(guard) = get_namespaced_guard( ).

    " When the root key precedes the original association key
    DATA(problem) = guard->get_problem( get_log_association( ) ).

    " Then the problem identifies the first enhancement in origin key order
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_STATUS is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD name_precedes_definer.
    " Given a customer action added by a customer enhancement
    CONSTANTS copy_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000008'.
    environment->insert_test_data( i_data = VALUE actions(
        ( name = 'ZENH_ORDER' act_key = copy_key act_name = 'YTM_A_COPY' ) ) ).
    DATA(guard) = get_namespaced_guard( ).

    " When both the action name and the origin identify customer objects
    DATA(problem) = guard->get_problem( VALUE #( name        = `ROOT.YTM_A_COPY`
                                                 origin_keys = VALUE #( ( key = copy_key ) ) ) ).

    " Then the action name takes precedence
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `YTM_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD definer_precedes_class.
    " Given a neutral association name added by ZENH_ORDER
    insert_order_association( ).
    DATA(guard) = get_namespaced_guard( ).

    " When the implementing class and a signature type are also customer objects
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG.TO_ROOT`
                                                 origin_keys = VALUE #( ( key = order_association_key ) )
                                                 class_name  = `ZCL_TO_ROOT`
                                                 type_names  = VALUE #( ( `ZT_ORDER` ) ) ) ).

    " Then the enhancement takes precedence
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_ORDER is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD class_precedes_type.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When the implementing class and a signature type are the only customer objects
    DATA(problem) = guard->get_problem( VALUE #( name       = `STATUS_LOG.TO_ROOT`
                                                 class_name = `ZCL_TO_ROOT`
                                                 type_names = VALUE #( ( `ZT_ORDER` ) ) ) ).

    " Then the implementing class takes precedence
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZCL_TO_ROOT is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD customer_allows_enhancement.
    " Given a customer facade and an association added by ZENH_ORDER
    insert_order_association( ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When the association's origin key identifies the customer enhancement
    DATA(problem) = guard->get_problem( VALUE #( name        = `STATUS_LOG.TO_ROOT`
                                                 origin_keys = VALUE #( ( key = order_association_key ) )
                                                 type_names  = VALUE #( ( `/BOBF/T_FRW_KEY` ) ) ) ).

    " Then the customer facade may use the association
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD facade_name_is_uppercase.
    " Given a facade name in lower case
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `/abcd/cl_facade`
                                            package     = `/ABCD/MAIN` ).

    " When a customer action is rejected
    DATA(problem) = guard->get_problem( VALUE #( name = `ROOT.YTM_A_COPY` ) ).

    " Then the problem names the facade in upper case
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `YTM_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD customer_facade_allows_y_names.
    " Given a customer facade and transportable customer objects
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'CLAS' obj_name = 'YCL_A_COPY' devclass = 'ZMAIN' )
        ( pgmid = 'R3TR' object = 'TABL' obj_name = 'YTM_S_COPY' devclass = 'ZMAIN' ) ) ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When the action, its class and its parameter type all have customer names
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT.YTM_A_COPY`
                                                 class_name = `YCL_A_COPY`
                                                 type_names = VALUE #( ( `YTM_S_COPY` ) ) ) ).

    " Then the facade may use all three
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD local_type_is_rejected.
    " Given a transportable customer facade and a table type in $TMP
    insert_local_type( 'ZT_TEST' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When the root signature uses the local type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                 type_names = VALUE #( ( `ZT_TEST` ) ) ) ).

    " Then the problem explains why the type cannot be transported with the facade
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZT_TEST is in the local package $TMP and would not be transported with ZCL_FACADE` ).
  ENDMETHOD.


  METHOD local_action_class_is_rejected.
    " Given a transportable customer facade and an action class in $ZLOCAL
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'CLAS' obj_name = 'ZCL_A_UPDATE_TEXT' devclass = '$ZLOCAL' ) ) ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When checking the action
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT.UPDATE_TEXT`
                                                 class_name = `ZCL_A_UPDATE_TEXT` ) ).

    " Then the problem names the package of the implementing class
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZCL_A_UPDATE_TEXT is in the local package $ZLOCAL and would not be transported with ZCL_FACADE` ).
  ENDMETHOD.


  METHOD local_facade_allows_local_type.
    " Given a customer facade and a table type in $TMP
    insert_local_type( 'ZT_TEST' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `$TMP` ).

    " When the root signature uses the local type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                 type_names = VALUE #( ( `ZT_TEST` ) ) ) ).

    " Then the local facade may use the type
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD local_namespace_allows_type.
    " Given a facade and a table type in the same namespace and local package
    insert_local_type( '/ABCD/T_TEST' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `/ABCD/CL_FACADE`
                                            package     = `$TMP` ).

    " When the root signature uses the local type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                 type_names = VALUE #( ( `/ABCD/T_TEST` ) ) ) ).

    " Then the local facade may use the type
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD local_namespace_checks_names.
    " Given a namespaced facade and a customer type in $TMP
    insert_local_type( 'ZT_TEST' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `/ABCD/CL_FACADE`
                                            package     = `$TMP` ).

    " When checking a customer action and a node that uses the local customer type
    DATA(action_problem) = guard->get_problem( VALUE #( name = `ROOT.YTM_A_COPY` ) ).
    DATA(type_problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                      type_names = VALUE #( ( `ZT_TEST` ) ) ) ).

    " Then the namespace restriction still applies to both
    cl_abap_unit_assert=>assert_equals(
        act = action_problem
        exp = `YTM_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
    cl_abap_unit_assert=>assert_equals(
        act = type_problem
        exp = `ZT_TEST is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD existing_facade_keeps_zmain.
    " Given a facade already in ZMAIN even though the caller requests $TMP
    insert_facade_and_local_type( 'ZMAIN' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `$TMP` ).

    " When the root signature uses a local type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                 type_names = VALUE #( ( `ZT_TEST` ) ) ) ).

    " Then the existing package still requires a transportable type
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZT_TEST is in the local package $TMP and would not be transported with ZCL_FACADE` ).
  ENDMETHOD.


  METHOD existing_facade_stays_local.
    " Given a facade already in $TMP even though the caller requests ZMAIN
    insert_facade_and_local_type( '$TMP' ).
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When the root signature uses a local type
    DATA(problem) = guard->get_problem( VALUE #( name       = `ROOT`
                                                 type_names = VALUE #( ( `ZT_TEST` ) ) ) ).

    " Then the existing local facade may still use the type
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.
ENDCLASS.
