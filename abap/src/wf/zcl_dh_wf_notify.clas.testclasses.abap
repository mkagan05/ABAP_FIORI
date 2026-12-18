CLASS ltcl_notify_mail DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_task TYPE zdh_uuid VALUE '0A1B2C3D4E5F60718293A4B5C6D7E8F9',
               c_inst TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS task RETURNING VALUE(rs) TYPE zdh_wf_task.
    METHODS task_mail_has_step_and_doc FOR TESTING.
    METHODS task_mail_link_opens_tasks FOR TESTING.
    METHODS overdue_mail_subject FOR TESTING.
    METHODS reminder_mail_subject FOR TESTING.
    METHODS values_are_escaped FOR TESTING.
    METHODS step_mail_links_monitor FOR TESTING.
    METHODS missing_address_audited FOR TESTING.
    METHODS task_opened_writes_notif FOR TESTING.
    "! Belge türü bayrakları (M7c): MUTE_ASSIGN/MUTE_SLA doluysa e-posta gönderilmez (denetimde MAIL_ERR de olmaz).
    METHODS notify_assign_off_no_mail FOR TESTING.
    METHODS notify_sla_off_no_mail FOR TESTING.
    METHODS mail_errors RETURNING VALUE(rv) TYPE i.
ENDCLASS.

