CLASS ltcl_enhancements DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES directory_entries TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    TYPES business_objects TYPE STANDARD TABLE OF /bobf/obm_bo WITH EMPTY KEY.
    TYPES nodes TYPE STANDARD TABLE OF /bobf/obm_node WITH EMPTY KEY.
    TYPES associations TYPE STANDARD TABLE OF /bobf/obm_assoc WITH EMPTY KEY.
    TYPES alternative_keys TYPE STANDARD TABLE OF /bobf/obm_altkey WITH EMPTY KEY.
    TYPES actions TYPE STANDARD TABLE OF /bobf/act_list WITH EMPTY KEY.
    TYPES queries TYPE STANDARD TABLE OF /bobf/obm_query WITH EMPTY KEY.

    CONSTANTS node_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000001'.
    CONSTANTS association_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000002'.
    CONSTANTS alternative_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000003'.
    CONSTANTS action_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000004'.
    CONSTANTS query_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000005'.
    CONSTANTS sap_action_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000006'.
    CONSTANTS unknown_key TYPE /bobf/conf_key VALUE '00000000000000000000000000000007'.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS insert_enhancement
      IMPORTING
        name            TYPE /bobf/obm_bo-bo_name
        enhanced_object TYPE /bobf/obm_bo-super_bo_name DEFAULT '/ABCD/ORDER'.
    METHODS get_order_enhancements
      RETURNING
        VALUE(result) TYPE REF TO zcl_bfw_enhancements.
    METHODS get_order_with_entries
      RETURNING
        VALUE(result) TYPE REF TO zcl_bfw_enhancements.
    METHODS assert_order_enhancement
      IMPORTING
        enhancements TYPE zcl_bfw_enhancements=>enhancements.

    METHODS bobx_supplies_the_package FOR TESTING.
    METHODS y_name_is_customer_enhancement FOR TESTING.
    METHODS standard_enhancements_stay_out FOR TESTING.
    METHODS other_object_stays_out FOR TESTING.
    METHODS order_has_no_enhancements FOR TESTING.
    METHODS missing_directory_keeps_entry FOR TESTING.
    METHODS other_object_type_is_ignored FOR TESTING.
    METHODS nested_enhancement_has_parent FOR TESTING.
    METHODS dependent_object_is_included FOR TESTING.
    METHODS node_key_finds_origin FOR TESTING.
    METHODS association_key_finds_origin FOR TESTING.
    METHODS alternative_key_finds_origin FOR TESTING.
    METHODS action_key_finds_origin FOR TESTING.
    METHODS query_key_finds_origin FOR TESTING.
    METHODS sap_origin_is_returned FOR TESTING.
    METHODS several_keys_return_one_origin FOR TESTING.
    METHODS all_positions_contribute FOR TESTING.
    METHODS unknown_key_has_no_origin FOR TESTING.
    METHODS empty_keys_have_no_origin FOR TESTING.
    METHODS own_entry_has_no_origin FOR TESTING.
    METHODS other_object_has_no_origin FOR TESTING.
ENDCLASS.



