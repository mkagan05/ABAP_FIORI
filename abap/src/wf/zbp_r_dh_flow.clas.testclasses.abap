CLASS ltcl_flow DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS commit_ok RETURNING VALUE(rv_ok) TYPE abap_bool.
    "! Akış tabloda ve RAP ikizinde (ZR_DH_FLOW) v1 taslak.
    METHODS existing_draft
      IMPORTING iv_json TYPE string OPTIONAL
      RAISING   zcx_dh.
    METHODS valid_json RETURNING VALUE(rv) TYPE string.
    METHODS status RETURNING VALUE(rv) TYPE zdh_wf_status.
    METHODS create_flow_by_admin FOR TESTING.
    METHODS create_flow_needs_admin FOR TESTING.
    METHODS create_existing_fails_094 FOR TESTING RAISING zcx_dh.
    METHODS save_graph_and_publish FOR TESTING RAISING zcx_dh.
    METHODS publish_with_errors_fails FOR TESTING RAISING zcx_dh.
    METHODS validate_returns_issues FOR TESTING RAISING zcx_dh.
    METHODS get_graph_returns_json FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_flow IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_WF' ) ( 'ZDH_WFT' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_USER_PREF' ) ( 'ZDH_AUDIT' )
      ( 'ZR_DH_FLOW' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD commit_ok.
    COMMIT ENTITIES RESPONSE OF zr_dh_flow FAILED DATA(ls_failed).
    rv_ok = xsdbool( ls_failed IS INITIAL ).
    IF rv_ok = abap_false.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD valid_json.
    rv = `{"steps":[{"id":"n1","kind":"start"},{"id":"n2","kind":"task","assign":"user","user":"CHECKER"},` &&
         `{"id":"n3","kind":"end"}],"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n3"}]}`.
  ENDMETHOD.

  METHOD existing_draft.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_flow WITH EMPTY KEY.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'Yeni' ).
    IF iv_json IS NOT INITIAL.
      zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = iv_json ).
    ENDIF.
    lt_rap = VALUE #( ( flowid = 'NEW1' ver = 1 status = 'D' name = 'Yeni' ) ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD status.
    rv = zcl_dh_wf_design=>latest( 'NEW1' )-status.
  ENDMETHOD.

  METHOD create_flow_by_admin.
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      CREATE FIELDS ( FlowId Ver Name Doctypes )
      WITH VALUE #( ( %cid = 'F' FlowId = 'NEW1' Ver = 1 Name = 'Sözleşme onayı' Doctypes = 'ZLG_CTR' ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    cl_abap_unit_assert=>assert_equals( act = status( ) exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_design=>latest( 'NEW1' )-doctypes exp = 'ZLG_CTR' ).
  ENDMETHOD.

  METHOD create_flow_needs_admin.
    zcl_dh_auth=>set_admin_double( abap_false ).
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      CREATE FIELDS ( FlowId Ver Name )
      WITH VALUE #( ( %cid = 'F' FlowId = 'NEW1' Ver = 1 Name = 'X' ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flow ).
  ENDMETHOD.

  METHOD create_existing_fails_094.
    existing_draft( ).
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      CREATE FIELDS ( FlowId Ver Name )
      WITH VALUE #( ( %cid = 'F' FlowId = 'NEW1' Ver = 1 Name = 'X' ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_flow FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flow ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flow[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '094' ).
  ENDMETHOD.

  METHOD save_graph_and_publish.
    existing_draft( ).
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      EXECUTE saveGraph FROM VALUE #( ( FlowId = 'NEW1' Ver = 1 %param = VALUE #( Graph = valid_json( ) ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT COUNT(*) FROM zdh_wf_step WHERE flow_id = 'NEW1' AND ver = 1 INTO @DATA(lv_steps).
    cl_abap_unit_assert=>assert_equals( act = lv_steps exp = 3 ).
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      EXECUTE publish FROM VALUE #( ( FlowId = 'NEW1' Ver = 1 ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    cl_abap_unit_assert=>assert_equals( act = status( ) exp = 'P' ).
  ENDMETHOD.

  METHOD publish_with_errors_fails.
    existing_draft( `{"steps":[{"id":"n1","kind":"start"}],"edges":[]}` ).
    MODIFY ENTITIES OF zr_dh_flow ENTITY Flow
      EXECUTE publish FROM VALUE #( ( FlowId = 'NEW1' Ver = 1 ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flow ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flow[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '080' ).
    cl_abap_unit_assert=>assert_equals( act = status( ) exp = 'D' ).
  ENDMETHOD.

  METHOD validate_returns_issues.
    existing_draft( `{"steps":[{"id":"n1","kind":"start"}],"edges":[]}` ).
    READ ENTITIES OF zr_dh_flow ENTITY Flow
      EXECUTE validate FROM VALUE #( ( FlowId = 'NEW1' Ver = 1 ) )
      RESULT DATA(lt_issues).
    cl_abap_unit_assert=>assert_not_initial( lt_issues ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-%param-Msgno exp = '080' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-%param-Severity exp = 'E' ).
  ENDMETHOD.

  METHOD get_graph_returns_json.
    existing_draft( valid_json( ) ).
    READ ENTITIES OF zr_dh_flow ENTITY Flow
      EXECUTE getGraph FROM VALUE #( ( FlowId = 'NEW1' Ver = 1 ) )
      RESULT DATA(lt_graph).
    cl_abap_unit_assert=>assert_char_cp( act = lt_graph[ 1 ]-%param-Graph exp = '*"kind":"task"*' ).
  ENDMETHOD.
ENDCLASS.
