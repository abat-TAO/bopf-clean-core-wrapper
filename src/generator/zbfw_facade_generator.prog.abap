"! Generates a typed facade class for a classic BOPF business object: one method per selected node, association,
"! alternative key, action or query, each delegating to the BOPF wrapper engine. Enter the name of an existing
"! facade and press Enter to load its selection, business object and package. F4 on a selection lists the names
"! of the business object; the chosen ones are added. A pattern such as * selects all names of its kind; the tab
"! "Exclude Single Values" and the dependent objects narrow the patterns down. What customer enhancements added to the
"! business object only gets into the facade if you include these enhancements. The result lists what a pattern found
"! but had to leave out, with the reason. Never edit a generated class by hand; change the selection here and generate
"! again.
REPORT zbfw_facade_generator.

DATA selection_name TYPE c LENGTH 70.

SELECTION-SCREEN BEGIN OF BLOCK target WITH FRAME TITLE TEXT-001.
PARAMETERS p_facade TYPE seoclsname OBLIGATORY.
PARAMETERS p_bo TYPE /bobf/conf_bo_name.
PARAMETERS p_devc TYPE devclass.
PARAMETERS p_trkorr TYPE trkorr.
SELECTION-SCREEN END OF BLOCK target.

SELECTION-SCREEN BEGIN OF BLOCK entries WITH FRAME TITLE TEXT-002.
SELECT-OPTIONS s_nodes FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_writes FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_assocs FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_altkey FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_action FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_query FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_depobj FOR selection_name NO INTERVALS.
SELECT-OPTIONS s_enhanc FOR selection_name NO INTERVALS.
SELECTION-SCREEN END OF BLOCK entries.


CLASS lcl_facade_report DEFINITION FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES selection_options LIKE RANGE OF selection_name.

    "! Fills the screen from an existing facade, but only while nothing else has been entered
    METHODS load_selection.

    METHODS generate.

    "! Lists the names of one kind for the business object on the screen and adds the chosen ones
    "! @parameter kind    | One of ZCL_BFW_FACADE_GENERATOR=>KINDS
    "! @parameter options | Select-option the chosen names are added to, without duplicates
    METHODS show_value_help
      IMPORTING
        kind    TYPE string
      CHANGING
        options TYPE selection_options.

  PRIVATE SECTION.
    "! The business object on the screen; an input help does not transport screen values to the program
    METHODS read_business_object
      RETURNING
        VALUE(result) TYPE string.

    "! Single values and patterns only: ranges and comparisons of names make no sense
    METHODS get_option_errors
      RETURNING
        VALUE(result) TYPE string_table.

    "! Selection of the facade before: its resolved selection, if it has one, otherwise its selection
    METHODS get_previous_selection
      RETURNING
        VALUE(result) TYPE string_table.

    "! Customer enhancements that the facade on the screen uses, although its selection does not name them: it was
    "! generated before the screen asked for them. Without them it would lose the methods they added.
    METHODS get_used_enhancements
      RETURNING
        VALUE(result) TYPE selection_options.

    METHODS get_result_lines
      IMPORTING
        facade        TYPE zcl_bfw_facade_generator=>facade
        notes         TYPE zcl_bfw_facade_generator=>generation_notes
        previous      TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS indent
      IMPORTING
        lines         TYPE string_table
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS get_selectable_names
      IMPORTING
        business_object TYPE string
        kind            TYPE string
      RETURNING
        VALUE(result)   TYPE zcl_bfw_metadata=>selectable_names.

    "! Customer enhancements, each with what it enhances and its package
    METHODS get_enhancement_names
      IMPORTING
        business_object TYPE string
      RETURNING
        VALUE(result)   TYPE zcl_bfw_metadata=>selectable_names.

    METHODS is_screen_empty
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS get_selection
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS to_selection_lines
      IMPORTING
        kind          TYPE string
        options       TYPE selection_options
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS write_lines
      IMPORTING
        lines TYPE string_table.
ENDCLASS.