CLASS ltcl_notify_mail IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_CONFIG' ) ( 'ZDH_DOC' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_SUBST' )
      ( 'USR21' ) ( 'ADR6' ) ( 'ZDH_AUDIT' ) ( 'ZDH_NOTIF' ) ( 'ZDH_DTYPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_conf = VALUE #( ( conf_key = 'APP_URL' conf_value = 'https://fiori.example/#DocHub-manage&/' ) ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' title = 'Fatura 4711' ) ).
    lt_inst = VALUE #( ( inst_id = c_inst flow_id = 'WF01' ver = 3 doc_id = c_doc status = 'R' ) ).
    lt_step = VALUE #( ( flow_id = 'WF01' ver = 3 step_id = 'n2' kind = 'task' name = 'Index check' ) ).
    go_env->insert_test_data( lt_conf ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_step ).
  ENDMETHOD.

  METHOD task.
    rs = VALUE #( task_id = c_task inst_id = c_inst step_id = 'n2' assignee = 'CHECKER' status = 'O'
                  opened_at = '20261209080000' due_at = '20261209160000' ).
  ENDMETHOD.

  METHOD task_mail_has_step_and_doc.
    DATA(ls_mail) = zcl_dh_wf_notify=>task_mail( is_task = task( ) iv_kind = 'N' iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `New task: Index check` ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_mail-body exp = `*Fatura 4711*` ).
  ENDMETHOD.

  METHOD task_mail_link_opens_tasks.
    DATA(ls_mail) = zcl_dh_wf_notify=>task_mail( is_task = task( ) iv_kind = 'N' iv_langu = 'E' ).
    " CP kalıbında # ve & özel olduğundan contains; & HTML özniteliğinde &amp; olur.
    cl_abap_unit_assert=>assert_true( xsdbool( contains(
      val = ls_mail-body
      sub = `href="https://fiori.example/#DocHub-manage&amp;/tasks?t=0a1b2c3d-4e5f-6071-8293-a4b5c6d7e8f9"` ) ) ).
  ENDMETHOD.

  METHOD overdue_mail_subject.
    DATA(ls_mail) = zcl_dh_wf_notify=>task_mail( is_task = task( ) iv_kind = 'L' iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `Overdue task: Index check` ).
  ENDMETHOD.

  METHOD reminder_mail_subject.
    DATA(ls_mail) = zcl_dh_wf_notify=>task_mail( is_task = task( ) iv_kind = 'R' iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `Task reminder: Index check` ).
  ENDMETHOD.

  METHOD values_are_escaped.
    UPDATE zdh_doc SET title = '<b>x</b>' WHERE doc_id = @c_doc.
    DATA(ls_mail) = zcl_dh_wf_notify=>task_mail( is_task = task( ) iv_kind = 'N' iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_mail-body exp = `*&lt;b&gt;x*` ).
    cl_abap_unit_assert=>assert_char_np( act = ls_mail-body exp = `*<b>x*` ).
  ENDMETHOD.

  METHOD step_mail_links_monitor.
    DATA(ls_mail) = zcl_dh_wf_notify=>step_mail_text(
      is_inst  = VALUE #( inst_id = c_inst flow_id = 'WF01' ver = 3 doc_id = c_doc )
      is_step  = VALUE #( flow_id = 'WF01' ver = 3 step_id = 'n9' kind = 'mail' name = 'Notify accounting' )
      iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `Notify accounting: Fatura 4711` ).
    cl_abap_unit_assert=>assert_true( xsdbool( contains(
      val = ls_mail-body sub = `/flows?i=00000000-0000-0000-0000-0000000000e1"` ) ) ).
  ENDMETHOD.
  METHOD missing_address_audited.
    " E-posta adresi olmayan kişi: gönderim hatası kaydetme aşamasında MESSAGE ile değil denetim
    " kaydıyla raporlanır; akış (karar, yükleme) durmaz (M2 incelemesi #9).
    zcl_dh_wf_notify=>create( )->task_opened( task( ) ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_type = 'WF' AND obj_id = @c_inst AND action = 'MAIL_ERR' INTO @DATA(lv_n).
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 1 ).
  ENDMETHOD.

  METHOD task_opened_writes_notif.
    " Zil: e-postaya ek olarak uygulama içi bildirim (plan M3 Ruling 8), Görevlerim'de görevi açar.
    zcl_dh_wf_notify=>create( )->task_opened( task( ) ).
    SELECT SINGLE * FROM zdh_notif WHERE uname = 'CHECKER' INTO @DATA(ls_notif).
    cl_abap_unit_assert=>assert_equals( act = ls_notif-kind exp = 'TASK' ).
    cl_abap_unit_assert=>assert_equals( act = ls_notif-params exp = `["Index check","Fatura 4711"]` ).
    cl_abap_unit_assert=>assert_equals( act = ls_notif-link
                                        exp = |tasks?t={ zcl_dh_wf_graph=>guid_text( c_task ) }| ).
  ENDMETHOD.
  METHOD mail_errors.
    SELECT COUNT(*) FROM zdh_audit WHERE obj_type = 'WF' AND obj_id = @c_inst AND action = 'MAIL_ERR' INTO @rv.
  ENDMETHOD.

  METHOD notify_assign_off_no_mail.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZFI_INV' mute_assign = abap_true ) ).
    go_env->insert_test_data( lt_type ).
    zcl_dh_wf_notify=>create( )->task_opened( task( ) ).
    cl_abap_unit_assert=>assert_equals( act = mail_errors( ) exp = 0 ).
    " Uygulama içi bildirim kalır.
    SELECT COUNT(*) FROM zdh_notif WHERE uname = 'CHECKER' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_equals( act = lv_notif exp = 1 ).
  ENDMETHOD.

  METHOD notify_sla_off_no_mail.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    zcl_dh_wf_notify=>create( )->task_overdue( is_task = task( ) iv_to = 'BOSS' ).
    " Susturulmamış tür: gönderim denenir (adres yok → MAIL_ERR); susturulunca yeni deneme olmaz.
    cl_abap_unit_assert=>assert_equals( act = mail_errors( ) exp = 1 ).
    lt_type = VALUE #( ( doctype = 'ZFI_INV' mute_sla = abap_true ) ).
    go_env->insert_test_data( lt_type ).
    zcl_dh_wf_notify=>create( )->task_overdue( is_task = task( ) iv_to = 'BOSS' ).
    cl_abap_unit_assert=>assert_equals( act = mail_errors( ) exp = 1 ).
  ENDMETHOD.
ENDCLASS.
