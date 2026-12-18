"! Takvim dublörü: Cumartesi/Pazar ve verilen tatil günleri iş günü değil.
CLASS ltd_calendar DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_calendar.
    DATA mt_holiday TYPE STANDARD TABLE OF d WITH EMPTY KEY.
ENDCLASS.

CLASS ltd_calendar IMPLEMENTATION.
  METHOD zif_dh_calendar~is_workday.
    " 2026-12-07 Pazartesi: (gün - bilinen Pazartesi) mod 7 → 5, 6 hafta sonu
    DATA(lv_dow) = ( iv_date - CONV d( '20261207' ) ) MOD 7.
    rv = xsdbool( lv_dow < 5 AND NOT line_exists( mt_holiday[ table_line = iv_date ] ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_reg DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_cal TYPE REF TO ltd_calendar.
    METHODS setup.
    METHODS teardown.
    METHODS expect_140 IMPORTING iv_dir TYPE zdh_reg_dir iv_from TYPE zdh_reg_status iv_action TYPE string.
    METHODS expect_137 IMPORTING is_reg TYPE zdh_reg iv_field TYPE string.
    METHODS due_w10 FOR TESTING.
    METHODS due_skips_weekend FOR TESTING.
    METHODS due_skips_holiday FOR TESTING.
    METHODS due_d30 FOR TESTING.
    METHODS due_none_initial FOR TESTING.
    METHODS transition_matrix FOR TESTING RAISING zcx_dh.
    METHODS required_party_137 FOR TESTING.
    METHODS required_unit_137 FOR TESTING.
    METHODS required_in_type_137 FOR TESTING.
    METHODS required_out_ok FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_reg IMPLEMENTATION.
  METHOD setup.
    mo_cal = NEW #( ).
    zcl_dh_reg=>set_calendar_double( mo_cal ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_reg=>set_calendar_double( VALUE #( ) ).
  ENDMETHOD.

  METHOD due_w10.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = 'W10' )
                                        exp = '20261217' ).
  ENDMETHOD.

  METHOD due_skips_weekend.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261204' iv_rule = 'W3' )
                                        exp = '20261209' ).
  ENDMETHOD.

  METHOD due_skips_holiday.
    mo_cal->mt_holiday = VALUE #( ( CONV d( '20261207' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261204' iv_rule = 'W3' )
                                        exp = '20261210' ).
  ENDMETHOD.

  METHOD due_d30.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = 'D30' )
                                        exp = '20270102' ).
  ENDMETHOD.

  METHOD due_none_initial.
    cl_abap_unit_assert=>assert_initial( zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = '' ) ).
  ENDMETHOD.

  METHOD transition_matrix.
    TYPES: BEGIN OF ty_ok,
             dir    TYPE zdh_reg_dir,
             from   TYPE zdh_reg_status,
             action TYPE string,
             to     TYPE zdh_reg_status,
           END OF ty_ok.
    DATA lt_ok TYPE STANDARD TABLE OF ty_ok WITH EMPTY KEY.
    lt_ok = VALUE #( ( dir = 'I' from = 'D' action = `register` to = 'H' )
                     ( dir = 'I' from = 'H' action = `route` to = 'H' )
                     ( dir = 'I' from = 'W' action = `route` to = 'H' )
                     ( dir = 'I' from = 'H' action = `reply` to = 'W' )
                     ( dir = 'I' from = 'W' action = `reply` to = 'W' )
                     ( dir = 'I' from = 'H' action = `answered` to = 'A' )
                     ( dir = 'I' from = 'W' action = `answered` to = 'A' )
                     ( dir = 'I' from = 'H' action = `close` to = 'C' )
                     ( dir = 'I' from = 'W' action = `close` to = 'C' )
                     ( dir = 'I' from = 'A' action = `close` to = 'C' )
                     ( dir = 'O' from = 'D' action = `register` to = 'P' )
                     ( dir = 'O' from = 'P' action = `send` to = 'S' ) ).
    LOOP AT lt_ok INTO DATA(ls_ok).
      cl_abap_unit_assert=>assert_equals(
        act = zcl_dh_reg=>check_transition( iv_dir = ls_ok-dir iv_from = ls_ok-from iv_action = ls_ok-action )
        exp = ls_ok-to msg = |{ ls_ok-dir } { ls_ok-from } { ls_ok-action }| ).
    ENDLOOP.
    expect_140( iv_dir = 'I' iv_from = 'C' iv_action = `route` ).
    expect_140( iv_dir = 'I' iv_from = 'A' iv_action = `reply` ).
    expect_140( iv_dir = 'I' iv_from = 'H' iv_action = `send` ).
    expect_140( iv_dir = 'I' iv_from = 'H' iv_action = `register` ).
    expect_140( iv_dir = 'O' iv_from = 'S' iv_action = `send` ).
    expect_140( iv_dir = 'O' iv_from = 'P' iv_action = `route` ).
    expect_140( iv_dir = 'O' iv_from = 'D' iv_action = `send` ).
  ENDMETHOD.

  METHOD expect_140.
    TRY.
        zcl_dh_reg=>check_transition( iv_dir = iv_dir iv_from = iv_from iv_action = iv_action ).
        cl_abap_unit_assert=>fail( |140 bekleniyordu: { iv_dir } { iv_from } { iv_action }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '140' ).
    ENDTRY.
  ENDMETHOD.

  METHOD expect_137.
    TRY.
        zcl_dh_reg=>check_required( is_reg ).
        cl_abap_unit_assert=>fail( |137 bekleniyordu: { iv_field }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '137' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = CONV symsgv( iv_field ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD required_party_137.
    expect_137( is_reg = VALUE #( dir = 'I' subject = 'Konu' org_id = '00000000000000000000000000000001'
                                  rtype = 'RY' channel = 'K' )
                iv_field = `PARTY` ).
  ENDMETHOD.

  METHOD required_unit_137.
    expect_137( is_reg = VALUE #( dir = 'I' party = 'Kurum' subject = 'Konu' rtype = 'RY' channel = 'K' )
                iv_field = `ORG_ID` ).
  ENDMETHOD.

  METHOD required_in_type_137.
    expect_137( is_reg = VALUE #( dir = 'I' party = 'Kurum' subject = 'Konu'
                                  org_id = '00000000000000000000000000000001' channel = 'K' )
                iv_field = `RTYPE` ).
  ENDMETHOD.

  METHOD required_out_ok.
    zcl_dh_reg=>check_required( VALUE #( dir = 'O' party = 'Kurum' subject = 'Konu'
                                         org_id = '00000000000000000000000000000001' ) ).
  ENDMETHOD.