CLASS lcl_facade_report IMPLEMENTATION.

  METHOD load_selection.
    DATA option TYPE LINE OF selection_options.

    IF is_screen_empty( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(writer) = NEW zcl_bfw_facade_writer( ).
    DATA(generator) = NEW zcl_bfw_facade_generator( ).
    DATA(selection_source) = writer->read_method_source( class_name  = p_facade
                                                         method_name = `GET_SELECTION` ).
    IF generator->is_generated_source( selection_source ) = abap_false.
      RETURN.
    ENDIF.

    generator->parse_selection( EXPORTING selection = generator->get_selection_from_source( selection_source )
                                IMPORTING entries   = DATA(entries) ).
    " The constructor holds the name of the business object as its only literal
    DATA(constructor_literals) = generator->get_selection_from_source(
                                   writer->read_method_source( class_name  = p_facade
                                                               method_name = `CONSTRUCTOR` ) ).
    p_bo = VALUE #( constructor_literals[ 1 ] OPTIONAL ).
    SELECT SINGLE devclass FROM tadir
      WHERE pgmid    = 'R3TR'
        AND object   = 'CLAS'
        AND obj_name = @p_facade
      INTO @p_devc.
    IF sy-subrc <> 0.
      CLEAR p_devc.
    ENDIF.

    LOOP AT entries ASSIGNING FIELD-SYMBOL(<entry>).
      option = VALUE #( sign   = COND #( WHEN <entry>-exclusion = abap_true THEN 'E' ELSE 'I' )
                        option = COND #( WHEN generator->is_pattern( <entry>-name ) = abap_true THEN 'CP' ELSE 'EQ' )
                        low    = COND string( WHEN <entry>-alias IS INITIAL
                                              THEN <entry>-name
                                              ELSE |{ <entry>-name } = { <entry>-alias }| ) ).
      CASE <entry>-kind.
        WHEN zcl_bfw_facade_generator=>kinds-node.
          INSERT option INTO TABLE s_nodes.
        WHEN zcl_bfw_facade_generator=>kinds-writable_node.
          INSERT option INTO TABLE s_writes.
        WHEN zcl_bfw_facade_generator=>kinds-association.
          INSERT option INTO TABLE s_assocs.
        WHEN zcl_bfw_facade_generator=>kinds-alternative_key.
          INSERT option INTO TABLE s_altkey.
        WHEN zcl_bfw_facade_generator=>kinds-action.
          INSERT option INTO TABLE s_action.
        WHEN zcl_bfw_facade_generator=>kinds-query.
          INSERT option INTO TABLE s_query.
        WHEN zcl_bfw_facade_generator=>kinds-dependent_object.
          INSERT option INTO TABLE s_depobj.
        WHEN zcl_bfw_facade_generator=>kinds-customer_enhancement.
          INSERT option INTO TABLE s_enhanc.
      ENDCASE.
    ENDLOOP.
    IF s_enhanc[] IS INITIAL.
      s_enhanc[] = get_used_enhancements( ).
    ENDIF.
  ENDMETHOD.


  METHOD generate.
    DATA facade TYPE zcl_bfw_facade_generator=>facade.
    DATA notes TYPE zcl_bfw_facade_generator=>generation_notes.

    DATA(errors) = get_option_errors( ).
    DATA(previous) = get_previous_selection( ).
    IF errors IS INITIAL.
      NEW zcl_bfw_facade_generator( )->build( EXPORTING business_object = p_bo
                                                        class_name      = p_facade
                                                        package         = p_devc
                                                        selection       = get_selection( )
                                                        previous        = previous
                                              IMPORTING facade          = facade
                                                        errors          = errors
                                                        notes           = notes ).
    ENDIF.
    IF errors IS INITIAL.
      errors = NEW zcl_bfw_facade_writer( )->write( facade    = facade
                                                    package   = p_devc
                                                    transport = p_trkorr ).
    ENDIF.

    IF errors IS NOT INITIAL.
      write_lines( VALUE #( ( |{ p_facade }: not generated or not activated| )
                            ( LINES OF errors ) ) ).
      RETURN.
    ENDIF.
    write_lines( get_result_lines( facade   = facade
                                   notes    = notes
                                   previous = previous ) ).
  ENDMETHOD.


  METHOD get_option_errors.
    DATA(all_options) = VALUE selection_options( ( LINES OF s_nodes[] )
                                                 ( LINES OF s_writes[] )
                                                 ( LINES OF s_assocs[] )
                                                 ( LINES OF s_altkey[] )
                                                 ( LINES OF s_action[] )
                                                 ( LINES OF s_query[] )
                                                 ( LINES OF s_depobj[] )
                                                 ( LINES OF s_enhanc[] ) ).
    result = VALUE #( FOR given IN all_options WHERE ( option <> 'EQ' AND option <> 'CP' )
                      ( |{ given-low }: option { given-option } is not supported; enter single values or patterns| ) ).
  ENDMETHOD.


  METHOD get_previous_selection.
    DATA(writer) = NEW zcl_bfw_facade_writer( ).
    DATA(generator) = NEW zcl_bfw_facade_generator( ).
    DATA(selection_source) = writer->read_method_source( class_name  = p_facade
                                                         method_name = `GET_SELECTION` ).
    " Only a facade of this generator has names to keep
    IF generator->is_generated_source( selection_source ) = abap_false.
      RETURN.
    ENDIF.
    result = generator->get_selection_from_source(
               writer->read_method_source( class_name  = p_facade
                                           method_name = zcl_bfw_facade_generator=>resolved_selection_method ) ).
    IF result IS INITIAL.
      result = generator->get_selection_from_source( selection_source ).
    ENDIF.
  ENDMETHOD.


  METHOD get_used_enhancements.
    TRY.
        DATA(enhancements) = NEW zcl_bfw_facade_generator( )->get_used_enhancements(
                               business_object = p_bo
                               selection       = get_previous_selection( ) ).
      CATCH zcx_bfw_access.
        " Generating the facade reports what is wrong with its business object
        RETURN.
    ENDTRY.
    result = VALUE #( FOR enhancement IN enhancements ( sign   = 'I'
                                                        option = 'EQ'
                                                        low    = enhancement-name ) ).
  ENDMETHOD.


  METHOD get_result_lines.
    result = VALUE #( ( |{ facade-class_name } was generated and activated with { lines( facade-methods ) } methods| ) ).
    IF previous IS INITIAL.
      result = VALUE #( BASE result
                        ( LINES OF indent( VALUE #( FOR method IN facade-methods ( method-name ) ) ) ) ).
    ELSE.
      result = VALUE #( BASE result
                        ( |New methods: { lines( notes-new_methods ) }| )
                        ( LINES OF indent( notes-new_methods ) )
                        ( |Methods gone: { lines( notes-gone_methods ) }| )
                        ( LINES OF indent( notes-gone_methods ) ) ).
    ENDIF.
    IF notes-automatic_names IS NOT INITIAL.
      result = VALUE #( BASE result
                        ( `Named automatically; to choose another name, add NAME = alias to the selection:` )
                        ( LINES OF indent( notes-automatic_names ) ) ).
    ENDIF.
    IF notes-left_out IS NOT INITIAL.
      result = VALUE #( BASE result
                        ( `Left out, with the reason:` )
                        ( LINES OF indent( notes-left_out ) ) ).
    ENDIF.
  ENDMETHOD.


  METHOD indent.
    result = VALUE #( FOR given IN lines ( |  { given }| ) ).
  ENDMETHOD.


  METHOD show_value_help.
    CONSTANTS name_length TYPE i VALUE 70.
    CONSTANTS info_length TYPE i VALUE 100.
    TYPES:
      BEGIN OF value,
        name TYPE c LENGTH name_length,
        info TYPE c LENGTH info_length,
      END OF value.
    TYPES columns TYPE STANDARD TABLE OF dfies WITH EMPTY KEY.
    DATA values TYPE STANDARD TABLE OF value WITH EMPTY KEY.
    DATA chosen_values TYPE STANDARD TABLE OF ddshretval WITH EMPTY KEY.

    DATA(business_object) = read_business_object( ).
    TRY.
        DATA(names) = get_selectable_names( business_object = business_object
                                            kind            = kind ).
      CATCH zcx_bfw_access INTO DATA(error).
        MESSAGE ID error->if_t100_message~t100key-msgid TYPE 'S' NUMBER error->if_t100_message~t100key-msgno
                WITH error->if_t100_dyn_msg~msgv1 error->if_t100_dyn_msg~msgv2
                     error->if_t100_dyn_msg~msgv3 error->if_t100_dyn_msg~msgv4
                DISPLAY LIKE 'E'.
        RETURN.
    ENDTRY.

    values = VALUE #( FOR name IN names ( name = name-name
                                          info = name-info ) ).
    " Columns without dictionary types must be described: lengths in characters, offsets and internal lengths in bytes
    DATA(column_descriptions) = VALUE columns(
      ( fieldname = 'NAME'
        position  = 1
        offset    = 0
        inttype   = 'C'
        datatype  = 'CHAR'
        leng      = name_length
        outputlen = name_length
        intlen    = name_length * cl_abap_char_utilities=>charsize
        reptext   = 'Name'
        scrtext_s = 'Name'
        scrtext_m = 'Name'
        scrtext_l = 'Name' )
      ( fieldname = 'INFO'
        position  = 2
        offset    = name_length * cl_abap_char_utilities=>charsize
        inttype   = 'C'
        datatype  = 'CHAR'
        leng      = info_length
        outputlen = info_length
        intlen    = info_length * cl_abap_char_utilities=>charsize
        reptext   = 'Info'
        scrtext_s = 'Info'
        scrtext_m = 'Info'
        scrtext_l = 'Info' ) ).
    DATA(title) = CONV sytitle( |{ business_object }: { kind }| ).
    CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
      EXPORTING
        retfield        = 'NAME'
        value_org       = 'S'
        multiple_choice = abap_true
        window_title    = title
      TABLES
        value_tab       = values
        field_tab       = column_descriptions
        return_tab      = chosen_values
      EXCEPTIONS
        parameter_error = 1
        no_values_found = 2
        OTHERS          = 3.
    IF sy-subrc <> 0.
      MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    LOOP AT chosen_values ASSIGNING FIELD-SYMBOL(<chosen_value>).
      IF NOT line_exists( options[ low = <chosen_value>-fieldval ] ).
        INSERT VALUE #( sign   = 'I'
                        option = 'EQ'
                        low    = <chosen_value>-fieldval ) INTO TABLE options.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD read_business_object.
    DATA screen_values TYPE STANDARD TABLE OF rsselread WITH EMPTY KEY.

    screen_values = VALUE #( ( name = 'P_BO'
                               kind = 'P' ) ).
    CALL FUNCTION 'RS_SELECTIONSCREEN_READ'
      EXPORTING
        program     = sy-repid
      TABLES
        fieldvalues = screen_values.
    result = to_upper( condense( VALUE string( screen_values[ 1 ]-fieldvalue OPTIONAL ) ) ).
  ENDMETHOD.


  METHOD get_selectable_names.
    IF kind = zcl_bfw_facade_generator=>kinds-customer_enhancement.
      result = get_enhancement_names( business_object ).
      RETURN.
    ENDIF.

    " The factory refuses business objects that are not classic BOPF
    zcl_bfw_factory=>get_business_object( business_object ).
    TRY.
        result = NEW zcl_bfw_metadata( /bobf/cl_frw_factory=>get_configuration(
                                         /bobf/cl_frw_factory=>query_bo( CONV #( business_object ) ) )
                                     )->get_selectable_names( kind ).
      CATCH /bobf/cx_frw INTO DATA(error).
        zcx_bfw_access=>raise_bopf_error( business_object = business_object
                                          previous        = error ).
    ENDTRY.
  ENDMETHOD.


  METHOD get_enhancement_names.
    DATA(enhancements) = NEW zcl_bfw_facade_generator( )->get_customer_enhancements( business_object ).
    result = VALUE #( FOR enhancement IN enhancements
                      ( name = enhancement-name
                        info = |{ enhancement-enhanced_object }, package { enhancement-package }| ) ).
  ENDMETHOD.


  METHOD is_screen_empty.
    result = xsdbool( p_bo IS INITIAL
                  AND s_nodes[] IS INITIAL
                  AND s_writes[] IS INITIAL
                  AND s_assocs[] IS INITIAL
                  AND s_altkey[] IS INITIAL
                  AND s_action[] IS INITIAL
                  AND s_query[] IS INITIAL
                  AND s_depobj[] IS INITIAL
                  AND s_enhanc[] IS INITIAL ).
  ENDMETHOD.


  METHOD get_selection.
    result = VALUE #( ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-node
                                                     options = s_nodes[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-writable_node
                                                     options = s_writes[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-association
                                                     options = s_assocs[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-alternative_key
                                                     options = s_altkey[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-action
                                                     options = s_action[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-query
                                                     options = s_query[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-dependent_object
                                                     options = s_depobj[] ) )
                      ( LINES OF to_selection_lines( kind    = zcl_bfw_facade_generator=>kinds-customer_enhancement
                                                     options = s_enhanc[] ) ) ).
  ENDMETHOD.


  METHOD to_selection_lines.
    result = VALUE #( FOR option IN options WHERE ( low IS NOT INITIAL )
                      ( COND #( WHEN option-sign = 'E'
                                THEN |exclude { kind } { condense( option-low ) }|
                                ELSE |{ kind } { condense( option-low ) }| ) ) ).
  ENDMETHOD.


  METHOD write_lines.
    LOOP AT lines ASSIGNING FIELD-SYMBOL(<line>).
      WRITE / <line>.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.


" The screen shows the header line of a select-option as its first line, and the next PAI writes the screen back to
" the first line. So whenever the program fills a select-option, its header line is set to the first line.
AT SELECTION-SCREEN ON p_facade.
  NEW lcl_facade_report( )->load_selection( ).
  s_nodes = VALUE #( s_nodes[ 1 ] OPTIONAL ).
  s_writes = VALUE #( s_writes[ 1 ] OPTIONAL ).
  s_assocs = VALUE #( s_assocs[ 1 ] OPTIONAL ).
  s_altkey = VALUE #( s_altkey[ 1 ] OPTIONAL ).
  s_action = VALUE #( s_action[ 1 ] OPTIONAL ).
  s_query = VALUE #( s_query[ 1 ] OPTIONAL ).
  s_depobj = VALUE #( s_depobj[ 1 ] OPTIONAL ).
  s_enhanc = VALUE #( s_enhanc[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_nodes-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-node
                                             CHANGING  options = s_nodes[] ).
  s_nodes = VALUE #( s_nodes[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_writes-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-node
                                             CHANGING  options = s_writes[] ).
  s_writes = VALUE #( s_writes[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_assocs-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-association
                                             CHANGING  options = s_assocs[] ).
  s_assocs = VALUE #( s_assocs[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_altkey-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-alternative_key
                                             CHANGING  options = s_altkey[] ).
  s_altkey = VALUE #( s_altkey[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_action-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-action
                                             CHANGING  options = s_action[] ).
  s_action = VALUE #( s_action[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_query-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-query
                                             CHANGING  options = s_query[] ).
  s_query = VALUE #( s_query[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_depobj-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_metadata=>selectable_kinds-dependent_object
                                             CHANGING  options = s_depobj[] ).
  s_depobj = VALUE #( s_depobj[ 1 ] OPTIONAL ).


AT SELECTION-SCREEN ON VALUE-REQUEST FOR s_enhanc-low.
  NEW lcl_facade_report( )->show_value_help( EXPORTING kind    = zcl_bfw_facade_generator=>kinds-customer_enhancement
                                             CHANGING  options = s_enhanc[] ).
  s_enhanc = VALUE #( s_enhanc[ 1 ] OPTIONAL ).


START-OF-SELECTION.
  NEW lcl_facade_report( )->generate( ).
