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
    "! WF02 (prototip "Sözleşme onayı", kısaltılmış): s2 inceleme, s4 PENDING_CHANGES geçidi, s7 nihai.
    METHODS wf02_json RETURNING VALUE(rv) TYPE string.
    "! c_d2'nin güncel sürümü: iv_pending > 0 ise o kadar izlenen ekleme taşıyan DOCX.
    METHODS put_docx IMPORTING iv_pending TYPE i.
    METHODS gateway_pending_returns FOR TESTING RAISING zcx_dh.
    METHODS gateway_no_pending_approval FOR TESTING RAISING zcx_dh.
    METHODS round_while_editing_128 FOR TESTING RAISING zcx_dh.
    METHODS final_with_pending_fails_132 FOR TESTING RAISING zcx_dh.
    METHODS final_without_pending_waits FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_engine IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_SUBST' )
      ( 'ZDH_DTYPE' ) ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' )
      ( 'ZDH_DOC_VER' ) ( 'ZDH_OO_SESS' ) ( 'ZDH_FINAL_REQ' ) ( 'ZDH_WF_VARDEF' ) ( 'ZDH_WF_VAR' ) ( 'ZDH_WF_QUEUE' ) ) ).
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
    SELECT SINGLE status FROM zdh_wf_task WHERE task_id = @( lt_open[ 1 ]-task_id ) INTO @DATA(lv_status).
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

  METHOD wf02_json.
    rv = `{"steps":[{"id":"s1","kind":"start","name":"Sözleşme taslağı yüklendi"},` &&
         `{"id":"s2","kind":"review","name":"Hukuk incelemesi","assign":"user","user":"CHECKER","sla":24,"decisions":"A"},` &&
         `{"id":"s4","kind":"gateway","name":"Açık değişiklik var mı?"},` &&
         `{"id":"s5","kind":"task","name":"Hukuk müdürü onayı","assign":"user","user":"MGR2","sla":24,"decisions":"A,R"},` &&
         `{"id":"s7","kind":"final","name":"Nihai sürüm"},` &&
         `{"id":"s8","kind":"end","name":"Kabinete dosyalandı"}],` &&
         `"edges":[{"src":"s1","tgt":"s2"},{"src":"s2","tgt":"s4"},` &&
         `{"src":"s4","tgt":"s2","label":"Evet: yeni tur","ret":true,"cond":{"field":"PENDING_CHANGES","op":"GT","low":"0"}},` &&
         `{"src":"s4","tgt":"s5","label":"Hayır"},{"src":"s5","tgt":"s7"},{"src":"s7","tgt":"s8"}]}`.
  ENDMETHOD.

  METHOD put_docx.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA(lv_body) = `<w:p><w:r><w:t>Taraflar gizliliğe uyar.</w:t></w:r>`.
    DO iv_pending TIMES.
      lv_body = lv_body && |<w:ins w:id="{ sy-index }" w:author="Zeynep Koç"><w:r><w:t> ek { sy-index }</w:t></w:r></w:ins>|.
    ENDDO.
    lv_body = lv_body && `</w:p>`.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->add( name    = `word/document.xml`
                 content = cl_abap_codepage=>convert_to(
                   `<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>` &&
                   lv_body && `</w:body></w:document>` ) ).
    lt_ver = VALUE #( ( doc_id = c_d2 ver_no = 1 file_name = 'sozlesme.docx' ver_label = 'v0.1' is_interim = abap_true
                        content = lo_zip->save( ) ) ).
    go_env->insert_test_data( lt_ver ).
  ENDMETHOD.

  METHOD gateway_pending_returns.
    put_flow( iv_flow = 'WF02' iv_ver = 2 iv_json = wf02_json( ) ).
    put_docx( 1 ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF02' iv_user = 'UPLOADER' ).
    DATA(lv_round) = inst( lv_inst )-round.
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-step_id exp = 's2' msg = 'açık değişiklik: yeni tur' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-round exp = lv_round + 1 ).
  ENDMETHOD.

  METHOD gateway_no_pending_approval.
    put_flow( iv_flow = 'WF02' iv_ver = 2 iv_json = wf02_json( ) ).
    put_docx( 0 ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF02' iv_user = 'UPLOADER' ).
    DATA(lv_round) = inst( lv_inst )-round.
    zcl_dh_wf_engine=>decide( iv_task = only_task( lv_inst )-task_id iv_decision = 'A' iv_user = 'CHECKER' ).
    DATA(ls_task) = only_task( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-step_id exp = 's5' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-round exp = lv_round ).
  ENDMETHOD.

  METHOD round_while_editing_128.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    put_flow( iv_flow = 'WF02' iv_ver = 2 iv_json = wf02_json( ) ).
    put_docx( 0 ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'WF02' iv_user = 'UPLOADER' ).
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000E1' doc_id = c_d2 ver_no = 1 uname = 'CHECKER'
                         edit_mode = 'T' status = 'O' expires_at = '20261209100000' ) ).
    go_env->insert_test_data( lt_sess ).
    DATA(lv_task) = only_task( lv_inst )-task_id.
    TRY.
        zcl_dh_wf_engine=>decide( iv_task = lv_task iv_decision = 'A' iv_user = 'CHECKER' ).
        cl_abap_unit_assert=>fail( 'açık düzenleyici oturumunda tur tamamlanmamalı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '128' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = only_task( lv_inst )-task_id exp = lv_task ).
  ENDMETHOD.

  METHOD final_with_pending_fails_132.
    put_flow( iv_flow = 'F1' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"f","kind":"final"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"f"},{"src":"f","tgt":"e"}]}` ).
    put_docx( 2 ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'F1' iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_char_cp( act = lv_detail exp = '132 *2*' ).
    SELECT COUNT(*) FROM zdh_final_req WHERE inst_id = @lv_inst INTO @DATA(lv_req).
    cl_abap_unit_assert=>assert_equals( act = lv_req exp = 0 ).
  ENDMETHOD.

  METHOD final_without_pending_waits.
    put_flow( iv_flow = 'F1' iv_ver = 1 iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"f","kind":"final"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"f"},{"src":"f","tgt":"e"}]}` ).
    put_docx( 0 ).
    DATA(lv_inst) = zcl_dh_wf_engine=>start( iv_doc = c_d2 iv_flow = 'F1' iv_user = 'UPLOADER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' msg = 'nihai adım işi bekler' ).
    SELECT SINGLE * FROM zdh_final_req WHERE inst_id = @lv_inst INTO @DATA(ls_req).
    cl_abap_unit_assert=>assert_equals( act = ls_req-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = ls_req-step_id exp = 'f' ).
    cl_abap_unit_assert=>assert_equals( act = ls_req-doc_id exp = c_d2 ).
    zcl_dh_wf_engine=>resume( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.
ENDCLASS.

"! Değişkenler, ifadeli kenarlar, atama adımı ve sistem adımı kuyruğu (SAP/kod adımları).
CLASS ltcl_engine_sys DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_u1  TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_d1  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_now TYPE timestampl VALUE '20261218080000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Grafik JSON'u (vars dahil) yayında sürüm olarak yazar.
    METHODS put_flow
      IMPORTING iv_flow TYPE zdh_wf_id
                iv_json TYPE string.
    "! start → sap(BAPI_X, ayarlar iv_settings) → [hata kenarı → fix (CHECKER)] → end.
    METHODS sap_json
      IMPORTING iv_settings TYPE string
      RETURNING VALUE(rv)   TYPE string.
    METHODS start
      IMPORTING iv_flow        TYPE zdh_wf_id
      RETURNING VALUE(rv_inst) TYPE zdh_uuid
      RAISING   zcx_dh.
    METHODS inst
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_inst.
    METHODS queue
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE zcl_dh_wf_engine=>tt_queue.
    METHODS open_task
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_task.
    "! İşleyici gibi: W satırını R'ye çeker, sonucu resume_system_step'e verir, başarıda satırı D yapar.
    METHODS run_queued
      IMPORTING iv_inst  TYPE zdh_uuid
                iv_ok    TYPE abap_bool DEFAULT abap_true
                iv_error TYPE string OPTIONAL
      RAISING   zcx_dh.
    METHODS flow_r_json
      IMPORTING iv_settings TYPE string
      RETURNING VALUE(rv)   TYPE string.
    METHODS assign_sets_vars_and_proceeds FOR TESTING RAISING zcx_dh.
    METHODS expr_edge_routes_else FOR TESTING RAISING zcx_dh.
    METHODS expr_error_logged_false FOR TESTING RAISING zcx_dh.
    METHODS assign_error_fails FOR TESTING RAISING zcx_dh.
    METHODS sap_step_queues_and_waits FOR TESTING RAISING zcx_dh.
    METHODS sap_without_func_skips FOR TESTING RAISING zcx_dh.
    METHODS resume_ok_proceeds FOR TESTING RAISING zcx_dh.
    METHODS resume_fail_branch FOR TESTING RAISING zcx_dh.
    METHODS resume_fail_stop FOR TESTING RAISING zcx_dh.
    METHODS resume_fail_wait FOR TESTING RAISING zcx_dh.
    METHODS round_back_skips_done_step FOR TESTING RAISING zcx_dh.
    METHODS round_back_rerun_requeues FOR TESTING RAISING zcx_dh.
    METHODS round_back_old_row_no_block FOR TESTING RAISING zcx_dh.
    METHODS resume_twice_190 FOR TESTING RAISING zcx_dh.
    METHODS resume_not_queued_190 FOR TESTING RAISING zcx_dh.
    METHODS reject_needs_doc_decision FOR TESTING RAISING zcx_dh.
    METHODS legacy_onerror_mapping FOR TESTING.
    METHODS settings_sys_reads_maps FOR TESTING.
    METHODS retry_resets_attempts FOR TESTING RAISING zcx_dh.
    METHODS retry_abandoned_row FOR TESTING RAISING zcx_dh.
    METHODS retry_after_branch_190 FOR TESTING RAISING zcx_dh.
    METHODS retry_without_error_190 FOR TESTING RAISING zcx_dh.
    METHODS skip_requires_reason FOR TESTING RAISING zcx_dh.
    METHODS skip_proceeds_normal_edge FOR TESTING RAISING zcx_dh.
    METHODS assign_value_error_no_value FOR TESTING RAISING zcx_dh.
    METHODS loop_back_same_round_skips FOR TESTING RAISING zcx_dh.
    METHODS loop_back_same_round_rerun FOR TESTING RAISING zcx_dh.
    METHODS resume_stop_not_rewrapped FOR TESTING RAISING zcx_dh.
    "! start → s (sap, ayarlar) → as (SAYAC + 1) → g: SAYAC < 2 ise s'ye (aynı tur) geri, değilse → e.
    METHODS loop_json
      IMPORTING iv_settings TYPE string
      RETURNING VALUE(rv)   TYPE string.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    "! Örneğin ilk kuyruk satırı.
    METHODS qrow
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_queue.
ENDCLASS.

CLASS ltcl_engine_sys IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_DOC_OBJ' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' )
      ( 'ZDH_SUBST' ) ( 'ZDH_DTYPE' ) ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_VARDEF' )
      ( 'ZDH_WF_INST' ) ( 'ZDH_WF_VAR' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' ) ( 'ZDH_WF_QUEUE' )
      ( 'ZDH_DOC_VER' ) ( 'ZDH_OO_SESS' ) ( 'ZDH_FINAL_REQ' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_org = VALUE #( ( org_id = c_u1 kind = 'U' code = 'U1' manager = 'UNITMGR' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_u1 org_id = c_u1 depth = 0 ) ).
    lt_doc = VALUE #( ( doc_id = c_d1 doctype = 'ZFI_INV' title = 'Fatura' org_id = c_u1 status = 'A' cur_ver = 1 ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_doc ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_notify( ) iv_now = c_now ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
  ENDMETHOD.

  METHOD put_flow.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA lt_def TYPE STANDARD TABLE OF zdh_wf_vardef WITH EMPTY KEY.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( iv_json ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = iv_flow.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = iv_flow.
      <ls_edge>-ver = 1.
    ENDLOOP.
    lt_def = VALUE #( FOR v IN ls_graph-vars ( flow_id = iv_flow ver = 1 name = v-name vtype = v-vtype init = v-init ) ).
    lt_wf = VALUE #( ( flow_id = iv_flow ver = 1 status = 'P' owner = 'FLOWOWNER' ) ).
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
    IF lt_def IS NOT INITIAL.
      go_env->insert_test_data( lt_def ).
    ENDIF.
  ENDMETHOD.

  METHOD sap_json.
    " Hata kenarı SEQ'te önce gelir: normal seçimde atlandığı da sınanır.
    rv = `{"steps":[{"id":"a","kind":"start"},` &&
         |\{"id":"s","kind":"sap","settings":"{ escape( val = iv_settings format = cl_abap_format=>e_json_string ) }"\},| &&
         `{"id":"fix","kind":"task","assign":"user","user":"CHECKER","decisions":"A,B"},{"id":"e","kind":"end"}],` &&
         `"edges":[{"src":"a","tgt":"s"},{"src":"s","tgt":"fix","label":"Hata","err":true},{"src":"s","tgt":"e"},` &&
         `{"src":"fix","tgt":"e"}]}`.
  ENDMETHOD.

  METHOD start.
    rv_inst = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = iv_flow iv_user = 'UPLOADER' ).
  ENDMETHOD.

  METHOD inst.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @rs.
  ENDMETHOD.

  METHOD queue.
    SELECT * FROM zdh_wf_queue WHERE inst_id = @iv_inst ORDER BY round, created_at INTO TABLE @rt.
  ENDMETHOD.

  METHOD open_task.
    SELECT SINGLE * FROM zdh_wf_task WHERE inst_id = @iv_inst AND status = 'O' INTO @rs.
  ENDMETHOD.

  METHOD run_queued.
    SELECT SINGLE step_id FROM zdh_wf_queue WHERE inst_id = @iv_inst AND status = 'W' INTO @DATA(lv_step).
    UPDATE zdh_wf_queue SET status = 'R' WHERE inst_id = @iv_inst AND status = 'W'.
    zcl_dh_wf_engine=>resume_system_step( iv_inst = iv_inst iv_step = lv_step iv_ok = iv_ok iv_error = iv_error ).
    DATA(lv_status) = COND zdh_wf_qstatus( WHEN iv_ok = abap_true THEN 'D' ELSE 'E' ).
    UPDATE zdh_wf_queue SET status = @lv_status
      WHERE inst_id = @iv_inst AND status = 'R'.
  ENDMETHOD.

  METHOD flow_r_json.
    " start → sap → ok (CHECKER) → end; ok iade ederse sap adımına yeni turda dönülür.
    rv = `{"steps":[{"id":"a","kind":"start"},` &&
         |\{"id":"s","kind":"sap","settings":"{ escape( val = iv_settings format = cl_abap_format=>e_json_string ) }"\},| &&
         `{"id":"ok","kind":"task","assign":"user","user":"CHECKER","decisions":"A,B"},{"id":"e","kind":"end"}],` &&
         `"edges":[{"src":"a","tgt":"s"},{"src":"s","tgt":"ok"},{"src":"ok","tgt":"e"},` &&
         `{"src":"ok","tgt":"s","ret":true}]}`.
  ENDMETHOD.

  METHOD assign_sets_vars_and_proceeds.
    DATA lt_detail TYPE string_table.
    put_flow( iv_flow = 'V1' iv_json =
      `{"steps":[{"id":"a","kind":"start"},` &&
      `{"id":"as","kind":"assign","settings":"{\"lines\":[\"TUTAR = 5 * 2\",\"ACIK = TUTAR > 3\"]}"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"as"},{"src":"as","tgt":"e"}],` &&
      `"vars":[{"name":"TUTAR","type":"N","init":"0"},{"name":"ACIK","type":"B"}]}` ).
    DATA(lv_inst) = start( 'V1' ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'TUTAR' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `10` ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'ACIK' INTO @lv_value.
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `TRUE` ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
    " Günlükte yalnız ad: değer yazılmaz.
    SELECT detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'VARSET' ORDER BY log_no
      INTO TABLE @lt_detail.
    cl_abap_unit_assert=>assert_equals( act = lt_detail exp = VALUE string_table( ( `TUTAR` ) ( `ACIK` ) ) ).
  ENDMETHOD.

  METHOD expr_edge_routes_else.
    put_flow( iv_flow = 'V2' iv_json =
      `{"steps":[{"id":"a","kind":"start"},` &&
      `{"id":"as","kind":"assign","settings":"{\"lines\":[\"TUTAR = 5 * 2\"]}"},{"id":"g","kind":"gateway"},` &&
      `{"id":"big","kind":"task","assign":"user","user":"CHECKER"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"as"},{"src":"as","tgt":"g"},` &&
      `{"src":"g","tgt":"big","cond":{"expr":"TUTAR > 100"}},{"src":"g","tgt":"e","label":"Değilse"},` &&
      `{"src":"big","tgt":"e"}],"vars":[{"name":"TUTAR","type":"N","init":"0"}]}` ).
    DATA(lv_inst) = start( 'V2' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'TUTAR=10: Değilse kenarı' ).
    cl_abap_unit_assert=>assert_initial( open_task( lv_inst ) ).
  ENDMETHOD.

  METHOD expr_error_logged_false.
    " Sıfıra bölme: koşul yanlış sayılır, ERROR loglanır, akış koşulsuz kenardan sürer.
    put_flow( iv_flow = 'V3' iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"g","kind":"gateway"},` &&
      `{"id":"big","kind":"task","assign":"user","user":"CHECKER"},{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"g"},{"src":"g","tgt":"big","cond":{"expr":"TUTAR / 0 > 1"}},{"src":"g","tgt":"e"},` &&
      `{"src":"big","tgt":"e"}],"vars":[{"name":"TUTAR","type":"N","init":"5"}]}` ).
    DATA(lv_inst) = start( 'V3' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' AND step_id = 'g'
      INTO @DATA(lv_errors).
    cl_abap_unit_assert=>assert_equals( act = lv_errors exp = 1 ).
  ENDMETHOD.

  METHOD assign_error_fails.
    put_flow( iv_flow = 'V4' iv_json =
      `{"steps":[{"id":"a","kind":"start"},` &&
      `{"id":"as","kind":"assign","settings":"{\"lines\":[\"YOK = 1\"]}"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"as"},{"src":"as","tgt":"e"}],` &&
      `"vars":[{"name":"TUTAR","type":"N"}]}` ).
    DATA(lv_inst) = start( 'V4' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' msg = 'bilinmeyen değişken' ).
    SELECT SINGLE step_id FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_step).
    cl_abap_unit_assert=>assert_equals( act = lv_step exp = 'as' ).
  ENDMETHOD.

  METHOD sap_step_queues_and_waits.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-step_id exp = 's' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-kind exp = 'sap' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-round exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-next_at exp = c_now ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    cl_abap_unit_assert=>assert_initial( open_task( lv_inst ) ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSQUEUE' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_equals( act = lv_detail exp = `BAPI_X` ).
  ENDMETHOD.

  METHOD sap_without_func_skips.
    put_flow( iv_flow = 'S0' iv_json = sap_json( `{"op":"inv","onError":"s"}` ) ).
    DATA(lv_inst) = start( 'S0' ).
    cl_abap_unit_assert=>assert_initial( queue( lv_inst ) ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.

  METHOD resume_ok_proceeds.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X","onError":"branch"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    run_queued( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'hata kenarı atlanır' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSOK' INTO @DATA(lv_ok).
    cl_abap_unit_assert=>assert_equals( act = lv_ok exp = 1 ).
  ENDMETHOD.

  METHOD resume_fail_branch.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X","onError":"branch"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 123` ).
    cl_abap_unit_assert=>assert_equals( act = open_task( lv_inst )-step_id exp = 'fix' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
  ENDMETHOD.

  METHOD resume_fail_stop.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X","onError":"stop"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 123` ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_char_cp( act = lv_detail exp = '189 *E KI 123*' ).
  ENDMETHOD.

  METHOD resume_fail_wait.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X","onError":"wait"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 123` ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' msg = 'yönetici kararını bekler' ).
    cl_abap_unit_assert=>assert_initial( open_task( lv_inst ) ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSERR' INTO @DATA(lv_err).
    cl_abap_unit_assert=>assert_equals( act = lv_err exp = 1 ).
  ENDMETHOD.

  METHOD round_back_skips_done_step.
    put_flow( iv_flow = 'R1' iv_json = flow_r_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'R1' ).
    " Eski turun E satırı yeni turu engellemez; D satırı adımı atlatır.
    DATA(ls_old) = VALUE zdh_wf_queue( queue_id = '000000000000000000000000000000F1' inst_id = lv_inst step_id = 's'
                                       round = 0 kind = 'sap' status = 'E' ).
    INSERT zdh_wf_queue FROM @ls_old.
    run_queued( lv_inst ).
    zcl_dh_wf_engine=>decide( iv_task = open_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Tekrar`
                              iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-round exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lines( queue( lv_inst ) ) exp = 2 msg = 'yeni satır yok' ).
    cl_abap_unit_assert=>assert_equals( act = open_task( lv_inst )-step_id exp = 'ok' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SKIP' AND step_id = 's' INTO @DATA(lv_skip).
    cl_abap_unit_assert=>assert_equals( act = lv_skip exp = 1 ).
  ENDMETHOD.

  METHOD round_back_rerun_requeues.
    " rerun:true ile her turda yeniden kuyruğa girer.
    put_flow( iv_flow = 'R2' iv_json = flow_r_json( `{"func":"BAPI_X","rerun":true}` ) ).
    DATA(lv_inst) = start( 'R2' ).
    run_queued( lv_inst ).
    zcl_dh_wf_engine=>decide( iv_task = open_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Tekrar`
                              iv_user = 'CHECKER' ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 2 ]-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 2 ]-round exp = 2 ).
    cl_abap_unit_assert=>assert_initial( open_task( lv_inst ) ).
  ENDMETHOD.

  METHOD round_back_old_row_no_block.
    " Eski turda açık (W) kalmış satır yeni turun satırını engellemez.
    put_flow( iv_flow = 'R3' iv_json = flow_r_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'R3' ).
    run_queued( lv_inst ).
    " Tur 1 satırı bekliyor gibi kalmış olsun (D yerine W).
    UPDATE zdh_wf_queue SET status = 'W' WHERE inst_id = @lv_inst AND round = 1.
    zcl_dh_wf_engine=>decide( iv_task = open_task( lv_inst )-task_id iv_decision = 'B' iv_note = `Tekrar`
                              iv_user = 'CHECKER' ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 2 ]-round exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 2 ]-status exp = 'W' ).
  ENDMETHOD.

  METHOD resume_twice_190.
    put_flow( iv_flow = 'R1' iv_json = flow_r_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'R1' ).
    run_queued( lv_inst ).
    DATA(lv_task) = open_task( lv_inst )-task_id.
    TRY.
        zcl_dh_wf_engine=>resume_system_step( iv_inst = lv_inst iv_step = 's' iv_ok = abap_true ).
        cl_abap_unit_assert=>fail( 'ikinci resume örneği yeniden ilerletmemeli' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '190' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = open_task( lv_inst )-task_id exp = lv_task ).
  ENDMETHOD.

  METHOD resume_not_queued_190.
    put_flow( iv_flow = 'S1' iv_json = sap_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'S1' ).
    DELETE FROM zdh_wf_queue WHERE inst_id = @lv_inst.
    TRY.
        zcl_dh_wf_engine=>resume_system_step( iv_inst = lv_inst iv_step = 's' iv_ok = abap_true ).
        cl_abap_unit_assert=>fail( 'kuyrukta olmayan adım sürdürülmemeli' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '190' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
  ENDMETHOD.

  METHOD reject_needs_doc_decision.
    " DECISION_LIMIT değişkeni (adında DECISION geçer) redde uygun kenar değildir; DOC.DECISION = 'R' uygundur.
    put_flow( iv_flow = 'J1' iv_json =
      `{"steps":[{"id":"a","kind":"start"},{"id":"t","kind":"task","assign":"user","user":"CHECKER","decisions":"A,R"},` &&
      `{"id":"fwd","kind":"task","assign":"user","user":"FINDIR"},{"id":"rej","kind":"task","assign":"user","user":"MGR2"},` &&
      `{"id":"e","kind":"end"}],` &&
      `"edges":[{"src":"a","tgt":"t"},{"src":"t","tgt":"fwd","cond":{"expr":"DECISION_LIMIT > 0"}},` &&
      `{"src":"t","tgt":"rej","cond":{"expr":"DOC.DECISION = 'R'"}},{"src":"t","tgt":"e"},` &&
      `{"src":"fwd","tgt":"e"},{"src":"rej","tgt":"e"}],"vars":[{"name":"DECISION_LIMIT","type":"N","init":"5"}]}` ).
    DATA(lv_inst) = start( 'J1' ).
    zcl_dh_wf_engine=>decide( iv_task = open_task( lv_inst )-task_id iv_decision = 'R' iv_note = `Ret`
                              iv_user = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = open_task( lv_inst )-step_id exp = 'rej' ).
  ENDMETHOD.

  METHOD legacy_onerror_mapping.
    DATA(ls_r) = zcl_dh_wf_engine=>settings_sys( `{"onError":"r"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_r-retry exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls_r-on_error exp = `wait` ).
    cl_abap_unit_assert=>assert_equals( act = ls_r-wait_min exp = 5 ).
    DATA(ls_s) = zcl_dh_wf_engine=>settings_sys( `{"onError":"s"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_s-retry exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_s-on_error exp = `stop` ).
    DATA(ls_empty) = zcl_dh_wf_engine=>settings_sys( `` ).
    cl_abap_unit_assert=>assert_equals( act = ls_empty-on_error exp = `stop` ).
    cl_abap_unit_assert=>assert_equals( act = ls_empty-commit exp = `auto` ).
    DATA(ls_big) = zcl_dh_wf_engine=>settings_sys( `{"retry":9,"waitMin":0,"onError":"branch","commit":"none"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_big-retry exp = 5 ).
    cl_abap_unit_assert=>assert_equals( act = ls_big-wait_min exp = 5 ).
    cl_abap_unit_assert=>assert_equals( act = ls_big-on_error exp = `branch` ).
    cl_abap_unit_assert=>assert_equals( act = ls_big-commit exp = `none` ).
  ENDMETHOD.

  METHOD settings_sys_reads_maps.
    DATA(ls) = zcl_dh_wf_engine=>settings_sys(
      `{"func":"bapi_acc_document_post","rerun":true,"returnVar":"MSG",` &&
      `"in":[{"param":"DOCUMENTHEADER","field":"COMP_CODE","expr":"IDX.BUKRS"},` &&
      `{"param":"ACCOUNTGL","row":1,"field":"GL_ACCOUNT","expr":"'0000400000'"}],` &&
      `"out":[{"param":"OBJ_KEY","var":"BELGE"},{"param":"RETURN","count":true,"var":"ADET"}]}` ).
    cl_abap_unit_assert=>assert_equals( act = ls-func exp = `BAPI_ACC_DOCUMENT_POST` ).
    cl_abap_unit_assert=>assert_equals( act = ls-rerun exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = ls-return_var exp = `MSG` ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls-in ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls-in[ 2 ]-row exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls-in[ 2 ]-expr exp = `'0000400000'` ).
    cl_abap_unit_assert=>assert_equals( act = ls-out[ 2 ]-count exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = ls-out[ 2 ]-var exp = `ADET` ).
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD qrow.
    DATA(lt_queue) = queue( iv_inst ).
    rs = VALUE #( lt_queue[ 1 ] OPTIONAL ).
  ENDMETHOD.

  METHOD retry_resets_attempts.
    " onError wait: hak bitince satır E, örnek bekler; yönetici yeniden dener → W, ATTEMPTS 0, NEXT_AT şimdi.
    put_flow( iv_flow = 'Y1' iv_json = sap_json( `{"func":"BAPI_X","retry":2,"onError":"wait"}` ) ).
    DATA(lv_inst) = start( 'Y1' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 1` ).
    UPDATE zdh_wf_queue SET attempts = 3, next_at = 0, finished_at = @c_now WHERE inst_id = @lv_inst.
    zcl_dh_wf_engine=>retry_system_step( iv_inst = lv_inst iv_actor = 'WFADMIN' ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 1 msg = 'yeni satır yazılmaz' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-attempts exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-next_at exp = c_now ).
    cl_abap_unit_assert=>assert_initial( lt_queue[ 1 ]-finished_at ).
    SELECT SINGLE uname FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSRETRY' INTO @DATA(lv_user).
    cl_abap_unit_assert=>assert_equals( act = lv_user exp = 'WFADMIN' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    " İkinci yeniden deneme: satır artık E değil.
    TRY.
        zcl_dh_wf_engine=>retry_system_step( iv_inst = lv_inst iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'W satırı yeniden denenmemeli' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '190' ).
    ENDTRY.
  ENDMETHOD.

  METHOD retry_abandoned_row.
    " Terk edilen satır (resume çağrılmadı, NO_RESUME): onError stop olsa da örnek bekler, yeniden denenir.
    put_flow( iv_flow = 'Y2' iv_json = sap_json( `{"func":"BAPI_X","onError":"stop"}` ) ).
    DATA(lv_inst) = start( 'Y2' ).
    UPDATE zdh_wf_queue SET status = 'E', last_error = 'abandoned', no_resume = @abap_true WHERE inst_id = @lv_inst.
    zcl_dh_wf_engine=>retry_system_step( iv_inst = lv_inst iv_actor = 'WFADMIN' ).
    DATA(ls_row) = qrow( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'W' ).
    cl_abap_unit_assert=>assert_initial( ls_row-no_resume ).
  ENDMETHOD.

  METHOD retry_after_branch_190.
    " onError branch: örnek hata kenarından sürdü; eski adım yeniden denenmez.
    put_flow( iv_flow = 'Y3' iv_json = sap_json( `{"func":"BAPI_X","onError":"branch"}` ) ).
    DATA(lv_inst) = start( 'Y3' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 1` ).
    cl_abap_unit_assert=>assert_equals( act = open_task( lv_inst )-step_id exp = 'fix' ).
    TRY.
        zcl_dh_wf_engine=>retry_system_step( iv_inst = lv_inst iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'hata kenarından süren örnekte yeniden deneme' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '190' ).
    ENDTRY.
    TRY.
        zcl_dh_wf_engine=>skip_system_step( iv_inst = lv_inst iv_reason = `SAP'de yapıldı` iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'hata kenarından süren örnekte atlama' ).
      CATCH zcx_dh INTO lx.
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '190' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = qrow( lv_inst )-status exp = 'E' ).
  ENDMETHOD.

  METHOD retry_without_error_190.
    " Satır bekliyor (W): hata yok, yeniden deneme ve atlama 190.
    put_flow( iv_flow = 'Y4' iv_json = sap_json( `{"func":"BAPI_X","onError":"wait"}` ) ).
    DATA(lv_inst) = start( 'Y4' ).
    TRY.
        zcl_dh_wf_engine=>retry_system_step( iv_inst = lv_inst iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'W satırı yeniden denendi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '190' ).
    ENDTRY.
    TRY.
        zcl_dh_wf_engine=>skip_system_step( iv_inst = lv_inst iv_reason = `x` iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'W satırı atlandı' ).
      CATCH zcx_dh INTO lx.
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '190' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = qrow( lv_inst )-status exp = 'W' ).
  ENDMETHOD.

  METHOD skip_requires_reason.
    put_flow( iv_flow = 'Y5' iv_json = sap_json( `{"func":"BAPI_X","onError":"wait"}` ) ).
    DATA(lv_inst) = start( 'Y5' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 1` ).
    TRY.
        zcl_dh_wf_engine=>skip_system_step( iv_inst = lv_inst iv_reason = `  ` iv_actor = 'WFADMIN' ).
        cl_abap_unit_assert=>fail( 'gerekçesiz atlama' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '191' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = qrow( lv_inst )-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
  ENDMETHOD.

  METHOD skip_proceeds_normal_edge.
    " Atlama: satır S, SYSSKIP (gerekçe DETAIL'de), normal kenar (hata kenarı değil) → bitiş; değişkenler korunur.
    put_flow( iv_flow = 'Y6' iv_json = replace( val  = sap_json( `{"func":"BAPI_X","onError":"wait"}` )
                                                sub  = `"edges"`
                                                with = `"vars":[{"name":"BELGE","type":"S","init":"K1"}],"edges"` ) ).
    DATA(lv_inst) = start( 'Y6' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = `E KI 1` ).
    zcl_dh_wf_engine=>skip_system_step( iv_inst = lv_inst iv_reason = `Belge SAP'de elle kaydedildi` iv_actor = 'WFADMIN' ).
    DATA(ls_row) = qrow( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-finished_at exp = c_now ).
    SELECT SINGLE detail, uname FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSSKIP' INTO @DATA(ls_log).
    cl_abap_unit_assert=>assert_equals( act = ls_log-detail exp = `Belge SAP'de elle kaydedildi` ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-uname exp = 'WFADMIN' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'normal kenar → bitiş' ).
    cl_abap_unit_assert=>assert_initial( open_task( lv_inst ) ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'BELGE' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `K1` ).
  ENDMETHOD.

  METHOD assign_value_error_no_value.
    " Tipe uymayan değer (192): günlükte değişken adı var, değer yok.
    put_flow( iv_flow = 'V5' iv_json =
      `{"steps":[{"id":"a","kind":"start"},` &&
      `{"id":"as","kind":"assign","settings":"{\"lines\":[\"ONAY = 'GIZLI123'\"]}"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"as"},{"src":"as","tgt":"e"}],` &&
      `"vars":[{"name":"ONAY","type":"B"}]}` ).
    DATA(lv_inst) = start( 'V5' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' AND step_id = 'as'
      INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_char_cp( act = lv_detail exp = '*ONAY*' ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_detail CS 'GIZLI123' ) ).
  ENDMETHOD.

  METHOD loop_json.
    rv = `{"steps":[{"id":"a","kind":"start"},` &&
         |\{"id":"s","kind":"sap","settings":"{ escape( val = iv_settings format = cl_abap_format=>e_json_string ) }"\},| &&
         `{"id":"as","kind":"assign","settings":"{\"lines\":[\"SAYAC = SAYAC + 1\"]}"},` &&
         `{"id":"g","kind":"gateway"},{"id":"e","kind":"end"}],` &&
         `"edges":[{"src":"a","tgt":"s"},{"src":"s","tgt":"as"},{"src":"as","tgt":"g"},` &&
         `{"src":"g","tgt":"s","cond":{"expr":"SAYAC < 2"}},{"src":"g","tgt":"e"}],` &&
         `"vars":[{"name":"SAYAC","type":"N","init":"0"}]}`.
  ENDMETHOD.

  METHOD loop_back_same_round_skips.
    " Başarıdan sonra aynı turda aynı adıma dönüş: rerun yok → "done" ile atlanır, örnek takılmaz.
    put_flow( iv_flow = 'L1' iv_json = loop_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'L1' ).
    run_queued( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'örnek takılı kalmamalı' ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_queue[ 1 ]-status exp = 'D' ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SKIP' AND step_id = 's' INTO @DATA(lv_skip).
    cl_abap_unit_assert=>assert_equals( act = lv_skip exp = 1 ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'SAYAC' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `2` ).
  ENDMETHOD.

  METHOD loop_back_same_round_rerun.
    " rerun:true → aynı turda yeni W satırı; ikinci çalıştırmadan sonra örnek biter.
    put_flow( iv_flow = 'L2' iv_json = loop_json( `{"func":"BAPI_X","rerun":true}` ) ).
    DATA(lv_inst) = start( 'L2' ).
    run_queued( lv_inst ).
    DATA(lt_queue) = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_queue ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_engine=>tt_queue(
                                                       FOR q IN lt_queue WHERE ( status = 'W' AND round = 1 ) ( q ) ) )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    run_queued( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
    lt_queue = queue( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_engine=>tt_queue(
                                                       FOR q IN lt_queue WHERE ( status = 'D' ) ( q ) ) )
                                        exp = 2 ).
  ENDMETHOD.

  METHOD resume_stop_not_rewrapped.
    " Hata metni zaten 189 metni: yeniden sarılmaz, 50 karakterde kesilmez.
    DATA(lv_error) = zcx_dh=>create( iv_msgno = '189' iv_v1 = `RETURN > E KI 123 Uzun bir SAP iletisi, elli karakteri aşan` )->get_text( ).
    put_flow( iv_flow = 'S2' iv_json = sap_json( `{"func":"BAPI_X","onError":"stop"}` ) ).
    DATA(lv_inst) = start( 'S2' ).
    run_queued( iv_inst = lv_inst iv_ok = abap_false iv_error = lv_error ).
    SELECT SINGLE detail FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'ERROR' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_equals( act = lv_detail exp = |189 { lv_error }| ).
  ENDMETHOD.
ENDCLASS.
