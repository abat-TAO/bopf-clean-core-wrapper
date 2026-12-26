CLASS ltcl_facade_naming DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA naming TYPE REF TO zcl_bfw_facade_naming.

    METHODS setup.
    METHODS get_node
      IMPORTING
        path          TYPE string
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entry.

    METHODS get_writable_node
      IMPORTING
        path          TYPE string
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entry.

    METHODS get_association
      IMPORTING
        node          TYPE string
        member        TYPE string
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entry.

    METHODS get_alternative_key
      IMPORTING
        node          TYPE string
        member        TYPE string
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entry.

    METHODS get_action
      IMPORTING
        node          TYPE string
        member        TYPE string
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entry.

    METHODS get_mixed_entries
      RETURNING
        VALUE(result) TYPE zcl_bfw_facade_naming=>entries.

    METHODS assert_subject
      IMPORTING
        entry            TYPE zcl_bfw_facade_naming=>entry
        expected_subject TYPE string
        expected_naming  TYPE string.

    METHODS node_keeps_plain_subject FOR TESTING.
    METHODS node_precedes_association FOR TESTING.
    METHODS association_precedes_node FOR TESTING.
    METHODS lone_association_keeps_path FOR TESTING.
    METHODS equal_actions_use_node_names FOR TESTING.
    METHODS lone_action_keeps_member FOR TESTING.
    METHODS fixed_action_keeps_subject FOR TESTING.
    METHODS fixed_association_wins FOR TESTING.
    METHODS long_association_keeps_member FOR TESTING.
    METHODS association_drops_outer_node FOR TESTING.
    METHODS association_outweighs_node FOR TESTING.
    METHODS node_prefix_needs_three_chars FOR TESTING.
    METHODS outer_node_keeps_last_word FOR TESTING.
    METHODS long_action_keeps_beginning FOR TESTING.
    METHODS similar_actions_keep_endings FOR TESTING.
    METHODS writable_node_fits_all_verbs FOR TESTING.
    METHODS ambiguous_paths_get_a_number FOR TESTING.
    METHODS different_verbs_share_subject FOR TESTING.
    METHODS mixed_names_are_unique_and_fit FOR TESTING.
    METHODS fixed_subjects_stay_unchanged FOR TESTING.
    METHODS plain_key_includes_path FOR TESTING.
    METHODS plain_query_omits_path FOR TESTING.
    METHODS each_verb_uses_given_subject FOR TESTING.
ENDCLASS.