ENDCLASS.

"! Evrak işlemleri (plan M5 Task 3): kayıt, havale, cevap, gönderme, kapatma, dosyalama, ek; tablolar dublörde.
CLASS ltcl_flow DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_org2  TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_root  TYPE zdh_uuid VALUE '000000000000000000000000000000F0',
               c_cab   TYPE zdh_uuid VALUE '000000000000000000000000000000F9',
               c_in    TYPE zdh_uuid VALUE '0000000000000000000000000000E001',
               c_out   TYPE zdh_uuid VALUE '0000000000000000000000000000E002',
               c_new   TYPE zdh_uuid VALUE '0000000000000000000000000000E003',
               c_doc   TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_doc_o TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_hide  TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_now   TYPE timestampl VALUE '20261203091000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS reg
      IMPORTING iv_id     TYPE zdh_uuid
                iv_dir    TYPE zdh_reg_dir
                iv_status TYPE zdh_reg_status
                iv_no     TYPE csequence OPTIONAL
                iv_ref    TYPE zdh_uuid OPTIONAL
                iv_resp   TYPE syuname OPTIONAL
                iv_folder TYPE zdh_uuid OPTIONAL.
    METHODS link IMPORTING iv_reg TYPE zdh_uuid iv_doc TYPE zdh_uuid.
    METHODS row IMPORTING iv_id TYPE zdh_uuid RETURNING VALUE(rs) TYPE zdh_reg.
    METHODS events IMPORTING iv_id TYPE zdh_uuid RETURNING VALUE(rv) TYPE string.
    METHODS expect IMPORTING ix TYPE REF TO zcx_dh iv_msgno TYPE symsgno.
    METHODS register_in_numbers_and_routes FOR TESTING RAISING zcx_dh.
    METHODS register_sets_manager_no_resp FOR TESTING RAISING zcx_dh.
    METHODS register_out_pending FOR TESTING RAISING zcx_dh.
    METHODS register_reuses_month_folder FOR TESTING RAISING zcx_dh.
    METHODS route_changes_unit_logs FOR TESTING RAISING zcx_dh.
    METHODS route_closed_140 FOR TESTING.
    METHODS reply_creates_draft_and_waits FOR TESTING RAISING zcx_dh.
    METHODS send_answers_reference FOR TESTING RAISING zcx_dh.
    METHODS send_flow_running_141 FOR TESTING.
    METHODS send_flow_rejected_142 FOR TESTING.
    METHODS close_logs FOR TESTING RAISING zcx_dh.
    METHODS file_to_cabinet_adds_folder FOR TESTING RAISING zcx_dh.
    METHODS file_unknown_folder_144 FOR TESTING.
    METHODS attach_links_and_files FOR TESTING RAISING zcx_dh.
    METHODS attach_invisible_040 FOR TESTING.
    METHODS attach_wrong_type_143 FOR TESTING.
    METHODS attach_other_entry_143 FOR TESTING.
    METHODS create_without_up_040 FOR TESTING.
    METHODS action_without_ch_040 FOR TESTING.
    METHODS unknown_entry_139 FOR TESTING.
    METHODS scope IMPORTING iv_type TYPE zdh_doctype iv_action TYPE zdh_action iv_conf TYPE zdh_conf_level.
    METHODS action_low_conf_040 FOR TESTING.
    METHODS conf_reg_rows_no_g_040 FOR TESTING.
    METHODS conf_reg_rows_with_g_ok FOR TESTING RAISING zcx_dh.
    METHODS attach_with_up_only FOR TESTING RAISING zcx_dh.
    METHODS reply_needs_out_up_040 FOR TESTING.
    METHODS register_bad_format_138 FOR TESTING.
    METHODS register_writes_index FOR TESTING RAISING zcx_dh.
    METHODS attach_writes_index FOR TESTING RAISING zcx_dh.
    " Rol evrak izinleri (plan M7a Task 7, Ruling 5)
    "! Oturum kişisine geçerli bir rol ve o rolün REG satırlarını verir.
    METHODS grant_reg IMPORTING iv_codes TYPE string_table.
    METHODS create_in IMPORTING iv_dir TYPE zdh_reg_dir RETURNING VALUE(rx) TYPE REF TO zcx_dh.
    METHODS reg_legacy_without_rows FOR TESTING RAISING zcx_dh.
    METHODS reg_incoming_needs_i FOR TESTING.
    METHODS reg_outgoing_with_o_ok FOR TESTING RAISING zcx_dh.
    METHODS reg_route_needs_h FOR TESTING.
    METHODS reg_delete_needs_x FOR TESTING.
