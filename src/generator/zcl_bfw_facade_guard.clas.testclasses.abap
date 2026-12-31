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

    CONSTANTS missing_enhancement TYPE string
      VALUE `added by the customer enhancement ZENH_ORDER, which is not included`.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS get_namespaced_guard
      IMPORTING
        package       TYPE string DEFAULT `/ABCD/MAIN`
      RETURNING
        VALUE(result) TYPE REF TO zcl_bfw_facade_guard.
    METHODS insert_yard_entries.
    METHODS get_order_action
      IMPORTING
        package       TYPE string DEFAULT `ZORDER_ENH`
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_guard=>entry.
    METHODS get_copy_action
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_guard=>entry.
    METHODS get_shared_action
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_guard=>entry.
    METHODS get_standard_action
      IMPORTING
        enhancement   TYPE string
        package       TYPE string OPTIONAL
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
    METHODS namespace_requires_inclusion FOR TESTING.
    METHODS z_facade_requires_inclusion FOR TESTING.
    METHODS y_facade_requires_inclusion FOR TESTING.
    METHODS inclusion_allows_y_and_z FOR TESTING.
    METHODS enhancement_precedes_names FOR TESTING.
    METHODS one_inclusion_is_not_enough FOR TESTING.
    METHODS both_enhancements_are_allowed FOR TESTING.
    METHODS inclusions_accumulate FOR TESTING.
    METHODS sap_enhancement_is_allowed FOR TESTING.
    METHODS partner_enhancement_is_allowed FOR TESTING.
    METHODS sap_enhancement_checks_class FOR TESTING.
    METHODS partner_checks_action_name FOR TESTING.
    METHODS partner_checks_customer_type FOR TESTING.
    METHODS local_enhancement_is_rejected FOR TESTING.
    METHODS local_inclusion_is_allowed FOR TESTING.
    METHODS local_facade_needs_inclusion FOR TESTING.
    METHODS local_sap_enhancement_fails FOR TESTING.
    METHODS local_partner_enh_is_rejected FOR TESTING.
    METHODS inclusion_checks_local_class FOR TESTING.
    METHODS customer_text_bo_is_rejected FOR TESTING.
    METHODS z_facade_allows_customer_bo FOR TESTING.
    METHODS sap_text_bo_is_allowed FOR TESTING.
    METHODS class_precedes_type FOR TESTING.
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
                    package     = package ).
  ENDMETHOD.


  METHOD insert_yard_entries.
    environment->insert_test_data( i_data = VALUE nodes(
        ( name = '/SAPYL/YARD_ORDER' node_name = 'YARD_TASK' )
        ( name = 'ZENH_YARD'         node_name = 'YARD_PLAN' extension = abap_true ) ) ).
    environment->insert_test_data( i_data = VALUE associations(
        ( name = '/SAPYL/YARD_ORDER' assoc_name = 'YARD_TU' ) ) ).
    environment->insert_test_data( i_data = VALUE alternative_keys(
        ( name = '/SAPYL/YARD_ORDER' altkey_name = 'YARD_ORDER_NO' ) ) ).
    environment->insert_test_data( i_data = VALUE actions(
        ( name = '/SAPYL/YARD_ORDER' act_name = 'YARD_CHECK' ) ) ).
    environment->insert_test_data( i_data = VALUE queries(
        ( name = '/SAPYL/YARD_ORDER' query_name = 'YARD_QUERY' ) ) ).
  ENDMETHOD.


  METHOD get_order_action.
    result = VALUE #( name         = `ROOT.DELIVER`
                      class_name   = `/ABCD/CL_DELIVER`
                      type_names   = VALUE #( ( `/ABCD/T_ORDER` ) )
                      enhancements = VALUE #( ( name            = `ZENH_ORDER`
                                                enhanced_object = `/ABCD/ORDER`
                                                package         = package
                                                is_customer     = abap_true ) ) ).
  ENDMETHOD.


  METHOD get_copy_action.
    result = get_order_action( ).
    result-name = `ROOT.YTM_A_COPY`.
    result-class_name = `YCL_A_COPY`.
    result-type_names = VALUE #( ( `ZT_COPY` ) ).
  ENDMETHOD.


  METHOD get_shared_action.
    result = get_order_action( ).
    INSERT VALUE #( name            = `ZENH_SHIPPING`
                    enhanced_object = `/ABCD/ORDER`
                    package         = `ZSHIPPING`
                    is_customer     = abap_true ) INTO TABLE result-enhancements.
  ENDMETHOD.


  METHOD get_standard_action.
    result = VALUE #( name         = `ROOT.DELIVER`
                      enhancements = VALUE #( ( name            = enhancement
                                                enhanced_object = `/ABCD/ORDER`
                                                package         = package ) ) ).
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


  METHOD namespace_requires_inclusion.
    " Given a facade in a namespace and a customer enhancement
    DATA(guard) = get_namespaced_guard( ).

    " When the action, its class and its types all have neutral names
    DATA(problem) = guard->get_problem( get_order_action( ) ).

    " Then the enhancement still needs to be included
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = missing_enhancement ).
  ENDMETHOD.


  METHOD z_facade_requires_inclusion.
    " Given a facade whose name starts with Z
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When the facade has not included the enhancement behind DELIVER
    DATA(problem) = guard->get_problem( get_order_action( ) ).

    " Then the facade must include it too
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = missing_enhancement ).
  ENDMETHOD.


  METHOD y_facade_requires_inclusion.
    " Given a facade whose name starts with Y
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `YCL_FACADE`
                                            package     = `YMAIN` ).

    " When the facade has not included the enhancement behind DELIVER
    DATA(problem) = guard->get_problem( get_order_action( ) ).

    " Then the facade must include it too
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = missing_enhancement ).
  ENDMETHOD.


  METHOD inclusion_allows_y_and_z.
    " Given a facade in a namespace that includes ZENH_ORDER
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).

    " When the enhancement added an action with a customer name, class and type
    DATA(problem) = guard->get_problem( get_copy_action( ) ).

    " Then the facade may use all three
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD enhancement_precedes_names.
    " Given a facade in a namespace without ZENH_ORDER
    DATA(guard) = get_namespaced_guard( ).

    " When the action, class and type are also customer objects
    DATA(problem) = guard->get_problem( get_copy_action( ) ).

    " Then the missing enhancement takes precedence over all three names
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = missing_enhancement ).
  ENDMETHOD.


  METHOD one_inclusion_is_not_enough.
    " Given two enhancements behind an action and only the first included
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).

    " When checking the shared action
    DATA(problem) = guard->get_problem( get_shared_action( ) ).

    " Then the problem identifies the missing enhancement
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `added by the customer enhancement ZENH_SHIPPING, which is not included` ).
  ENDMETHOD.


  METHOD both_enhancements_are_allowed.
    " Given a facade that includes both enhancements in one call
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ( `ZENH_SHIPPING` ) ) ).

    " When checking the shared action
    DATA(problem) = guard->get_problem( get_shared_action( ) ).

    " Then the facade may use it
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD inclusions_accumulate.
    " Given a facade that includes the enhancements in separate calls
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).
    guard->include_enhancements( VALUE #( ( `ZENH_SHIPPING` ) ) ).

    " When checking the shared action
    DATA(problem) = guard->get_problem( get_shared_action( ) ).

    " Then the second call has kept the first inclusion
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD sap_enhancement_is_allowed.
    " Given a facade in a namespace without inclusions
    DATA(guard) = get_namespaced_guard( ).

    " When an SAP enhancement added the action
    DATA(problem) = guard->get_problem( get_standard_action( `OINSC_ORDER_ENH` ) ).

    " Then the facade may use it
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD partner_enhancement_is_allowed.
    " Given a facade in a namespace without inclusions
    DATA(guard) = get_namespaced_guard( ).

    " When a partner enhancement added the action
    DATA(problem) = guard->get_problem( get_standard_action( `/PART/ENH_ORDER` ) ).

    " Then the facade may use it
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD sap_enhancement_checks_class.
    " Given an SAP enhancement with a customer action class
    DATA(guard) = get_namespaced_guard( ).
    DATA(action) = get_standard_action( `OINSC_ORDER_ENH` ).
    action-class_name = `ZCL_A_COPY`.

    " When a facade in a namespace checks the action
    DATA(problem) = guard->get_problem( action ).

    " Then the class still counts as a customer object
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZCL_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD partner_checks_action_name.
    " Given a partner enhancement with a customer action name
    DATA(guard) = get_namespaced_guard( ).
    DATA(action) = get_standard_action( `/PART/ENH_ORDER` ).
    action-name = `ROOT.YTM_A_COPY`.

    " When a facade in a namespace checks the action
    DATA(problem) = guard->get_problem( action ).

    " Then the action name still counts as a customer object
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `YTM_A_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD partner_checks_customer_type.
    " Given a partner enhancement that uses a customer type
    DATA(guard) = get_namespaced_guard( ).
    DATA(action) = get_standard_action( `/PART/ENH_ORDER` ).
    action-type_names = VALUE #( ( `ZT_COPY` ) ).

    " When a facade in a namespace checks the action
    DATA(problem) = guard->get_problem( action ).

    " Then the type still counts as a customer object
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZT_COPY is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD local_enhancement_is_rejected.
    " Given a transportable facade that includes ZENH_ORDER
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).

    " When the enhancement belongs to $TMP
    DATA(problem) = guard->get_problem( get_order_action( `$TMP` ) ).

    " Then the inclusion cannot make the enhancement transportable
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZENH_ORDER is in the local package $TMP and would not be transported with /ABCD/CL_FACADE` ).
  ENDMETHOD.


  METHOD local_inclusion_is_allowed.
    " Given a local facade that includes ZENH_ORDER
    DATA(guard) = get_namespaced_guard( `$TMP` ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).

    " When the enhancement also belongs to $TMP
    DATA(problem) = guard->get_problem( get_order_action( `$TMP` ) ).

    " Then the facade may use the local enhancement
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD local_facade_needs_inclusion.
    " Given a local facade without inclusions
    DATA(guard) = get_namespaced_guard( `$TMP` ).

    " When the enhancement also belongs to $TMP
    DATA(problem) = guard->get_problem( get_order_action( `$TMP` ) ).

    " Then the facade must still include the enhancement
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = missing_enhancement ).
  ENDMETHOD.


  METHOD local_sap_enhancement_fails.
    " Given a transportable facade
    DATA(guard) = get_namespaced_guard( ).

    " When an SAP enhancement belongs to $TMP
    DATA(problem) = guard->get_problem( get_standard_action( enhancement = `OINSC_ORDER_ENH`
                                                             package     = `$TMP` ) ).

    " Then the problem names the local SAP enhancement
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `OINSC_ORDER_ENH is in the local package $TMP and would not be transported with /ABCD/CL_FACADE` ).
  ENDMETHOD.


  METHOD local_partner_enh_is_rejected.
    " Given a transportable facade
    DATA(guard) = get_namespaced_guard( ).

    " When a partner enhancement belongs to a local package
    DATA(problem) = guard->get_problem( get_standard_action( enhancement = `/PART/ENH_ORDER`
                                                             package     = `$LOCAL` ) ).

    " Then the problem names the local partner enhancement and its package
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `/PART/ENH_ORDER is in the local package $LOCAL and would not be transported with /ABCD/CL_FACADE` ).
  ENDMETHOD.


  METHOD inclusion_checks_local_class.
    " Given a transportable enhancement whose action class is local
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'CLAS' obj_name = 'YCL_A_COPY' devclass = '$TMP' ) ) ).
    DATA(guard) = get_namespaced_guard( ).
    guard->include_enhancements( VALUE #( ( `ZENH_ORDER` ) ) ).

    " When the facade checks the included action
    DATA(problem) = guard->get_problem( get_copy_action( ) ).

    " Then the local package of the class prevents transport
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `YCL_A_COPY is in the local package $TMP and would not be transported with /ABCD/CL_FACADE` ).
  ENDMETHOD.


  METHOD customer_text_bo_is_rejected.
    " Given a facade in a namespace
    DATA(guard) = get_namespaced_guard( ).

    " When a customer business object defines a neutrally named dependent object
    DATA(problem) = guard->get_problem( VALUE #( name            = `TEXT.CONTENT`
                                                 business_object = `ZBO_TEXT` ) ).

    " Then the problem names the business object behind the text
    cl_abap_unit_assert=>assert_equals(
        act = problem
        exp = `ZBO_TEXT is a customer object (Y or Z), which /ABCD/CL_FACADE must not use` ).
  ENDMETHOD.


  METHOD z_facade_allows_customer_bo.
    " Given a customer facade
    DATA(guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                            package     = `ZMAIN` ).

    " When a customer business object defines the dependent object
    DATA(problem) = guard->get_problem( VALUE #( name            = `TEXT.CONTENT`
                                                 business_object = `ZBO_TEXT` ) ).

    " Then the facade may use it
    cl_abap_unit_assert=>assert_initial( problem ).
  ENDMETHOD.


  METHOD sap_text_bo_is_allowed.
    " Given a dependent object defined by SAP
    DATA(entry) = VALUE zcl_bfw_facade_guard=>entry( name            = `TEXT.CONTENT`
                                                     business_object = `/BOBF/TEXT_COLLECTION` ).
    DATA(namespace_guard) = get_namespaced_guard( ).
    DATA(customer_guard) = NEW zcl_bfw_facade_guard( facade_name = `ZCL_FACADE`
                                                     package     = `ZMAIN` ).

    " When checking it for both kinds of facade
    DATA(namespace_problem) = namespace_guard->get_problem( entry ).
    DATA(customer_problem) = customer_guard->get_problem( entry ).

    " Then both facades may use it
    cl_abap_unit_assert=>assert_initial( namespace_problem ).
    cl_abap_unit_assert=>assert_initial( customer_problem ).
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