CLASS ltcl_facade_naming IMPLEMENTATION.

  METHOD setup.
    naming = NEW #( ).
  ENDMETHOD.


  METHOD get_node.
    result = VALUE #( verbs            = VALUE #( ( `read` ) )
                      has_path_subject = abap_true ).
    SPLIT path AT `.` INTO TABLE result-node_path.
  ENDMETHOD.


  METHOD get_writable_node.
    result = get_node( path ).
    result-verbs = VALUE #( ( `create` ) ( `update` ) ( `delete` ) ).
  ENDMETHOD.


  METHOD get_association.
    result = get_node( node ).
    result-member = member.
    result-is_association = abap_true.
  ENDMETHOD.


  METHOD get_alternative_key.
    result = get_node( node ).
    result-member = |by_{ member }|.
  ENDMETHOD.


  METHOD get_action.
    result = VALUE #( verbs     = VALUE #( ( `execute` ) )
                      node_path = VALUE #( ( node ) )
                      member    = member ).
  ENDMETHOD.


  METHOD get_mixed_entries.
    result = VALUE #(
        ( get_node( `executionnotes.text` ) )
        ( get_association( node   = `executionnotes`
                           member = `text` ) )
        ( get_node( `root.item_text` ) )
        ( get_node( `root_item.text` ) )
        ( get_node( `transportcharges_internal.chargeitem` ) )
        ( get_writable_node( `textcollection.text_content` ) )
        ( get_alternative_key( node   = `root`
                               member = `order_id` ) )
        ( get_action( node   = `root`
                      member = `copy` ) )
        ( get_action( node   = `item`
                      member = `copy` ) )
        ( get_action( node   = `root`
                      member = `calc_transportation_charges` ) )
        ( get_action( node   = `root`
                      member = `calc_transportation_charges_in` ) ) ).
  ENDMETHOD.


  METHOD assert_subject.
    cl_abap_unit_assert=>assert_equals(
        act = entry-subject
        exp = expected_subject ).
    cl_abap_unit_assert=>assert_equals(
        act = entry-naming
        exp = expected_naming
        msg = |Unexpected naming for { expected_subject }| ).
  ENDMETHOD.


  METHOD node_keeps_plain_subject.
    " Given a node with a short name
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries( ( get_node( `item` ) ) ).

    " When assigning its subject
    naming->assign( CHANGING entries = entries ).

    " Then the node name alone is the plain subject
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `item`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
  ENDMETHOD.


  METHOD node_precedes_association.
    " Given a node followed by an association with the same path
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_node( `executionnotes.text` ) )
        ( get_association( node   = `executionnotes`
                           member = `text` ) ) ).

    " When assigning both subjects
    naming->assign( CHANGING entries = entries ).

    " Then the node keeps its path and the association adds to_ before the member
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `executionnotes_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `executionnotes_to_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD association_precedes_node.
    " Given the association first and the matching node second
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `executionnotes`
                           member = `text` ) )
        ( get_node( `executionnotes.text` ) ) ).

    " When assigning both subjects
    naming->assign( CHANGING entries = entries ).

    " Then the association still yields the plain subject to the node
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `executionnotes_to_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `executionnotes_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
  ENDMETHOD.


  METHOD lone_association_keeps_path.
    " Given the association without a matching node
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `executionnotes`
                           member = `text` ) ) ).

    " When assigning its subject
    naming->assign( CHANGING entries = entries ).

    " Then the node and member already identify the association
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `executionnotes_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
  ENDMETHOD.


  METHOD equal_actions_use_node_names.
    " Given the same action on two nodes
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_action( node   = `root`
                      member = `copy` ) )
        ( get_action( node   = `item`
                      member = `copy` ) ) ).

    " When assigning their subjects
    naming->assign( CHANGING entries = entries ).

    " Then each action gets its own node name
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `root_copy`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `item_copy`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD lone_action_keeps_member.
    " Given a single copy action
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_action( node   = `root`
                      member = `copy` ) ) ).

    " When assigning its subject
    naming->assign( CHANGING entries = entries ).

    " Then the member alone identifies the action
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `copy`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
  ENDMETHOD.


  METHOD fixed_action_keeps_subject.
    " Given an existing copy action and a new one on the item
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_action( node   = `root`
                      member = `copy` ) )
        ( get_action( node   = `item`
                      member = `copy` ) ) ).
    entries[ 1 ]-fixed_subject = `copy`.

    " When adding the item action to the facade
    naming->assign( CHANGING entries = entries ).

    " Then only the new action needs its node name
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `copy`
                    expected_naming  = zcl_bfw_facade_naming=>namings-fixed ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `item_copy`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD fixed_association_wins.
    " Given a new node whose plain subject is reserved by an existing association
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_node( `executionnotes.text` ) )
        ( get_association( node   = `executionnotes`
                           member = `text` ) ) ).
    entries[ 2 ]-fixed_subject = `executionnotes_text`.

    " When assigning both subjects with the node listed first
    naming->assign( CHANGING entries = entries ).

    " Then the node receives the first available number
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `executionnotes_text_2`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `executionnotes_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-fixed ).
  ENDMETHOD.


  METHOD long_association_keeps_member.
    " Given an association whose plain read method exceeds thirty characters
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `activity_control`
                           member = `to_parent` ) ) ).

    " When shortening its subject
    naming->assign( CHANGING entries = entries ).

    " Then the node gives up one character to keep the member whole
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `activity_contro_to_parent`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD association_drops_outer_node.
    " Given an association on a document below an outer node
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `executionatf.document`
                           member = `linked_document` ) ) ).

    " When shortening the association path
    naming->assign( CHANGING entries = entries ).

    " Then the outer node disappears so the document and its association stay whole
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `document_linked_document`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD association_outweighs_node.
    " Given a root association whose subject is one character too long
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `root`
                           member = `stop_succ_utilization` ) ) ).

    " When sharing the available space between the node and the association
    naming->assign( CHANGING entries = entries ).

    " Then the association carries more weight and the node loses one character
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `roo_stop_succ_utilization`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD node_prefix_needs_three_chars.
    " Given an association that would leave only two characters before the node suffix
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_association( node   = `item_tr`
                           member = `itempositiondetails` ) ) ).

    " When shortening the subject
    naming->assign( CHANGING entries = entries ).

    " Then the node stays whole because a shortened prefix needs at least three characters
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `item_tr_itempositiondetai`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD outer_node_keeps_last_word.
    " Given a long outer node with a distinctive last word
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_node( `transportcharges_internal.chargeitem` ) ) ).

    " When shortening the node path
    naming->assign( CHANGING entries = entries ).

    " Then the last word qualifies the full inner node
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `internal_chargeitem`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD long_action_keeps_beginning.
    " Given a single long action
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_action( node   = `root`
                      member = `calc_transportation_charges` ) ) ).

    " When reserving room for the execute verb
    naming->assign( CHANGING entries = entries ).

    " Then the first twenty-two characters identify the action
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `calc_transportation_ch`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD similar_actions_keep_endings.
    " Given two long actions with the same beginning
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_action( node   = `root`
                      member = `calc_transportation_charges` ) )
        ( get_action( node   = `root`
                      member = `calc_transportation_charges_in` ) ) ).

    " When shortening them together
    naming->assign( CHANGING entries = entries ).

    " Then their last words distinguish the two subjects
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `calc_transport_charges`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `calc_transportation_in`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD writable_node_fits_all_verbs.
    " Given a long path shared by three write methods
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_writable_node( `textcollection.text_content` ) ) ).

    " When deriving all three names from the assigned subject
    naming->assign( CHANGING entries = entries ).
    DATA(names) = naming->get_method_names( entry   = entries[ 1 ]
                                            subject = entries[ 1 ]-subject ).

    " Then the common subject leaves room for every verb within thirty characters
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `textcollec_text_content`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
    cl_abap_unit_assert=>assert_equals(
        act = names
        exp = VALUE string_table( ( `create_textcollec_text_content` )
                                  ( `update_textcollec_text_content` )
                                  ( `delete_textcollec_text_content` ) ) ).
  ENDMETHOD.


  METHOD ambiguous_paths_get_a_number.
    " Given two different paths that produce the same subject when joined
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_node( `root.item_text` ) )
        ( get_node( `root_item.text` ) ) ).

    " When assigning both readers
    naming->assign( CHANGING entries = entries ).

    " Then the first keeps the plain subject and the second gets a number
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `root_item_text`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `root_item_text_2`
                    expected_naming  = zcl_bfw_facade_naming=>namings-automatic ).
  ENDMETHOD.


  METHOD different_verbs_share_subject.
    " Given a reader and three writers for the same node
    DATA(entries) = VALUE zcl_bfw_facade_naming=>entries(
        ( get_node( `item` ) )
        ( get_writable_node( `item` ) ) ).

    " When assigning both entries
    naming->assign( CHANGING entries = entries ).

    " Then the verbs distinguish the methods and both subjects stay plain
    assert_subject( entry            = entries[ 1 ]
                    expected_subject = `item`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
    assert_subject( entry            = entries[ 2 ]
                    expected_subject = `item`
                    expected_naming  = zcl_bfw_facade_naming=>namings-plain ).
  ENDMETHOD.


  METHOD mixed_names_are_unique_and_fit.
    DATA names TYPE string_table.

    " Given long paths, shared subjects and actions with the same beginning
    DATA(entries) = get_mixed_entries( ).

    " When naming all entries together
    naming->assign( CHANGING entries = entries ).

    " Then every verb produces a distinct method name of at most thirty characters
    DATA(seen_names) = VALUE string_table( ).
    LOOP AT entries ASSIGNING FIELD-SYMBOL(<entry>).
      names = naming->get_method_names( entry   = <entry>
                                        subject = <entry>-subject ).
      cl_abap_unit_assert=>assert_equals(
          act = lines( names )
          exp = lines( <entry>-verbs ) ).
      LOOP AT names ASSIGNING FIELD-SYMBOL(<name>).
        cl_abap_unit_assert=>assert_true(
            act = xsdbool( strlen( <name> ) <= 30 )
            msg = |Method name { <name> } is too long| ).
        cl_abap_unit_assert=>assert_false(
            act = xsdbool( line_exists( seen_names[ table_line = <name> ] ) )
            msg = |Duplicate method name { <name> }| ).
        INSERT <name> INTO TABLE seen_names.
      ENDLOOP.
    ENDLOOP.
    cl_abap_unit_assert=>assert_not_initial( seen_names ).
  ENDMETHOD.


  METHOD fixed_subjects_stay_unchanged.
    " Given the subjects from a first generation as fixed inputs for the next one
    DATA(entries) = get_mixed_entries( ).
    naming->assign( CHANGING entries = entries ).
    DATA(fixed_entries) = entries.
    LOOP AT fixed_entries ASSIGNING FIELD-SYMBOL(<entry>).
      <entry>-fixed_subject = <entry>-subject.
      CLEAR: <entry>-subject, <entry>-naming.
    ENDLOOP.

    " When assigning the same entries again
    naming->assign( CHANGING entries = fixed_entries ).

    " Then all subjects and verbs stay in place and every assignment is fixed
    cl_abap_unit_assert=>assert_equals(
        act = fixed_entries
        exp = VALUE zcl_bfw_facade_naming=>entries(
            FOR original IN entries
            ( VALUE #( BASE original
                       fixed_subject = original-subject
                       naming        = zcl_bfw_facade_naming=>namings-fixed ) ) ) ).
  ENDMETHOD.


  METHOD plain_key_includes_path.
    " Given an alternative key on a nested node with a long path
    DATA(entry) = get_alternative_key( node   = `transportcharges_internal.chargeitem`
                                       member = `order_id` ).

    " When asking for the plain subject
    DATA(subject) = naming->get_plain_subject( entry ).

    " Then it contains the full node path and key before any shortening
    cl_abap_unit_assert=>assert_equals(
        act = subject
        exp = `transportcharges_internal_chargeitem_by_order_id` ).
  ENDMETHOD.


  METHOD plain_query_omits_path.
    " Given a query on the root node
    DATA(entry) = VALUE zcl_bfw_facade_naming=>entry(
        verbs     = VALUE #( ( `query` ) )
        node_path = VALUE #( ( `root` ) )
        member    = `select_all` ).

    " When asking for the plain subject
    DATA(subject) = naming->get_plain_subject( entry ).

    " Then the query contributes only its member
    cl_abap_unit_assert=>assert_equals(
        act = subject
        exp = `select_all` ).
  ENDMETHOD.


  METHOD each_verb_uses_given_subject.
    " Given a writable node and a subject different from its path
    DATA(entry) = get_writable_node( `item` ).

    " When requesting the method names for that subject
    DATA(names) = naming->get_method_names( entry   = entry
                                            subject = `rows` ).

    " Then each verb precedes the supplied subject in lower case
    cl_abap_unit_assert=>assert_equals(
        act = names
        exp = VALUE string_table( ( `create_rows` )
                                  ( `update_rows` )
                                  ( `delete_rows` ) ) ).
  ENDMETHOD.
ENDCLASS.
