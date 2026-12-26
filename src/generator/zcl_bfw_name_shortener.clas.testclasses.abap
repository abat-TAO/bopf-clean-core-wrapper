CLASS ltcl_name_shortener DEFINITION FINAL FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    DATA shortener TYPE REF TO zcl_bfw_name_shortener.

    METHODS setup.
    METHODS join_skips_empty_parts FOR TESTING.
    METHODS cut_keeps_short_text FOR TESTING.
    METHODS cut_removes_final_underscore FOR TESTING.
    METHODS cut_with_nonpositive_limit FOR TESTING.
    METHODS all_forms_fit_length_limit FOR TESTING.
    METHODS words_have_three_chars_or_more FOR TESTING.
    METHODS whole_subject_fits_exactly FOR TESTING.
    METHODS forms_keep_outer_last_word FOR TESTING.
    METHODS beginning_has_higher_quality FOR TESTING.
ENDCLASS.



CLASS ltcl_name_shortener IMPLEMENTATION.

  METHOD setup.
    shortener = NEW #( ).
  ENDMETHOD.


  METHOD join_skips_empty_parts.
    " Given a subject with two nodes and an ending
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts(
        outer_nodes = `root`
        own_node    = `item`
        ending      = `text` ).

    " When omitting each part in turn and then all three
    DATA(without_outer) = shortener->join( VALUE #( BASE parts outer_nodes = `` ) ).
    DATA(without_own) = shortener->join( VALUE #( BASE parts own_node = `` ) ).
    DATA(without_ending) = shortener->join( VALUE #( BASE parts ending = `` ) ).
    DATA(empty_subject) = shortener->join( VALUE #( ) ).

    " Then underscores separate only the remaining parts
    cl_abap_unit_assert=>assert_equals(
        act = without_outer
        exp = `item_text` ).
    cl_abap_unit_assert=>assert_equals(
        act = without_own
        exp = `root_text` ).
    cl_abap_unit_assert=>assert_equals(
        act = without_ending
        exp = `root_item` ).
    cl_abap_unit_assert=>assert_initial( empty_subject ).
  ENDMETHOD.


  METHOD cut_keeps_short_text.
    " Given a short subject
    DATA(text) = `root_item`.

    " When the length limit exceeds the text length
    DATA(result) = shortener->cut( text           = text
                                   maximum_length = 25 ).

    " Then the whole text remains
    cl_abap_unit_assert=>assert_equals(
        act = result
        exp = text ).
  ENDMETHOD.


  METHOD cut_removes_final_underscore.
    " Given an action with an underscore at position twenty
    DATA(text) = `calc_transportation_charges`.

    " When cutting immediately after that underscore
    DATA(result) = shortener->cut( text           = text
                                   maximum_length = 20 ).

    " Then the shortened text ends with the preceding word
    cl_abap_unit_assert=>assert_equals(
        act = result
        exp = `calc_transportation` ).
  ENDMETHOD.


  METHOD cut_with_nonpositive_limit.
    " Given a nonempty subject
    DATA(text) = `item`.

    " When there is no space left or the limit is already exceeded
    DATA(at_zero) = shortener->cut( text           = text
                                    maximum_length = 0 ).
    DATA(below_zero) = shortener->cut( text           = text
                                       maximum_length = -1 ).

    " Then both cuts return empty text
    cl_abap_unit_assert=>assert_initial( at_zero ).
    cl_abap_unit_assert=>assert_initial( below_zero ).
  ENDMETHOD.


  METHOD all_forms_fit_length_limit.
    " Given a subject whose three parts compete for space
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts(
        outer_nodes = `transportcharges_internal`
        own_node    = `chargeitem`
        ending      = `to_parent` ).

    " When generating forms for a read method
    DATA(forms) = shortener->get_forms( parts          = parts
                                        maximum_length = 25 ).

    " Then every form fits including its separators
    cl_abap_unit_assert=>assert_not_initial( forms ).
    LOOP AT forms ASSIGNING FIELD-SYMBOL(<form>).
      cl_abap_unit_assert=>assert_true(
          act = xsdbool( strlen( <form>-text ) <= 25 )
          msg = |Form { <form>-text } exceeds 25 characters| ).
    ENDLOOP.
  ENDMETHOD.


  METHOD words_have_three_chars_or_more.
    DATA words TYPE string_table.
    DATA word TYPE string.

    " Given three eight-character words that cannot all fit in full
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts(
        outer_nodes = `abcdefgh`
        own_node    = `ijklmnop`
        ending      = `qrstuvwx` ).

    " When generating forms of at most twenty characters
    DATA(forms) = shortener->get_forms( parts          = parts
                                        maximum_length = 20 ).

    " Then every word in every returned form has at least three characters
    cl_abap_unit_assert=>assert_not_initial( forms ).
    DATA(form) = VALUE zcl_bfw_name_shortener=>form( ).
    LOOP AT forms INTO form.
      SPLIT form-text AT `_` INTO TABLE words.
      LOOP AT words INTO word.
        cl_abap_unit_assert=>assert_true(
            act = xsdbool( strlen( word ) >= 3 )
            msg = |Word "{ word }" is too short in form { form-text }| ).
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD whole_subject_fits_exactly.
    " Given a subject with nineteen characters including its separators
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts(
        outer_nodes = `root`
        own_node    = `item`
        ending      = `to_parent` ).

    " When the subject fills the available space exactly
    DATA(forms) = shortener->get_forms( parts          = parts
                                        maximum_length = 19 ).

    " Then the whole subject is available
    cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( forms[ text = `root_item_to_parent` ] ) ) ).
  ENDMETHOD.


  METHOD forms_keep_outer_last_word.
    " Given a long outer node with a distinctive last word
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts(
        outer_nodes = `transportcharges_internal`
        ending      = `chargeitem` ).

    " When the full path exceeds the length limit
    DATA(forms) = shortener->get_forms( parts          = parts
                                        maximum_length = 25 ).

    " Then one form combines that word with the whole ending
    cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( forms[ text = `internal_chargeitem` ] ) ) ).
  ENDMETHOD.


  METHOD beginning_has_higher_quality.
    " Given a long action whose last word can be retained
    DATA(parts) = VALUE zcl_bfw_name_shortener=>subject_parts( ending = `calc_transportation_charges` ).

    " When generating forms for an execute method
    DATA(forms) = shortener->get_forms( parts          = parts
                                        maximum_length = 22 ).

    " Then both forms are available and the uninterrupted beginning ranks higher
    cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( forms[ text = `calc_transportation_ch` ] ) ) ).
    cl_abap_unit_assert=>assert_true( act = xsdbool( line_exists( forms[ text = `calc_transport_charges` ] ) ) ).
    cl_abap_unit_assert=>assert_true(
        act = xsdbool( forms[ text = `calc_transportation_ch` ]-quality
                     > forms[ text = `calc_transport_charges` ]-quality ) ).
  ENDMETHOD.
ENDCLASS.