CLASS ltcl_enhancements IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create(
        i_dependency_list = VALUE #( ( 'TADIR' )
                                     ( '/BOBF/OBM_BO' )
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
    environment->insert_test_data( i_data = VALUE business_objects( ( bo_name = '/ABCD/ORDER' )
                                                                    ( bo_name = '/ABCD/TEXTS' ) ) ).
  ENDMETHOD.


  METHOD insert_enhancement.
    environment->insert_test_data( i_data = VALUE business_objects(
        ( bo_name = name extension = abap_true super_bo_name = enhanced_object ) ) ).
  ENDMETHOD.


  METHOD get_order_enhancements.
    result = NEW #( VALUE #( ( `/ABCD/ORDER` ) ) ).
  ENDMETHOD.


  METHOD get_order_with_entries.
    insert_enhancement( 'ZENH_ORDER' ).
    insert_enhancement( 'OINSC_ORDER_ENH' ).
    environment->insert_test_data( i_data = VALUE nodes(
        ( name = 'ZENH_ORDER' extension = abap_true node_key = node_key node_name = 'STATUS' ) ) ).
    environment->insert_test_data( i_data = VALUE associations(
        ( name = 'ZENH_ORDER' extension = abap_true assoc_key = association_key assoc_name = 'TO_ROOT' ) ) ).
    environment->insert_test_data( i_data = VALUE alternative_keys(
        ( name = 'ZENH_ORDER' extension = abap_true altkey_key = alternative_key altkey_name = 'ORDER_NUMBER' ) ) ).
    environment->insert_test_data( i_data = VALUE actions(
        ( name = 'ZENH_ORDER'      extension = abap_true act_key = action_key     act_name = 'DELIVER' )
        ( name = 'OINSC_ORDER_ENH' extension = abap_true act_key = sap_action_key act_name = 'RELEASE' ) ) ).
    environment->insert_test_data( i_data = VALUE queries(
        ( name = 'ZENH_ORDER' extension = abap_true query_key = query_key query_name = 'OPEN_ORDERS' ) ) ).
    result = get_order_enhancements( ).
  ENDMETHOD.


  METHOD assert_order_enhancement.
    cl_abap_unit_assert=>assert_equals(
        act = enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `ZENH_ORDER` enhanced_object = `/ABCD/ORDER` is_customer = abap_true ) ) ).
  ENDMETHOD.


  METHOD bobx_supplies_the_package.
    " Given an enhancement registered as a BOPF object in ZORDER_ENH
    insert_enhancement( 'ZENH_ORDER' ).
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'BOBX' obj_name = 'ZENH_ORDER' devclass = 'ZORDER_ENH' ) ) ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the complete line identifies the order, package and customer origin
    cl_abap_unit_assert=>assert_equals(
        act = customer_enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `ZENH_ORDER` enhanced_object = `/ABCD/ORDER` package = `ZORDER_ENH` is_customer = abap_true ) ) ).
  ENDMETHOD.


  METHOD y_name_is_customer_enhancement.
    " Given an enhancement whose name starts with Y
    insert_enhancement( 'YENH_ORDER' ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then it counts as a customer enhancement
    cl_abap_unit_assert=>assert_equals(
        act = customer_enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `YENH_ORDER` enhanced_object = `/ABCD/ORDER` is_customer = abap_true ) ) ).
  ENDMETHOD.


  METHOD standard_enhancements_stay_out.
    " Given an SAP enhancement, a partner enhancement and a customer enhancement
    insert_enhancement( 'OINSC_ORDER_ENH' ).
    insert_enhancement( '/PART/ENH_ORDER' ).
    insert_enhancement( 'ZENH_ORDER' ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then only the customer enhancement remains
    assert_order_enhancement( customer_enhancements ).
  ENDMETHOD.


  METHOD other_object_stays_out.
    " Given an enhancement of a different business object
    insert_enhancement( name            = 'ZENH_TEXTS'
                        enhanced_object = '/ABCD/TEXTS' ).

    " When listing the customer enhancements of the order alone
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the enhancement of the texts is absent
    cl_abap_unit_assert=>assert_initial( customer_enhancements ).
  ENDMETHOD.


  METHOD order_has_no_enhancements.
    " Given only the business objects themselves
    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the list is empty
    cl_abap_unit_assert=>assert_initial( customer_enhancements ).
  ENDMETHOD.


  METHOD missing_directory_keeps_entry.
    " Given an enhancement without a directory entry
    insert_enhancement( 'ZENH_ORDER' ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the enhancement remains with an empty package
    assert_order_enhancement( customer_enhancements ).
  ENDMETHOD.


  METHOD other_object_type_is_ignored.
    " Given a class with the same name as the enhancement
    insert_enhancement( 'ZENH_ORDER' ).
    environment->insert_test_data( i_data = VALUE directory_entries(
        ( pgmid = 'R3TR' object = 'CLAS' obj_name = 'ZENH_ORDER' devclass = 'ZCLASSES' ) ) ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the enhancement does not inherit the class package
    assert_order_enhancement( customer_enhancements ).
  ENDMETHOD.


  METHOD nested_enhancement_has_parent.
    " Given a customer enhancement of an SAP enhancement of the order
    insert_enhancement( 'OINSC_ORDER_ENH' ).
    insert_enhancement( name            = 'ZENH_ORDER_PLUS'
                        enhanced_object = 'OINSC_ORDER_ENH' ).

    " When listing the customer enhancements of the order
    DATA(customer_enhancements) = get_order_enhancements( )->get_customer_enhancements( ).

    " Then the customer enhancement names its direct parent
    cl_abap_unit_assert=>assert_equals(
        act = customer_enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `ZENH_ORDER_PLUS` enhanced_object = `OINSC_ORDER_ENH` is_customer = abap_true ) ) ).
  ENDMETHOD.


  METHOD dependent_object_is_included.
    " Given enhancements of the order and its dependent texts
    insert_enhancement( 'ZENH_ORDER' ).
    insert_enhancement( name            = 'ZENH_TEXTS'
                        enhanced_object = '/ABCD/TEXTS' ).

    " When requesting enhancements for both business objects
    DATA(enhancements) = NEW zcl_bfw_enhancements( VALUE #( ( `/ABCD/ORDER` ) ( `/ABCD/TEXTS` ) ) ).
    DATA(customer_enhancements) = enhancements->get_customer_enhancements( ).

    " Then each enhancement names its own business object
    cl_abap_unit_assert=>assert_equals(
        act = customer_enhancements
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `ZENH_ORDER` enhanced_object = `/ABCD/ORDER` is_customer = abap_true )
            ( name = `ZENH_TEXTS` enhanced_object = `/ABCD/TEXTS` is_customer = abap_true ) ) ).
  ENDMETHOD.


  METHOD node_key_finds_origin.
    " Given the node STATUS added by ZENH_ORDER
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving its own key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = node_key ) ) ).

    " Then the origin is the customer enhancement
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD association_key_finds_origin.
    " Given the association TO_ROOT added by ZENH_ORDER
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving its own key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = association_key ) ) ).

    " Then the origin is the customer enhancement
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD alternative_key_finds_origin.
    " Given the alternative key ORDER_NUMBER added by ZENH_ORDER
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving its own key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = alternative_key ) ) ).

    " Then the origin is the customer enhancement
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD action_key_finds_origin.
    " Given the action DELIVER added by ZENH_ORDER
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving its own key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = action_key ) ) ).

    " Then the origin is the customer enhancement
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD query_key_finds_origin.
    " Given the query OPEN_ORDERS added by ZENH_ORDER
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving its own key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = query_key ) ) ).

    " Then the origin is the customer enhancement
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD sap_origin_is_returned.
    " Given an action added by an SAP enhancement
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving the action key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = sap_action_key ) ) ).

    " Then the origin is present with the customer flag cleared
    cl_abap_unit_assert=>assert_equals(
        act = origins
        exp = VALUE zcl_bfw_enhancements=>enhancements(
            ( name = `OINSC_ORDER_ENH` enhanced_object = `/ABCD/ORDER` is_customer = abap_false ) ) ).
  ENDMETHOD.


  METHOD several_keys_return_one_origin.
    " Given a node and an association added by the same enhancement
    DATA(enhancements) = get_order_with_entries( ).

    " When resolving both keys together
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = node_key ) ( key = association_key ) ) ).

    " Then the enhancement occurs only once
    assert_order_enhancement( origins ).
  ENDMETHOD.


  METHOD all_positions_contribute.
    " Given entries from a customer enhancement and an SAP enhancement
    DATA(enhancements) = get_order_with_entries( ).

    " When the first or the middle key is unknown and the known keys change positions
    DATA(origins_after_gap) = enhancements->get_origins( VALUE #( ( key = unknown_key )
                                                                  ( key = node_key )
                                                                  ( key = sap_action_key ) ) ).
    DATA(origins_with_gap) = enhancements->get_origins( VALUE #( ( key = sap_action_key )
                                                                 ( key = unknown_key )
                                                                 ( key = node_key ) ) ).

    " Then both origins are returned in either case
    DATA(expected_origins) = VALUE zcl_bfw_enhancements=>enhancements(
        ( name = `OINSC_ORDER_ENH` enhanced_object = `/ABCD/ORDER` )
        ( name = `ZENH_ORDER`      enhanced_object = `/ABCD/ORDER` is_customer = abap_true ) ).
    cl_abap_unit_assert=>assert_equals(
        act = origins_after_gap
        exp = expected_origins ).
    cl_abap_unit_assert=>assert_equals(
        act = origins_with_gap
        exp = expected_origins ).
  ENDMETHOD.


  METHOD unknown_key_has_no_origin.
    " Given an order with enhanced entries
    DATA(enhancements) = get_order_with_entries( ).

    " When no entry has the supplied key
    DATA(origins) = enhancements->get_origins( VALUE #( ( key = unknown_key ) ) ).

    " Then no enhancement is returned
    cl_abap_unit_assert=>assert_initial( origins ).
  ENDMETHOD.


  METHOD empty_keys_have_no_origin.
    " Given an order with enhanced entries
    DATA(enhancements) = get_order_with_entries( ).

    " When no keys are supplied
    DATA(origins) = enhancements->get_origins( VALUE #( ) ).

    " Then no enhancement is returned
    cl_abap_unit_assert=>assert_initial( origins ).
  ENDMETHOD.


  METHOD own_entry_has_no_origin.
    " Given an enhanced order that defines DELIVER itself
    insert_enhancement( 'ZENH_ORDER' ).
    environment->insert_test_data( i_data = VALUE actions(
        ( name = '/ABCD/ORDER' act_key = action_key act_name = 'DELIVER' ) ) ).

    " When resolving the action key
    DATA(origins) = get_order_enhancements( )->get_origins( VALUE #( ( key = action_key ) ) ).

    " Then the order's own action has no enhancement
    cl_abap_unit_assert=>assert_initial( origins ).
  ENDMETHOD.


  METHOD other_object_has_no_origin.
    " Given an enhanced order and an action added to a different business object
    insert_enhancement( 'ZENH_ORDER' ).
    insert_enhancement( name            = 'ZENH_TEXTS'
                        enhanced_object = '/ABCD/TEXTS' ).
    environment->insert_test_data( i_data = VALUE actions(
        ( name = 'ZENH_TEXTS' extension = abap_true act_key = action_key act_name = 'COPY' ) ) ).

    " When resolving the action key for the order alone
    DATA(origins) = get_order_enhancements( )->get_origins( VALUE #( ( key = action_key ) ) ).

    " Then the enhancement of the texts is outside the search
    cl_abap_unit_assert=>assert_initial( origins ).
  ENDMETHOD.
ENDCLASS.
