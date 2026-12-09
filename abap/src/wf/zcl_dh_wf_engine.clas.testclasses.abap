CLASS ltcl_notify DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
    DATA mt_events TYPE string_table.
ENDCLASS.

CLASS ltcl_notify IMPLEMENTATION.
  METHOD zif_dh_wf_notify~task_opened.
    APPEND |OPEN { is_task-assignee }| TO mt_events.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    APPEND |LATE { iv_to }| TO mt_events.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    APPEND |REMIND { is_task-assignee }| TO mt_events.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    APPEND |MAIL { is_step-step_id }| TO mt_events.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_engine DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_s1  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_u1  TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_u2  TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_r5  TYPE zdh_uuid VALUE '000000000000000000000000000000C5',
               c_r9  TYPE zdh_uuid VALUE '000000000000000000000000000000C9',
               c_d1  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2  TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_d3  TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_now TYPE timestampl VALUE '20261209080000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_notify TYPE REF TO ltcl_notify.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! WF01 (prototip "Gelen fatura onayı"); iv_json boşsa standart grafik.
    METHODS put_flow
      IMPORTING iv_flow   TYPE zdh_wf_id DEFAULT 'WF01'
                iv_ver    TYPE i DEFAULT 3
                iv_status TYPE zdh_wf_status DEFAULT 'P'
                iv_json   TYPE string OPTIONAL
                iv_types  TYPE csequence DEFAULT 'ZFI_INV'.
    METHODS wf01_json RETURNING VALUE(rv) TYPE string.
    METHODS open_tasks
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE zcl_dh_wf_engine=>tt_task.
    METHODS only_task
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_task.
    METHODS inst
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_inst.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    "! D1 (120 mn) ile başlatıp n2'yi onaylar: n5 paralel görevleri açık.
    METHODS to_parallel RETURNING VALUE(rv_inst) TYPE zdh_uuid
                        RAISING   zcx_dh.
    METHODS linear_flow_completes FOR TESTING RAISING zcx_dh.
    METHODS gateway_yes_branch FOR TESTING RAISING zcx_dh.
    METHODS gateway_no_branch FOR TESTING RAISING zcx_dh.
    METHODS parallel_all_needs_both FOR TESTING RAISING zcx_dh.
    METHODS parallel_any_cancels_others FOR TESTING RAISING zcx_dh.
    METHODS parallel_majority FOR TESTING RAISING zcx_dh.
    METHODS parallel_all_one_reject FOR TESTING RAISING zcx_dh.
    METHODS return_goes_back_round FOR TESTING RAISING zcx_dh.
    METHODS return_after_rework_goes_back FOR TESTING RAISING zcx_dh.
    METHODS reject_ends_instance FOR TESTING RAISING zcx_dh.
    METHODS reject_edge_followed FOR TESTING RAISING zcx_dh.
    METHODS substitute_gets_task FOR TESTING RAISING zcx_dh.
    METHODS principal_decides_in_subst FOR TESTING RAISING zcx_dh.
    METHODS expired_subst_cannot_decide FOR TESTING RAISING zcx_dh.
    METHODS unassignable_goes_to_owner FOR TESTING RAISING zcx_dh.
    METHODS esign_logged_skipped FOR TESTING RAISING zcx_dh.
    METHODS open_instance_keeps_version FOR TESTING RAISING zcx_dh.
    METHODS no_matching_edge_cancels FOR TESTING RAISING zcx_dh.
    METHODS automatic_loop_stops FOR TESTING RAISING zcx_dh.
    METHODS note_required_for_reject FOR TESTING RAISING zcx_dh.
    METHODS decide_closed_task_fails FOR TESTING RAISING zcx_dh.
    METHODS not_assignee_fails FOR TESTING RAISING zcx_dh.
    METHODS forward_keeps_original FOR TESTING RAISING zcx_dh.
    METHODS second_start_fails_089 FOR TESTING RAISING zcx_dh.
    METHODS doctype_not_in_flow_076 FOR TESTING.
    METHODS unpublished_flow_075 FOR TESTING.
    METHODS escalate_notify_once FOR TESTING RAISING zcx_dh.
    METHODS escalate_delegate_to_manager FOR TESTING RAISING zcx_dh.
    METHODS escalate_auto_approve FOR TESTING RAISING zcx_dh.
    METHODS escalate_parallel_any_once FOR TESTING RAISING zcx_dh.
    METHODS remind_open_tasks FOR TESTING RAISING zcx_dh.
    METHODS auto_start_for_auto_type FOR TESTING RAISING zcx_dh.
    METHODS manual_type_not_started FOR TESTING RAISING zcx_dh.
    METHODS start_with_unsaved_doc FOR TESTING RAISING zcx_dh.
    METHODS check_decide_validates FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_engine IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_SUBST' )
      ( 'ZDH_DTYPE' ) ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_org = VALUE #( ( org_id = c_s1 kind = 'S' code = 'S1' manager = 'SECMGR' )
                      ( org_id = c_u1 parent_id = c_s1 kind = 'U' code = 'U1' manager = 'UNITMGR' )
                      ( org_id = c_u2 parent_id = c_s1 kind = 'U' code = 'U2' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_s1 org_id = c_s1 depth = 0 ) ( ancestor_id = c_u1 org_id = c_u1 depth = 0 )
                       ( ancestor_id = c_s1 org_id = c_u1 depth = 1 ) ( ancestor_id = c_u2 org_id = c_u2 depth = 0 )
                       ( ancestor_id = c_s1 org_id = c_u2 depth = 1 ) ).
    lt_role = VALUE #( ( uname = 'FINDIR' role_id = c_r5 org_id = c_s1 incl_sub = abap_true )
                       ( uname = 'MGR2' role_id = c_r5 org_id = c_u1 incl_sub = abap_false )
                       ( uname = 'CHECKER' role_id = c_r9 org_id = c_u1 incl_sub = abap_false ) ).
    lt_doc = VALUE #( ( doc_id = c_d1 doctype = 'ZFI_INV' title = 'Fatura 120 mn' org_id = c_u1 status = 'A' cur_ver = 1 )
                      ( doc_id = c_d2 doctype = 'ZFI_INV' title = 'Fatura 10 mn' org_id = c_u1 status = 'A' cur_ver = 1 )
                      ( doc_id = c_d3 doctype = 'ZFI_INV' title = 'Yöneticisiz birim' org_id = c_u2 status = 'A' cur_ver = 1 ) ).
    lt_idx = VALUE #( ( doc_id = c_d1 fieldname = 'WRBTR' value_n = 120000000 )
                      ( doc_id = c_d2 fieldname = 'WRBTR' value_n = 10000000 )
                      ( doc_id = c_d3 fieldname = 'WRBTR' value_n = 10000000 ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_role ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_idx ).
    mo_notify = NEW #( ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = mo_notify iv_now = c_now ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
  ENDMETHOD.

  METHOD wf01_json.
    rv = `{"steps":[{"id":"n1","kind":"start","name":"Belge yüklendi"},` &&
         `{"id":"n2","kind":"task","name":"İndeks kontrolü","assign":"user","user":"CHECKER","sla":8,"decisions":"A,B"},` &&
         `{"id":"n3","kind":"gateway","name":"Tutar > 50 mn UZS?"},` &&
         `{"id":"n4","kind":"task","name":"Birim müdürü onayı","assign":"unitmgr","sla":16,"decisions":"A,R,B"},` &&
         `{"id":"n5","kind":"parallel","name":"Müdür + finans direktörü","assign":"role",` &&
         `"role":"000000000000000000000000000000C5","rule":"all","sla":24,"decisions":"A,R"},` &&
         `{"id":"n6","kind":"esign","name":"E-imza","sla":8},` &&
         `{"id":"n7","kind":"sap","name":"SAP: faturayı kaydet"},` &&
         `{"id":"n8","kind":"end","name":"Arşivlendi"}],` &&
         `"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n3"},` &&
         `{"src":"n3","tgt":"n5","label":"Evet","cond":{"field":"WRBTR","op":"GT","low":"50000000"}},` &&
         `{"src":"n3","tgt":"n4","label":"Hayır"},{"src":"n4","tgt":"n6"},{"src":"n5","tgt":"n6"},` &&
         `{"src":"n6","tgt":"n7"},{"src":"n7","tgt":"n8"},{"src":"n4","tgt":"n2","label":"İade","ret":true}]}`.
  ENDMETHOD.

  METHOD put_flow.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( COND #( WHEN iv_json IS INITIAL THEN wf01_json( ) ELSE iv_json ) ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = iv_flow.
      <ls_step>-ver = iv_ver.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = iv_flow.
      <ls_edge>-ver = iv_ver.
    ENDLOOP.
    lt_wf = VALUE #( ( flow_id = iv_flow ver = iv_ver status = iv_status doctypes = iv_types owner = 'FLOWOWNER' ) ).
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
  ENDMETHOD.

  METHOD open_tasks.
    SELECT * FROM zdh_wf_task WHERE inst_id = @iv_inst AND status = 'O' ORDER BY assignee INTO TABLE @rt.
  ENDMETHOD.

  METHOD only_task.
    DATA(lt_open) = open_tasks( iv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_open ) exp = 1 msg = 'tek açık görev bekleniyor' ).
    rs = lt_open[ 1 ].
  ENDMETHOD.

  METHOD inst.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @rs.
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD to_parallel.
    put_flow( ).
    rv_inst = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( rv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
  ENDMETHOD.

  METHOD linear_flow_completes.
    put_flow( iv_flow = 'L1' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"b","kind":"task","assign":"user","user":"CHECKER","sla":8},` &&
      `{"id":"c","kind":"end"}],"edges":[{"src":"a","tgt":"b"},{"src":"b","tgt":"c"}]}` ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'L1' iv_user = 'UPLOADER' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-assignee exp = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-due_at exp = CONV timestampl( '20261209160000' ) ).
    cl_abap_unit_assert=>assert_table_contains( line = `OPEN CHECKER` table = mo_notify->mt_events ).
    zcl_dh_wf_engine=>decide( iv_task = ls_task-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
    cl_abap_unit_assert=>assert_initial( open_tasks( lv_inst ) ).
  ENDMETHOD.

  METHOD gateway_yes_branch.
    DATA(lv_inst) = to_parallel( ).
    DATA(lt_open) = open_tasks( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_open ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_open[ 1 ]-assignee exp = 'FINDIR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_open[ 2 ]-assignee exp = 'MGR2' ).
    cl_abap_unit_assert=>assert_equals( act = lt_open[ 1 ]-step_id exp = 'n5' ).
  ENDMETHOD.

  METHOD gateway_no_branch.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-step_id exp = 'n4' ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-assignee exp = 'UNITMGR' ).
  ENDMETHOD.

  METHOD parallel_all_needs_both.
    DATA(lv_inst) = to_parallel( ).
    DATA(lt_open) = open_tasks( lv_inst ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 1 ]-task_id iv_decision = 'A' iv_user = 'FINDIR' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-assignee exp = 'MGR2' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 2 ]-task_id iv_decision = 'A' iv_user = 'MGR2' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.

  METHOD parallel_any_cancels_others.
    put_flow( iv_json = replace( val = wf01_json( ) sub = `"rule":"all"` with = `"rule":"any"` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    DATA(lt_open) = open_tasks( lv_inst ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 2 ]-task_id iv_decision = 'A' iv_user = 'MGR2' ).
    SELECT SINGLE status FROM zdh_wf_task WHERE task_id = @lt_open[ 1 ]-task_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'C' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.

  METHOD parallel_majority.
    DATA lt_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_role = VALUE #( ( uname = 'THIRD' role_id = c_r5 org_id = c_u1 ) ).
    go_env->insert_test_data( lt_role ).
    put_flow( iv_json = replace( val = wf01_json( ) sub = `"rule":"all"` with = `"rule":"maj"` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    DATA(lt_open) = open_tasks( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_open ) exp = 3 ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 1 ]-task_id iv_decision = 'A' iv_user = 'FINDIR' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' msg = '1/3 yetmez' ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 2 ]-task_id iv_decision = 'A' iv_user = 'MGR2' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = '2/3 çoğunluk' ).
  ENDMETHOD.

  METHOD parallel_all_one_reject.
    DATA(lv_inst) = to_parallel( ).
    DATA(lt_open) = open_tasks( lv_inst ).
    zcl_dh_wf_engine=>decide( iv_task = lt_open[ 1 ]-task_id iv_decision = 'R' iv_note = `Tutar hatalı`
                              iv_user = 'FINDIR' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'J' ).
    cl_abap_unit_assert=>assert_initial( open_tasks( lv_inst ) ).
  ENDMETHOD.

  METHOD return_goes_back_round.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Satıcı eksik`
                              iv_user = 'UNITMGR' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-step_id exp = 'n2' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-round exp = 2 ).
  ENDMETHOD.

  METHOD return_after_rework_goes_back.
    " t1 -> t2 -> t3; t3 iade kenarıyla t2'ye döner. t2 iade ederse t1'e gitmeli, t3'e değil (son karar t3'te olsa da).
    put_flow( iv_flow = 'RW' iv_ver = 1 iv_json =
      `{"steps":[{"id":"s","kind":"start"},` &&
      `{"id":"t1","kind":"task","assign":"user","user":"CHECKER","decisions":"A"},` &&
      `{"id":"t2","kind":"task","assign":"user","user":"UNITMGR","decisions":"A,B"},` &&
      `{"id":"t3","kind":"task","assign":"user","user":"FINDIR","decisions":"A,B"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"s","tgt":"t1"},{"src":"t1","tgt":"t2"},{"src":"t2","tgt":"t3"},{"src":"t3","tgt":"e"},` &&
      `{"src":"t3","tgt":"t2","ret":true}]}` ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'RW' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'UNITMGR' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Eksik`
                              iv_user = 'FINDIR' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 't2' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Kaynak eksik`
                              iv_user = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 't1' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-round exp = 3 ).
  ENDMETHOD.

  METHOD reject_ends_instance.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'R' iv_note = `Ret`
                              iv_user = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'J' ).
    cl_abap_unit_assert=>assert_not_initial( inst( lv_inst )-ended_at ).
  ENDMETHOD.

  METHOD reject_edge_followed.
    put_flow( iv_json = replace( val = wf01_json( ) sub = `{"src":"n4","tgt":"n6"}`
                                 with = `{"src":"n4","tgt":"n8","label":"Red","cond":{"field":"DECISION","op":"EQ","low":"R"}},{"src":"n4","tgt":"n6"}` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'R' iv_note = `Ret`
                              iv_user = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'red kenarıyla bitişe gitti' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND step_id = 'n6' INTO @DATA(lv_esign).
    cl_abap_unit_assert=>assert_equals( act = lv_esign exp = 0 ).
  ENDMETHOD.

  METHOD substitute_gets_task.
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_subst = VALUE #( ( uname = 'CHECKER' date_from = '20261201' date_to = '20261231' subst = 'SUBCHK' ) ).
    go_env->insert_test_data( lt_subst ).
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-assignee exp = 'CHECKER' msg = 'görev asıl kişide kalır' ).
    zcl_dh_wf_engine=>decide( iv_task = ls_task-task_id iv_decision = 'A' iv_user = 'SUBCHK' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'n4' ).
  ENDMETHOD.

  METHOD principal_decides_in_subst.
    " Vekâlet sürerken asıl kişi de görevi görür ve karar verebilir (Review Focus 1).
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_subst = VALUE #( ( uname = 'CHECKER' date_from = '20261201' date_to = '20261231' subst = 'SUBCHK' ) ).
    go_env->insert_test_data( lt_subst ).
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'n4' ).
  ENDMETHOD.

  METHOD expired_subst_cannot_decide.
    " Görev vekâlet içinde açıldı; süre bitince vekil karar veremez, asıl kişi verir.
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_subst = VALUE #( ( uname = 'CHECKER' date_from = '20261201' date_to = '20261209' subst = 'SUBCHK' ) ).
    go_env->insert_test_data( lt_subst ).
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    DATA(lv_task) = only_task( lv_inst )-task_id.
    zcl_dh_wf_engine=>set_test_seams( io_notify = mo_notify iv_now = '20261211080000' ).
    TRY.
        zcl_dh_wf_engine=>decide( iv_task = lv_task iv_decision = 'A' iv_user = 'SUBCHK' ).
        cl_abap_unit_assert=>fail( 'süresi geçmiş vekil karar verdi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '074' ).
    ENDTRY.
    zcl_dh_wf_engine=>decide( iv_task = lv_task iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'n4' ).
  ENDMETHOD.

  METHOD unassignable_goes_to_owner.
    " D3'ün biriminin yöneticisi yok; n4 (unitmgr) akış sahibine düşer ve geçmişe yazılır.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d3 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-assignee exp = 'FLOWOWNER' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ASSIGN' AND step_id = 'n4'
      AND detail LIKE '%UNASSIGNED%' INTO @DATA(lv_logged).
    cl_abap_unit_assert=>assert_equals( act = lv_logged exp = 1 ).
  ENDMETHOD.

  METHOD esign_logged_skipped.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'UNITMGR' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SKIP' AND step_id IN ('n6', 'n7')
      INTO @DATA(lv_skipped).
    cl_abap_unit_assert=>assert_equals( act = lv_skipped exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.

  METHOD open_instance_keeps_version.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    " v4 yayınlandı: n2'den doğrudan bitişe. Açık örnek v3 ile sürer.
    UPDATE zdh_wf SET status = 'O' WHERE flow_id = 'WF01' AND ver = 3.
    put_flow( iv_ver = 4 iv_json =
      `{"steps":[{"id":"n1","kind":"start"},{"id":"n2","kind":"task","assign":"user","user":"CHECKER"},` &&
      `{"id":"n8","kind":"end"}],"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n8"}]}` ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-ver exp = 3 ).
    DATA(lt_open) = open_tasks( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lt_open[ 1 ]-step_id exp = 'n5' ).
  ENDMETHOD.

  METHOD no_matching_edge_cancels.
    put_flow( iv_flow = 'G1' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"g","kind":"gateway"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"g"},{"src":"g","tgt":"e","cond":{"field":"WRBTR","op":"GT","low":"999999999"}}]}` ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'G1' iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_errors).
    cl_abap_unit_assert=>assert_equals( act = lv_errors exp = 1 ).
  ENDMETHOD.

  METHOD automatic_loop_stops.
    put_flow( iv_flow = 'LOOP' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"g1","kind":"gateway"},{"id":"g2","kind":"gateway"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"g1"},{"src":"g1","tgt":"g2"},{"src":"g2","tgt":"g1"}]}` ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'LOOP' iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_char_cp( act = lv_detail exp = '*078*' ).
  ENDMETHOD.

  METHOD note_required_for_reject.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    TRY.
        zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'B' iv_user = 'CHECKER' ).
        cl_abap_unit_assert=>fail( 'açıklamasız iade kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '072' ).
    ENDTRY.
  ENDMETHOD.

  METHOD decide_closed_task_fails.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    DATA(lv_task) = only_task( lv_inst )-task_id.
    zcl_dh_wf_engine=>decide( iv_task = lv_task iv_decision = 'A' iv_user = 'CHECKER' ).
    TRY.
        zcl_dh_wf_engine=>decide( iv_task = lv_task iv_decision = 'A' iv_user = 'CHECKER' ).
        cl_abap_unit_assert=>fail( 'ikinci karar kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '073' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'n4' msg = 'bir kez ilerledi' ).
  ENDMETHOD.

  METHOD not_assignee_fails.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    TRY.
        zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'OTHER' ).
        cl_abap_unit_assert=>fail( 'başkasının kararı kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '074' ).
    ENDTRY.
  ENDMETHOD.

  METHOD forward_keeps_original.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    DATA(ls_old) = only_task( lv_inst ).
    zcl_dh_wf_engine=>forward( iv_task = ls_old-task_id iv_to = 'NEWUSER' iv_user = 'CHECKER' ).
    DATA(ls_new) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-assignee exp = 'NEWUSER' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-orig_assignee exp = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-due_at exp = ls_old-due_at ).
    SELECT SINGLE decision FROM zdh_wf_task WHERE task_id = @ls_old-task_id INTO @DATA(lv_decision).
    cl_abap_unit_assert=>assert_equals( act = lv_decision exp = 'F' ).
    TRY.
        zcl_dh_wf_engine=>check_forward( iv_task = ls_new-task_id iv_to = 'NEWUSER' iv_user = 'NEWUSER' ).
        cl_abap_unit_assert=>fail( 'kendine devir kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '011' ).
    ENDTRY.
  ENDMETHOD.

  METHOD second_start_fails_089.
    put_flow( ).
    zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    TRY.
        zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
        cl_abap_unit_assert=>fail( 'ikinci başlatma kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '089' ).
    ENDTRY.
  ENDMETHOD.

  METHOD doctype_not_in_flow_076.
    put_flow( iv_types = 'ZHR_PER' ).
    TRY.
        zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
        cl_abap_unit_assert=>fail( 'bağlı olmayan tür başlatıldı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '076' ).
    ENDTRY.
  ENDMETHOD.

  METHOD unpublished_flow_075.
    put_flow( iv_status = 'D' ).
    TRY.
        zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
        cl_abap_unit_assert=>fail( 'taslak akış başlatıldı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '075' ).
    ENDTRY.
  ENDMETHOD.
  METHOD escalate_notify_once.
    " n2 8 saat SLA: 08:00 açıldı, 16:00 son. 17:00'de CHECKER'ın birim yöneticisine bir kez bildirilir.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_engine=>escalate( CONV #( '20261209150000' ) ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_engine=>escalate( CONV #( '20261209170000' ) ) exp = 1 ).
    cl_abap_unit_assert=>assert_table_contains( line = `LATE UNITMGR` table = mo_notify->mt_events ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_engine=>escalate( CONV #( '20261209180000' ) ) exp = 0 ).
    cl_abap_unit_assert=>assert_true( only_task( lv_inst )-escalated ).
  ENDMETHOD.

  METHOD escalate_delegate_to_manager.
    put_flow( iv_json = replace( val = wf01_json( ) sub = `"sla":8,"decisions":"A,B"` with = `"sla":8,"slaAct":"d","decisions":"A,B"` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>escalate( CONV #( '20261209170000' ) ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-assignee exp = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-step_id exp = 'n2' ).
    cl_abap_unit_assert=>assert_table_contains( line = `OPEN UNITMGR` table = mo_notify->mt_events ).
  ENDMETHOD.

  METHOD escalate_auto_approve.
    put_flow( iv_json = replace( val = wf01_json( ) sub = `"sla":8,"decisions":"A,B"` with = `"sla":8,"slaAct":"a","decisions":"A,B"` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>escalate( CONV #( '20261209170000' ) ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'n4' ).
    SELECT SINGLE decision FROM zdh_wf_task WHERE inst_id = @lv_inst AND step_id = 'n2' INTO @DATA(lv_decision).
    cl_abap_unit_assert=>assert_equals( act = lv_decision exp = 'A' ).
  ENDMETHOD.

  METHOD escalate_parallel_any_once.
    " İki kardeş görev de gecikmiş, adım "herhangi biri" + otomatik onay: ilk onay kardeşi iptal eder (C);
    " iş eski satırı geri yazıp onu yeniden açmamalı ve adımı ikinci kez ilerletmemeli (M2 incelemesi #2).
    put_flow( iv_json = replace( val = wf01_json( ) sub = `"rule":"all","sla":24,"decisions":"A,R"`
                                 with = `"rule":"any","sla":24,"slaAct":"a","decisions":"A,R"` ) ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = lines( open_tasks( lv_inst ) ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_engine=>escalate( CONV #( '20261211000000' ) ) exp = 1 ).
    SELECT COUNT(*) FROM zdh_wf_task WHERE inst_id = @lv_inst AND step_id = 'n5' AND decision = 'A' INTO @DATA(lv_ok).
    cl_abap_unit_assert=>assert_equals( act = lv_ok exp = 1 msg = 'yalnız bir otomatik onay' ).
    SELECT COUNT(*) FROM zdh_wf_task WHERE inst_id = @lv_inst AND step_id = 'n5' AND status = 'C' INTO @DATA(lv_cancel).
    cl_abap_unit_assert=>assert_equals( act = lv_cancel exp = 1 msg = 'kardeş iptal kalır' ).
    cl_abap_unit_assert=>assert_initial( open_tasks( lv_inst ) ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND step_id = 'n6' INTO @DATA(lv_next).
    cl_abap_unit_assert=>assert_equals( act = lv_next exp = 1 msg = 'sonraki adıma bir kez geçildi' ).
  ENDMETHOD.

  METHOD remind_open_tasks.
    DATA(lv_inst) = to_parallel( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_engine=>remind( iv_inst = lv_inst iv_user = 'FLOWOWNER' ) exp = 2 ).
    cl_abap_unit_assert=>assert_table_contains( line = `REMIND FINDIR` table = mo_notify->mt_events ).
    cl_abap_unit_assert=>assert_table_contains( line = `REMIND MGR2` table = mo_notify->mt_events ).
  ENDMETHOD.
  METHOD auto_start_for_auto_type.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZFI_INV' wf_id = 'WF01' wf_start = 'A' ) ).
    go_env->insert_test_data( lt_type ).
    put_flow( ).
    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @c_d2 INTO @DATA(ls_doc).
    DATA(lv_inst) = zcl_dh_wf_engine=>auto_start( is_doc = ls_doc iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_not_initial( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-assignee exp = 'CHECKER' ).
  ENDMETHOD.

  METHOD manual_type_not_started.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZFI_INV' wf_id = 'WF01' wf_start = 'M' ) ).
    go_env->insert_test_data( lt_type ).
    put_flow( ).
    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @c_d2 INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_engine=>auto_start( is_doc = ls_doc iv_user = 'UPLOADER' ) ).
    SELECT COUNT(*) FROM zdh_wf_inst INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.

  METHOD start_with_unsaved_doc.
    " Belge kaydı aynı LUW'da henüz tabloda değil: belge ve indeks değerleri çağırandan gelir;
    " başlangıçtan hemen sonraki koşul bu değerlerle değerlendirilir.
    put_flow( iv_flow = 'G2' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"g","kind":"gateway"},` &&
      `{"id":"big","kind":"task","assign":"user","user":"FINDIR"},{"id":"small","kind":"task","assign":"user","user":"CHECKER"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"g"},` &&
      `{"src":"g","tgt":"big","cond":{"field":"WRBTR","op":"GT","low":"50000000"}},{"src":"g","tgt":"small"},` &&
      `{"src":"big","tgt":"e"},{"src":"small","tgt":"e"}]}` ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start(
      iv_doc   = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF1'
      iv_flow  = 'G2'
      iv_user  = 'UPLOADER'
      is_doc   = VALUE #( doc_id = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF1' doctype = 'ZFI_INV' org_id = c_u1 )
      it_index = VALUE #( ( doc_id = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF1' fieldname = 'WRBTR' value_n = 120000000 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-step_id exp = 'big' msg = 'verilen indeksle koşul' ).
  ENDMETHOD.

  METHOD check_decide_validates.
    put_flow( ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF01' iv_user = 'UPLOADER' ).
    DATA(lv_task) = only_task( lv_inst )-task_id.
    TRY.
        zcl_dh_wf_engine=>check_decide( iv_task = lv_task iv_decision = 'R' iv_user = 'CHECKER' ).
        cl_abap_unit_assert=>fail( 'açıklamasız red' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '072' ).
    ENDTRY.
    zcl_dh_wf_engine=>check_decide( iv_task = lv_task iv_decision = 'A' iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-status exp = 'O' msg = 'denetim yazmaz' ).
  ENDMETHOD.
ENDCLASS.