ENDCLASS.

CLASS ltcl_flow IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_REG' ) ( 'ZDH_REG_DOC' ) ( 'ZDH_REG_LOG' ) ( 'ZDH_NUM' ) ( 'ZDH_CONFIG' ) ( 'ZDH_ORG' )
      ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDERT' ) ( 'ZDH_FOLDER_DOC' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDER_EFF' )
      ( 'ZDH_NOTIF' ) ( 'ZDH_WF_INST' ) ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_USERSCOPE' )
      ( 'ZDH_INDEX' ) ( 'ZI_DH_USERREGAPP' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_APP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_fold TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_cfg = VALUE #( ( conf_key = 'REG_FOLDER' conf_value = c_root ) ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'EN-HK' manager = 'MGR' )
                      ( org_id = c_org2 kind = 'U' code = 'HQ-FN' manager = 'MGR2' ) ).
    lt_fold = VALUE #( ( folder_id = c_root code = 'EVRAK' ) ( folder_id = c_cab code = 'YAZISMA' ) ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZEV_IN' org_id = c_org status = 'A' cur_ver = 1 )
                      ( doc_id = c_doc_o doctype = 'ZEV_OUT' org_id = c_org status = 'A' cur_ver = 1 )
                      ( doc_id = c_hide doctype = 'ZEV_IN' org_id = c_org2 status = 'A' cur_ver = 1 ) ).
    lt_vis = VALUE #( uname = sy-uname ( docid = c_doc ) ( docid = c_doc_o ) ).
    lt_scope = VALUE #( uname = sy-uname orgid = c_org conflevel = '4'
                        ( doctype = 'ZEV_IN' action = 'UP' ) ( doctype = 'ZEV_IN' action = 'CH' )
                        ( doctype = 'ZEV_OUT' action = 'UP' ) ( doctype = 'ZEV_OUT' action = 'CH' ) ).
    go_env->insert_test_data( lt_cfg ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_fold ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_scope ).
    zcl_dh_reg=>set_calendar_double( NEW ltd_calendar( ) ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_reg=>set_calendar_double( VALUE #( ) ).
  ENDMETHOD.

  METHOD reg.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = iv_id dir = iv_dir status = iv_status reg_no = iv_no party = 'Navoi Metall'
                        subject = 'Fiyat güncellemesi' rtype = 'RY' channel = 'K' org_id = c_org resp = iv_resp
                        due_rule = COND #( WHEN iv_dir = 'I' THEN 'W10' ) conf_level = '2' ref_id = iv_ref
                        folder_id = iv_folder created_by = sy-uname ) ).
    go_env->insert_test_data( lt_reg ).
  ENDMETHOD.

  METHOD link.
    DATA lt_link TYPE STANDARD TABLE OF zdh_reg_doc WITH EMPTY KEY.
    lt_link = VALUE #( ( reg_id = iv_reg doc_id = iv_doc is_main = abap_true ) ).
    go_env->insert_test_data( lt_link ).
  ENDMETHOD.

  METHOD row.
    SELECT SINGLE * FROM zdh_reg WHERE reg_id = @iv_id INTO @rs.
  ENDMETHOD.

  METHOD events.
    SELECT event FROM zdh_reg_log WHERE reg_id = @iv_id ORDER BY log_no INTO TABLE @DATA(lt_ev).
    LOOP AT lt_ev INTO DATA(ls_ev).
      rv = rv && ls_ev-event.
    ENDLOOP.
  ENDMETHOD.

  METHOD expect.
    cl_abap_unit_assert=>assert_bound( act = ix msg = |{ iv_msgno } bekleniyordu| ).
    cl_abap_unit_assert=>assert_equals( act = ix->if_t100_message~t100key-msgno exp = iv_msgno ).
  ENDMETHOD.

  METHOD register_in_numbers_and_routes.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'D' iv_resp = 'ALICE' ).
    link( iv_reg = c_in iv_doc = c_doc ).
    zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `register` ).
    zcl_dh_reg=>apply_register( iv_reg = c_in iv_now = c_now iv_today = '20261203' ).
    DATA(ls_reg) = row( c_in ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-reg_no exp = 'GLN-2026-000001' ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-status exp = 'H' ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-reg_date exp = '20261203' ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-due_date exp = '20261217' ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `RH` ).
    " Yıl ve ay klasörü kök altında açıldı, belge oraya kondu, evrakın klasörü o.
    SELECT SINGLE folder_id FROM zdh_folder WHERE parent_id = @c_root AND code = '2026' INTO @DATA(lv_year).
    cl_abap_unit_assert=>assert_subrc( act = sy-subrc exp = 0 ).
    SELECT SINGLE folder_id FROM zdh_folder WHERE parent_id = @lv_year AND code = '12' INTO @DATA(lv_month).
    cl_abap_unit_assert=>assert_subrc( act = sy-subrc exp = 0 ).
    SELECT SINGLE text FROM zdh_foldert WHERE folder_id = @lv_month AND lang = 'tr' INTO @DATA(lv_text).
    cl_abap_unit_assert=>assert_equals( act = lv_text exp = 'Aralık' ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-folder_id exp = lv_month ).
    SELECT SINGLE @abap_true FROM zdh_folder_doc WHERE folder_id = @lv_month AND doc_id = @c_doc INTO @DATA(lv_in).
    cl_abap_unit_assert=>assert_true( lv_in ).
    SELECT SINGLE @abap_true FROM zdh_notif WHERE uname = 'ALICE' AND kind = 'REG' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_true( lv_notif ).
  ENDMETHOD.

  METHOD register_sets_manager_no_resp.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'D' ).
    zcl_dh_reg=>apply_register( iv_reg = c_in iv_now = c_now iv_today = '20261203' ).
    cl_abap_unit_assert=>assert_equals( act = row( c_in )-resp exp = 'MGR' ).
  ENDMETHOD.

  METHOD register_out_pending.
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'D' ).
    zcl_dh_reg=>apply_register( iv_reg = c_out iv_now = c_now iv_today = '20261203' ).
    DATA(ls_reg) = row( c_out ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-reg_no exp = 'GDN-2026-000001' ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-status exp = 'P' ).
    cl_abap_unit_assert=>assert_initial( ls_reg-due_date ).
    cl_abap_unit_assert=>assert_equals( act = events( c_out ) exp = `R` ).
  ENDMETHOD.

  METHOD register_reuses_month_folder.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'D' ).
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'D' ).
    zcl_dh_reg=>apply_register( iv_reg = c_in iv_now = c_now iv_today = '20261203' ).
    zcl_dh_reg=>apply_register( iv_reg = c_out iv_now = c_now iv_today = '20261204' ).
    cl_abap_unit_assert=>assert_equals( act = row( c_out )-folder_id exp = row( c_in )-folder_id ).
    SELECT COUNT(*) FROM zdh_folder WHERE parent_id = @c_root INTO @DATA(lv_years).
    cl_abap_unit_assert=>assert_equals( act = lv_years exp = 1 ).
  ENDMETHOD.

  METHOD route_changes_unit_logs.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' iv_resp = 'ALICE' ).
    zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
    zcl_dh_reg=>apply_route( iv_reg = c_in iv_org = c_org2 iv_resp = '' iv_note = 'Finansa' iv_now = c_now ).
    DATA(ls_reg) = row( c_in ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-org_id exp = c_org2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_reg-resp exp = 'MGR2' ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `H` ).
    SELECT SINGLE note FROM zdh_reg_log WHERE reg_id = @c_in INTO @DATA(lv_note).
    cl_abap_unit_assert=>assert_equals( act = lv_note exp = 'Finansa' ).
  ENDMETHOD.

  METHOD route_closed_140.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'C' iv_no = 'GLN-2026-004530' ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '140' ).
  ENDMETHOD.

  METHOD reply_creates_draft_and_waits.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' ).
    zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `reply` ).
    zcl_dh_reg=>apply_reply( iv_reg = c_in iv_new = c_new iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( c_in )-status exp = 'W' ).
    DATA(ls_new) = row( c_new ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-dir exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-ref_id exp = c_in ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-party exp = 'Navoi Metall' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-subject exp = 'Ynt: Fiyat güncellemesi' ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-org_id exp = c_org ).
    cl_abap_unit_assert=>assert_equals( act = ls_new-conf_level exp = '2' ).
    cl_abap_unit_assert=>assert_initial( ls_new-reg_no ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `Y` ).
  ENDMETHOD.

  METHOD send_answers_reference.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'W' iv_no = 'GLN-2026-004530' ).
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'P' iv_no = 'GDN-2026-004522' iv_ref = c_in ).
    link( iv_reg = c_out iv_doc = c_doc_o ).
    zcl_dh_reg=>check_action( iv_reg = c_out iv_action = `send` ).
    zcl_dh_reg=>apply_send( iv_reg = c_out iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( c_out )-status exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = row( c_in )-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = events( c_out ) exp = `S` ).
    SELECT SINGLE event, note FROM zdh_reg_log WHERE reg_id = @c_in INTO @DATA(ls_log).
    cl_abap_unit_assert=>assert_equals( act = ls_log-event exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-note exp = 'GDN-2026-004522' ).
  ENDMETHOD.

  METHOD send_flow_running_141.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'P' iv_no = 'GDN-2026-004522' ).
    link( iv_reg = c_out iv_doc = c_doc_o ).
    lt_inst = VALUE #( ( inst_id = '000000000000000000000000000000B1' flow_id = 'WF06' ver = 1 doc_id = c_doc_o
                         status = 'R' ) ).
    go_env->insert_test_data( lt_inst ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_out iv_action = `send` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '141' ).
  ENDMETHOD.

  METHOD send_flow_rejected_142.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'P' iv_no = 'GDN-2026-004522' ).
    link( iv_reg = c_out iv_doc = c_doc_o ).
    lt_inst = VALUE #( ( inst_id = '000000000000000000000000000000B1' flow_id = 'WF06' ver = 1 doc_id = c_doc_o
                         status = 'J' ) ).
    go_env->insert_test_data( lt_inst ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_out iv_action = `send` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '142' ).
  ENDMETHOD.

  METHOD close_logs.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'A' iv_no = 'GLN-2026-004530' ).
    zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `close` ).
    zcl_dh_reg=>apply_close( iv_reg = c_in iv_note = 'Tamam' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( c_in )-status exp = 'C' ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `C` ).
  ENDMETHOD.

  METHOD file_to_cabinet_adds_folder.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' ).
    link( iv_reg = c_in iv_doc = c_doc ).
    zcl_dh_reg=>check_folder( c_cab ).
    zcl_dh_reg=>apply_file( iv_reg = c_in iv_folder = c_cab iv_now = c_now ).
    SELECT SINGLE @abap_true FROM zdh_folder_doc WHERE folder_id = @c_cab AND doc_id = @c_doc INTO @DATA(lv_in).
    cl_abap_unit_assert=>assert_true( lv_in ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `F` ).
  ENDMETHOD.

  METHOD file_unknown_folder_144.
    TRY.
        zcl_dh_reg=>check_folder( '000000000000000000000000000000FF' ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '144' ).
  ENDMETHOD.

  METHOD attach_links_and_files.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' iv_folder = c_cab ).
    zcl_dh_reg=>check_attach( iv_reg = c_in iv_doc = c_doc ).
    zcl_dh_reg=>apply_attach( iv_reg = c_in iv_doc = c_doc iv_main = abap_true iv_now = c_now ).
    SELECT SINGLE is_main FROM zdh_reg_doc WHERE reg_id = @c_in AND doc_id = @c_doc INTO @DATA(lv_main).
    cl_abap_unit_assert=>assert_true( lv_main ).
    " Kayıtlı evrakın klasörü varsa ek de oraya konur.
    SELECT SINGLE @abap_true FROM zdh_folder_doc WHERE folder_id = @c_cab AND doc_id = @c_doc INTO @DATA(lv_in).
    cl_abap_unit_assert=>assert_true( lv_in ).
    cl_abap_unit_assert=>assert_equals( act = events( c_in ) exp = `T` ).
  ENDMETHOD.

  METHOD attach_invisible_040.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' ).
    TRY.
        zcl_dh_reg=>check_attach( iv_reg = c_in iv_doc = c_hide ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD attach_wrong_type_143.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' ).
    TRY.
        zcl_dh_reg=>check_attach( iv_reg = c_in iv_doc = c_doc_o ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '143' ).
  ENDMETHOD.

  METHOD attach_other_entry_143.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' ).
    reg( iv_id = c_new iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004529' ).
    link( iv_reg = c_new iv_doc = c_doc ).
    TRY.
        zcl_dh_reg=>check_attach( iv_reg = c_in iv_doc = c_doc ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '143' ).
  ENDMETHOD.

  METHOD create_without_up_040.
    TRY.
        zcl_dh_reg=>check_create( VALUE #( dir = 'I' party = 'Kurum' subject = 'Konu' org_id = c_org2
                                           rtype = 'RY' channel = 'K' ) ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD action_without_ch_040.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'H' reg_no = 'GLN-2026-004530' party = 'X' subject = 'Y'
                        org_id = c_org2 created_by = 'SOMEONE' ) ).
    go_env->insert_test_data( lt_reg ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD unknown_entry_139.
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `close` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '139' ).
  ENDMETHOD.

  METHOD scope.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    lt_scope = VALUE #( ( uname = sy-uname orgid = c_org2 doctype = iv_type action = iv_action
                          conflevel = iv_conf ) ).
    go_env->insert_test_data( lt_scope ).
  ENDMETHOD.

  METHOD action_low_conf_040.
    " Birimde CH var ama gizlilik seviyesi yetmiyor: listede görünmeyen evraka eylem de yapılamaz.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    scope( iv_type = 'ZEV_IN' iv_action = 'CH' iv_conf = '1' ).
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'H' reg_no = 'GLN-2026-004530' party = 'X' subject = 'Y'
                        org_id = c_org2 conf_level = '2' created_by = 'SOMEONE' ) ).
    go_env->insert_test_data( lt_reg ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD conf_reg_rows_no_g_040.
    " C3: rolde evrak izni satırı var ama "Gizli evrakı görür" (G) yok: gizli evrak görünmez, eylem de yapılamaz.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zi_dh_userregapp WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'H' reg_no = 'GLN-2026-004530' party = 'X' subject = 'Y'
                        org_id = c_org conf_level = '2' created_by = 'SOMEONE' ) ).
    lt_app = VALUE #( ( uname = sy-uname seeconf = 0 seeall = 1 ) ).
    go_env->insert_test_data( lt_reg ).
    go_env->insert_test_data( lt_app ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD conf_reg_rows_with_g_ok.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zi_dh_userregapp WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'H' reg_no = 'GLN-2026-004530' party = 'X' subject = 'Y'
                        org_id = c_org conf_level = '2' created_by = 'SOMEONE' ) ).
    lt_app = VALUE #( ( uname = sy-uname seeconf = 1 seeall = 0 ) ).
    go_env->insert_test_data( lt_reg ).
    go_env->insert_test_data( lt_app ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` )-reg_id
                                        exp = c_in ).
  ENDMETHOD.

  METHOD attach_with_up_only.
    " Kayıt memuru (yalnız UP) taslağına dosya ekleyebilir.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    scope( iv_type = 'ZEV_IN' iv_action = 'UP' iv_conf = '4' ).
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'D' party = 'X' subject = 'Y' org_id = c_org2
                        conf_level = '1' created_by = sy-uname ) ).
    go_env->insert_test_data( lt_reg ).
    zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `attach` ).
  ENDMETHOD.

  METHOD reply_needs_out_up_040.
    " Cevap giden taslağı açar; birimde giden evrak yükleme izni yoksa taslak tamamlanamazdı.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    scope( iv_type = 'ZEV_IN' iv_action = 'CH' iv_conf = '4' ).
    lt_reg = VALUE #( ( reg_id = c_in dir = 'I' status = 'H' reg_no = 'GLN-2026-004530' party = 'X' subject = 'Y'
                        org_id = c_org2 conf_level = '1' created_by = 'SOMEONE' ) ).
    go_env->insert_test_data( lt_reg ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `reply` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD register_bad_format_138.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_cfg = VALUE #( ( conf_key = 'REG_IN_FMT' conf_value = 'GLN-{YYYY}' ) ).
    go_env->insert_test_data( lt_cfg ).
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'D' ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `register` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '138' ).
  ENDMETHOD.

  METHOD register_writes_index.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'D' iv_resp = 'ALICE' ).
    link( iv_reg = c_in iv_doc = c_doc ).
    zcl_dh_reg=>apply_register( iv_reg = c_in iv_now = c_now iv_today = '20261203' ).
    SELECT SINGLE value_c FROM zdh_index WHERE doc_id = @c_doc AND fieldname = 'REGNO' INTO @DATA(lv_no).
    cl_abap_unit_assert=>assert_equals( act = lv_no exp = 'GLN-2026-000001' ).
    SELECT SINGLE value_d FROM zdh_index WHERE doc_id = @c_doc AND fieldname = 'DUE' INTO @DATA(lv_due).
    cl_abap_unit_assert=>assert_equals( act = lv_due exp = '20261217' ).
  ENDMETHOD.

  METHOD attach_writes_index.
    reg( iv_id = c_out iv_dir = 'O' iv_status = 'P' iv_no = 'GDN-2026-001200' iv_ref = c_in ).
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'W' iv_no = 'GLN-2026-004530' ).
    zcl_dh_reg=>apply_attach( iv_reg = c_out iv_doc = c_doc_o iv_main = abap_true iv_now = c_now ).
    SELECT SINGLE value_c FROM zdh_index WHERE doc_id = @c_doc_o AND fieldname = 'REGNO' INTO @DATA(lv_no).
    cl_abap_unit_assert=>assert_equals( act = lv_no exp = 'GDN-2026-001200' ).
    SELECT SINGLE value_c FROM zdh_index WHERE doc_id = @c_doc_o AND fieldname = 'REFNO' INTO @DATA(lv_ref).
    cl_abap_unit_assert=>assert_equals( act = lv_ref exp = 'GLN-2026-004530' ).
  ENDMETHOD.
  " ---------------------------------------------------------------- Rol evrak izinleri
  METHOD grant_reg.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    CONSTANTS lc_role TYPE zdh_uuid VALUE '000000000000000000000000000000B1'.
    lt_ur = VALUE #( ( uname = sy-uname role_id = lc_role org_id = c_org ) ).
    lt_app = VALUE #( FOR lv_c IN iv_codes ( role_id = lc_role area = 'REG' code = lv_c value = 1 ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD create_in.
    TRY.
        zcl_dh_reg=>check_create( VALUE #( dir = iv_dir party = 'Kurum' subject = 'Konu' org_id = c_org
                                           rtype = 'RY' channel = 'K' ) ).
      CATCH zcx_dh INTO rx.
    ENDTRY.
  ENDMETHOD.

  METHOD reg_legacy_without_rows.
    " Rolünde REG satırı olmayan kişi: birim UP yeter (Review Focus 5).
    cl_abap_unit_assert=>assert_not_bound( create_in( 'I' ) ).
    cl_abap_unit_assert=>assert_not_bound( create_in( 'O' ) ).
  ENDMETHOD.

  METHOD reg_incoming_needs_i.
    grant_reg( VALUE #( ( `O` ) ) ).
    expect( ix = create_in( 'I' ) iv_msgno = '040' ).
  ENDMETHOD.

  METHOD reg_outgoing_with_o_ok.
    grant_reg( VALUE #( ( `O` ) ) ).
    cl_abap_unit_assert=>assert_not_bound( create_in( 'O' ) ).
  ENDMETHOD.

  METHOD reg_route_needs_h.
    reg( iv_id = c_in iv_dir = 'I' iv_status = 'H' iv_no = 'GLN-2026-004530' iv_resp = 'ALICE' ).
    grant_reg( VALUE #( ( `I` ) ( `O` ) ) ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_in iv_action = `route` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD reg_delete_needs_x.
    reg( iv_id = c_new iv_dir = 'O' iv_status = 'D' ).
    grant_reg( VALUE #( ( `O` ) ( `H` ) ) ).
    TRY.
        zcl_dh_reg=>check_action( iv_reg = c_new iv_action = `delete` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.
ENDCLASS.

"! Görünürlük (Review Focus 3): ZI_DH_RegVisible — birim kapsamı + gizlilik + tür; sorumlu ve kaydeden her zaman.
CLASS ltcl_visible DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_org2 TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_reg  TYPE zdh_uuid VALUE '0000000000000000000000000000E001'.
    CLASS-DATA go_cds TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS users
      IMPORTING iv_org    TYPE zdh_uuid
                iv_conf   TYPE zdh_conf_level
      RETURNING VALUE(rt) TYPE string_table.
    METHODS other_unit_not_visible FOR TESTING.
    METHODS conf_level_hides FOR TESTING.
    METHODS resp_always_sees FOR TESTING.
    METHODS outgoing_needs_out_type FOR TESTING.
    METHODS app IMPORTING iv_user TYPE syuname iv_conf TYPE i iv_all TYPE i.
    METHODS reg_rows_without_g_hide_conf FOR TESTING.
    METHODS reg_g_sees_conf FOR TESTING.
    METHODS reg_rows_low_conf_visible FOR TESTING.
    METHODS reg_a_sees_other_units FOR TESTING.
    METHODS reg_a_without_g_hides_conf FOR TESTING.
    METHODS reg_a_needs_rd FOR TESTING.
ENDCLASS.

CLASS ltcl_visible IMPLEMENTATION.
  METHOD class_setup.
    go_cds = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_REGVISIBLE' ).
  ENDMETHOD.

  METHOD class_teardown.
    go_cds->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_cds->clear_doubles( ).
    lt_scope = VALUE #( action = 'RD' orgid = c_org
                        ( uname = 'READER' doctype = 'ZEV_IN' conflevel = '2' )
                        ( uname = 'LOWCONF' doctype = 'ZEV_IN' conflevel = '1' )
                        ( uname = 'ALLTYPES' doctype = '*' conflevel = '4' ) ).
    go_cds->insert_test_data( lt_scope ).
  ENDMETHOD.

  METHOD users.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = c_reg dir = 'I' status = 'H' org_id = iv_org conf_level = iv_conf
                        resp = 'RESPUSER' created_by = 'CLERK' ) ).
    go_cds->insert_test_data( lt_reg ).
    SELECT uname FROM zi_dh_regvisible WHERE regid = @c_reg ORDER BY uname INTO TABLE @rt.
  ENDMETHOD.

  METHOD other_unit_not_visible.
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org2 iv_conf = '0' )
                                        exp = VALUE string_table( ( `CLERK` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD conf_level_hides.
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org iv_conf = '2' )
                                        exp = VALUE string_table( ( `ALLTYPES` ) ( `CLERK` ) ( `READER` )
                                                                  ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD resp_always_sees.
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org iv_conf = '4' )
                                        exp = VALUE string_table( ( `ALLTYPES` ) ( `CLERK` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD outgoing_needs_out_type.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    lt_reg = VALUE #( ( reg_id = c_reg dir = 'O' status = 'P' org_id = c_org conf_level = '0'
                        created_by = 'CLERK' ) ).
    go_cds->insert_test_data( lt_reg ).
    SELECT uname FROM zi_dh_regvisible WHERE regid = @c_reg ORDER BY uname INTO TABLE @DATA(lt_users).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_users ) exp = 2 ). " ALLTYPES, CLERK
  ENDMETHOD.

  METHOD app.
    DATA lt_app TYPE STANDARD TABLE OF zi_dh_userregapp WITH EMPTY KEY.
    lt_app = VALUE #( ( uname = iv_user seeconf = iv_conf seeall = iv_all ) ).
    go_cds->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD reg_rows_without_g_hide_conf.
    " C3 (Ruling 5): rolünde evrak (REG) satırı olan kişi G olmadan gizli (2+) evrakı görmez; satırı olmayan eskisi gibi.
    app( iv_user = 'READER' iv_conf = 0 iv_all = 0 ).
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org iv_conf = '2' )
                                        exp = VALUE string_table( ( `ALLTYPES` ) ( `CLERK` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD reg_g_sees_conf.
    app( iv_user = 'READER' iv_conf = 1 iv_all = 0 ).
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org iv_conf = '2' )
                                        exp = VALUE string_table( ( `ALLTYPES` ) ( `CLERK` ) ( `READER` )
                                                                  ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD reg_rows_low_conf_visible.
    app( iv_user = 'READER' iv_conf = 0 iv_all = 0 ).
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org iv_conf = '1' )
                                        exp = VALUE string_table( ( `ALLTYPES` ) ( `CLERK` ) ( `LOWCONF` )
                                                                  ( `READER` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD reg_a_sees_other_units.
    " A: kapsamı dışındaki birimin evrakı da görünür (türde RD ve gizlilik seviyesi yine aranır).
    app( iv_user = 'READER' iv_conf = 0 iv_all = 1 ).
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org2 iv_conf = '1' )
                                        exp = VALUE string_table( ( `CLERK` ) ( `READER` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD reg_a_without_g_hides_conf.
    app( iv_user = 'READER' iv_conf = 0 iv_all = 1 ).
    cl_abap_unit_assert=>assert_equals( act = users( iv_org = c_org2 iv_conf = '2' )
                                        exp = VALUE string_table( ( `CLERK` ) ( `RESPUSER` ) ) ).
  ENDMETHOD.

  METHOD reg_a_needs_rd.
    " A türde okuma iznini vermez: READER'ın ZEV_OUT okuma izni yok.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg WITH EMPTY KEY.
    app( iv_user = 'READER' iv_conf = 1 iv_all = 1 ).
    lt_reg = VALUE #( ( reg_id = c_reg dir = 'O' status = 'P' org_id = c_org2 conf_level = '0'
                        created_by = 'CLERK' ) ).
    go_cds->insert_test_data( lt_reg ).
    SELECT uname FROM zi_dh_regvisible WHERE regid = @c_reg ORDER BY uname INTO TABLE @DATA(lt_users).
    cl_abap_unit_assert=>assert_equals( act = lt_users exp = VALUE string_table( ( `CLERK` ) ) ).
  ENDMETHOD.
ENDCLASS.

"! C3: kişinin geçerli rollerindeki evrak (REG) izinleri — G ve A rollerin birleşimi; satırı yoksa kişi listede yok.
CLASS ltcl_reg_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_r1 TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_r2 TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_r3 TYPE zdh_uuid VALUE '000000000000000000000000000000B3'.
    CLASS-DATA go_cds TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS union_over_roles FOR TESTING.
    METHODS other_area_no_row FOR TESTING.
    METHODS expired_role_ignored FOR TESTING.
    METHODS locked_user_no_row FOR TESTING.
ENDCLASS.

CLASS ltcl_reg_app IMPLEMENTATION.
  METHOD class_setup.
    go_cds = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_USERREGAPP' ).
  ENDMETHOD.

  METHOD class_teardown.
    go_cds->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    go_cds->clear_doubles( ).
    lt_app = VALUE #( ( role_id = c_r1 area = 'REG' code = 'G' value = 1 )
                      ( role_id = c_r1 area = 'REG' code = 'I' value = 1 )
                      ( role_id = c_r2 area = 'REG' code = 'A' value = 1 )
                      ( role_id = c_r3 area = 'SHARE' code = 'INT' value = 1 ) ).
    go_cds->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD union_over_roles.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( uname = 'ALICE' ( role_id = c_r1 ) ( role_id = c_r2 ) ).
    go_cds->insert_test_data( lt_ur ).
    SELECT SINGLE seeconf, seeall FROM zi_dh_userregapp WHERE uname = 'ALICE' INTO @DATA(ls_app).
    cl_abap_unit_assert=>assert_equals( act = ls_app-seeconf exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_app-seeall exp = 1 ).
  ENDMETHOD.

  METHOD other_area_no_row.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = 'BOB' role_id = c_r3 ) ).
    go_cds->insert_test_data( lt_ur ).
    SELECT COUNT(*) FROM zi_dh_userregapp WHERE uname = 'BOB' INTO @DATA(lv_n).
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 0 ).
  ENDMETHOD.

  METHOD expired_role_ignored.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( uname = 'ALICE' ( role_id = c_r1 valid_to = '20000101' ) ( role_id = c_r2 ) ).
    go_cds->insert_test_data( lt_ur ).
    SELECT SINGLE seeconf, seeall FROM zi_dh_userregapp WHERE uname = 'ALICE' INTO @DATA(ls_app).
    cl_abap_unit_assert=>assert_equals( act = ls_app-seeconf exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_app-seeall exp = 1 ).
  ENDMETHOD.

  METHOD locked_user_no_row.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_lock TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = 'ALICE' role_id = c_r1 ) ).
    lt_lock = VALUE #( ( uname = 'ALICE' locked_by = 'ADMIN' ) ).
    go_cds->insert_test_data( lt_ur ).
    go_cds->insert_test_data( lt_lock ).
    SELECT COUNT(*) FROM zi_dh_userregapp WHERE uname = 'ALICE' INTO @DATA(lv_n).
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 0 ).
  ENDMETHOD.
ENDCLASS.

"! KPI hesabı (Ruling 12): yalnız verilen (görünür) satırlardan.
CLASS ltcl_kpi DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS kpi_counts FOR TESTING.
ENDCLASS.

CLASS ltcl_kpi IMPLEMENTATION.
  METHOD kpi_counts.
    " Bugün 2026-12-03 Perşembe; hafta 30.11–06.12.
    DATA(ls_kpi) = zcl_dh_reg=>kpi( iv_today = '20261203' it_rows = VALUE #(
      ( dir = 'I' reg_date = '20261203' status = 'H' due_date = '20261210' )
      ( dir = 'I' reg_date = '20261203' status = 'W' due_date = '20261204' )
      ( dir = 'I' reg_date = '20261202' status = 'H' due_date = '20261124' )
      ( dir = 'I' reg_date = '20261202' status = 'W' due_date = '20261201' )
      ( dir = 'I' reg_date = '20261120' status = 'C' due_date = '20261121' )
      ( dir = 'I' reg_date = '20261203' status = 'D' )
      ( dir = 'O' reg_date = '20261201' status = 'S' )
      ( dir = 'O' reg_date = '20261202' status = 'P' )
      ( dir = 'O' reg_date = '20261130' status = 'S' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-today_in exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-yesterday_in exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-waiting exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-due_this_week exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-overdue exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-oldest_overdue_days exp = 9 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-month_out exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-pending_out exp = 1 ).
  ENDMETHOD.
ENDCLASS.
