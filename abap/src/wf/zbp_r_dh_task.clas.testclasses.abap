CLASS ltcl_null_notify DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
ENDCLASS.

CLASS ltcl_null_notify IMPLEMENTATION.
  METHOD zif_dh_wf_notify~task_opened.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    RETURN.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_task DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mv_inst TYPE zdh_uuid.
    DATA mv_task TYPE zdh_uuid.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup RAISING zcx_dh.
    METHODS teardown.
    METHODS commit_ok RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS open_step RETURNING VALUE(rv) TYPE zdh_wf_step_id.
    METHODS decide_via_eml_advances FOR TESTING.
    METHODS decide_closed_task_fails FOR TESTING.
    METHODS reject_needs_note_072 FOR TESTING.
    METHODS forward_via_eml FOR TESTING.
ENDCLASS.

CLASS ltcl_task IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_SUBST' )
      ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' )
      ( 'ZDH_AUDIT' ) ( 'ZDH_NOTIF' ) ( 'ZR_DH_TASK' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    " Akış: başla → t1 (oturum kullanıcısı) → t2 (NEXTUSER) → bitiş. RAP örneği ZR_DH_TASK ikizinde.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_task WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_null_notify( ) iv_now = 0 ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' title = 'Fatura' ) ).
    lt_wf = VALUE #( ( flow_id = 'T1' ver = 1 status = 'P' owner = 'FLOWOWNER' ) ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      |\{"steps":[\{"id":"a","kind":"start"\},\{"id":"t1","kind":"task","assign":"user","user":"{ sy-uname }",| &&
      |"decisions":"A,R,B"\},\{"id":"t2","kind":"task","assign":"user","user":"NEXTUSER"\},\{"id":"e","kind":"end"\}],| &&
      |"edges":[\{"src":"a","tgt":"t1"\},\{"src":"t1","tgt":"t2"\},\{"src":"t2","tgt":"e"\}]\}| ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = 'T1'.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = 'T1'.
      <ls_edge>-ver = 1.
    ENDLOOP.
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
    mv_inst = zcl_dh_wf_engine=>start( iv_doc = c_doc iv_flow = 'T1' ).
    SELECT SINGLE task_id FROM zdh_wf_task WHERE inst_id = @mv_inst AND status = 'O' INTO @mv_task.
    lt_rap = VALUE #( ( taskid = mv_task instid = mv_inst stepid = 't1' assignee = sy-uname status = 'O'
                        docid = c_doc flowid = 'T1' flowver = 1 ) ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
  ENDMETHOD.

  METHOD commit_ok.
    COMMIT ENTITIES RESPONSE OF zr_dh_task FAILED DATA(ls_failed).
    rv_ok = xsdbool( ls_failed IS INITIAL ).
    IF rv_ok = abap_false.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD open_step.
    SELECT SINGLE step_id FROM zdh_wf_task WHERE inst_id = @mv_inst AND status = 'O' INTO @rv.
  ENDMETHOD.

  METHOD decide_via_eml_advances.
    MODIFY ENTITIES OF zr_dh_task ENTITY Task
      EXECUTE decide FROM VALUE #( ( TaskId = mv_task %param = VALUE #( Decision = 'A' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_equals( act = open_step( ) exp = 't1' msg = 'eylem yazmaz (Ruling 3)' ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    cl_abap_unit_assert=>assert_equals( act = open_step( ) exp = 't2' ).
  ENDMETHOD.

  METHOD decide_closed_task_fails.
    MODIFY ENTITIES OF zr_dh_task ENTITY Task
      EXECUTE decide FROM VALUE #( ( TaskId = mv_task %param = VALUE #( Decision = 'A' ) ) ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    MODIFY ENTITIES OF zr_dh_task ENTITY Task
      EXECUTE decide FROM VALUE #( ( TaskId = mv_task %param = VALUE #( Decision = 'A' ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-task ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-task[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '073' ).
    cl_abap_unit_assert=>assert_equals( act = open_step( ) exp = 't2' msg = 'motor bir kez ilerledi' ).
  ENDMETHOD.

  METHOD reject_needs_note_072.
    MODIFY ENTITIES OF zr_dh_task ENTITY Task
      EXECUTE decide FROM VALUE #( ( TaskId = mv_task %param = VALUE #( Decision = 'R' ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-task ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-task[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '072' ).
  ENDMETHOD.

  METHOD forward_via_eml.
    MODIFY ENTITIES OF zr_dh_task ENTITY Task
      EXECUTE forward FROM VALUE #( ( TaskId = mv_task %param = VALUE #( ToUser = 'DEPUTY' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE assignee FROM zdh_wf_task WHERE inst_id = @mv_inst AND status = 'O' INTO @DATA(lv_to).
    cl_abap_unit_assert=>assert_equals( act = lv_to exp = 'DEPUTY' ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_task_visible DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_cds TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS task_visible_to_active_subst FOR TESTING.
ENDCLASS.

CLASS ltcl_task_visible IMPLEMENTATION.
  METHOD class_setup.
    go_cds = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_TASKVISIBLE' ).
  ENDMETHOD.

  METHOD class_teardown.
    go_cds->destroy( ).
  ENDMETHOD.

  METHOD task_visible_to_active_subst.
    " Asıl kişi ve bugün geçerli vekil görür; süresi geçmiş vekil görmez (Review Focus 1).
    DATA lt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_task = VALUE #( ( task_id = '000000000000000000000000000000F1' assignee = 'BOSS' status = 'O' ) ).
    lt_subst = VALUE #( ( uname = 'BOSS' date_from = sy-datum - 1 date_to = sy-datum + 1 subst = 'DEPUTY' )
                        ( uname = 'BOSS' date_from = sy-datum - 10 date_to = sy-datum - 2 subst = 'OLDDEP' ) ).
    go_cds->insert_test_data( lt_task ).
    go_cds->insert_test_data( lt_subst ).
    SELECT uname FROM zi_dh_taskvisible WHERE taskid = '000000000000000000000000000000F1'
      ORDER BY uname INTO TABLE @DATA(lt_users).
    DATA(lt_exp) = lt_users.
    lt_exp = VALUE #( ( uname = 'BOSS' ) ( uname = 'DEPUTY' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_users exp = lt_exp ).
  ENDMETHOD.
ENDCLASS.
