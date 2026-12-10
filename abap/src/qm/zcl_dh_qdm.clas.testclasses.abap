"! Kalite kuralları (plan M6 Task 2): OSQL dublörleriyle; e-posta kapalı.
CLASS ltcl_qdm DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_sub  TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_org3 TYPE zdh_uuid VALUE '000000000000000000000000000000A3',
               c_role TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_rol2 TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_doc2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_hide TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_q1   TYPE zdh_uuid VALUE '0000000000000000000000000000C001',
               c_q2   TYPE zdh_uuid VALUE '0000000000000000000000000000C002',
               c_cr   TYPE zdh_uuid VALUE '0000000000000000000000000000E001',
               c_now  TYPE timestampl VALUE '20261204100000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS qdoc
      IMPORTING iv_id     TYPE zdh_uuid DEFAULT c_q1
                iv_status TYPE zdh_qdoc_status
                iv_rev    TYPE i DEFAULT 1
                iv_eff    TYPE d OPTIONAL
                iv_cr     TYPE zdh_uuid OPTIONAL
                iv_ack    TYPE abap_bool DEFAULT abap_true
                iv_doc    TYPE zdh_uuid DEFAULT c_doc
                iv_org    TYPE zdh_uuid DEFAULT c_org.
    METHODS dist.
    METHODS cr IMPORTING iv_status TYPE zdh_qcr_status iv_by TYPE syuname DEFAULT 'REQ'.
    METHODS row IMPORTING iv_id TYPE zdh_uuid DEFAULT c_q1 RETURNING VALUE(rs) TYPE zdh_qdoc.
    METHODS expect IMPORTING ix TYPE REF TO zcx_dh iv_msgno TYPE symsgno.
    METHODS next_review_12_months FOR TESTING.
    METHODS next_review_month_end FOR TESTING.
    METHODS release_first_keeps_rev FOR TESTING RAISING zcx_dh.
    METHODS release_increments_and_closes FOR TESTING RAISING zcx_dh.
    METHODS release_ack_once_per_person FOR TESTING RAISING zcx_dh.
    METHODS release_no_ack_unless_required FOR TESTING RAISING zcx_dh.
    METHODS release_completes_cr FOR TESTING RAISING zcx_dh.
    METHODS release_from_e_140 FOR TESTING.
    METHODS start_revision_e_to_r FOR TESTING RAISING zcx_dh.
    METHODS reviewed_moves_next FOR TESTING RAISING zcx_dh.
    METHODS withdraw_needs_reason_147 FOR TESTING.
    METHODS remind_counts_pending FOR TESTING RAISING zcx_dh.
    METHODS action_without_ch_040 FOR TESTING.
    METHODS cr_number_and_notifies_manager FOR TESTING RAISING zcx_dh.
    METHODS cr_on_withdrawn_140 FOR TESTING.
    METHODS cr_accept_starts_revision FOR TESTING RAISING zcx_dh.
    METHODS cr_reject_needs_note_147 FOR TESTING.
    METHODS cr_reject_notifies_requester FOR TESTING RAISING zcx_dh.
    METHODS ack_other_user_148 FOR TESTING.
    METHODS ack_twice_140 FOR TESTING.
    METHODS ack_sets_time FOR TESTING RAISING zcx_dh.
    METHODS create_duplicate_code_146 FOR TESTING.
    METHODS create_invisible_doc_150 FOR TESTING.
    METHODS create_ok FOR TESTING RAISING zcx_dh.
    METHODS on_final_releases_linked FOR TESTING RAISING zcx_dh.
    METHODS release_count_matches_dist FOR TESTING.
    METHODS pending_count_current_rev FOR TESTING.
    METHODS release_drops_old_pending FOR TESTING RAISING zcx_dh.
    METHODS release_closes_all_accepted FOR TESTING RAISING zcx_dh.
    METHODS withdraw_drops_pending_crs FOR TESTING RAISING zcx_dh.
    METHODS withdraw_notifies_requesters FOR TESTING RAISING zcx_dh.
    METHODS dist_role_skips_expired FOR TESTING.
    METHODS dist_unit_home_user FOR TESTING.
    METHODS dist_unit_skips_locked FOR TESTING.
ENDCLASS.

CLASS ltcl_qdm IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_QDOC' ) ( 'ZDH_QREV' ) ( 'ZDH_QDIST' ) ( 'ZDH_QCR' ) ( 'ZDH_QACK' ) ( 'ZDH_USER_ROLE' )
      ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_CONFIG' ) ( 'ZDH_NUM' ) ( 'ZDH_NOTIF' ) ( 'ZDH_DOC' )
      ( 'ZDH_DOC_GRANT' ) ( 'ZDH_AUDIT' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_USERSCOPE' )
      ( 'ZI_DH_ROLECOVER' ) ( 'ZDH_USER' ) ( 'ZDH_USER_LOCK' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_qdm=>set_no_mail( abap_true ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'HQ-KAL' manager = 'MGR' )
                      ( org_id = c_sub kind = 'U' code = 'HQ-KAL-1' parent_id = c_org )
                      ( org_id = c_org3 kind = 'U' code = 'EN-SA' manager = 'MGR3' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_org org_id = c_org depth = 0 )
                       ( ancestor_id = c_sub org_id = c_sub depth = 0 )
                       ( ancestor_id = c_org org_id = c_sub depth = 1 )
                       ( ancestor_id = c_org3 org_id = c_org3 depth = 0 ) ).
    " ALICE rol ve birim üzerinden iki kez listede; BOB ve CAROL alt birimde; DAVE kişi olarak.
    lt_ur = VALUE #( ( uname = 'ALICE' role_id = c_role org_id = c_org )
                     ( uname = 'BOB' role_id = c_rol2 org_id = c_sub )
                     ( uname = 'CAROL' role_id = c_role org_id = c_sub )
                     ( uname = 'ZED' role_id = c_rol2 org_id = c_org3 ) ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'QM' org_id = c_org status = 'A' cur_ver = 1 )
                      ( doc_id = c_doc2 doctype = 'QM' org_id = c_org status = 'A' cur_ver = 1 )
                      ( doc_id = c_hide doctype = 'QM' org_id = c_org3 status = 'A' cur_ver = 1 ) ).
    lt_vis = VALUE #( uname = sy-uname ( docid = c_doc ) ( docid = c_doc2 ) ).
    lt_scope = VALUE #( uname = sy-uname orgid = c_org doctype = 'QM' conflevel = '4'
                        ( action = 'RD' ) ( action = 'UP' ) ( action = 'CH' ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_scope ).
    " ZI_DH_RoleCover'ın lt_ur için verdiği satırlar (B kapsamı, alt birim yok).
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    lt_cover = VALUE #( ( uname = 'ALICE' roleid = c_role orgid = c_org )
                        ( uname = 'BOB' roleid = c_rol2 orgid = c_sub )
                        ( uname = 'CAROL' roleid = c_role orgid = c_sub )
                        ( uname = 'ZED' roleid = c_rol2 orgid = c_org3 ) ).
    go_env->insert_test_data( lt_cover ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_qdm=>set_no_mail( abap_false ).
  ENDMETHOD.

  METHOD qdoc.
    DATA lt_q TYPE STANDARD TABLE OF zdh_qdoc WITH EMPTY KEY.
    lt_q = VALUE #( ( qdoc_id = iv_id code = COND #( WHEN iv_id = c_q1 THEN 'PR-KYS-001' ELSE 'PR-KYS-009' ) doc_id = iv_doc cat = 'PR' org_id = iv_org
                      rev = iv_rev status = iv_status eff_date = iv_eff review_months = 12
                      next_review = COND #( WHEN iv_eff IS NOT INITIAL THEN zcl_dh_qdm=>next_review( iv_from = iv_eff
                                                                                                   iv_months = 12 ) )
                      ack_req = iv_ack cr_id = iv_cr owner = 'OWNER' ) ).
    go_env->insert_test_data( lt_q ).
  ENDMETHOD.

  METHOD dist.
    DATA lt_d TYPE STANDARD TABLE OF zdh_qdist WITH EMPTY KEY.
    lt_d = VALUE #( qdoc_id = c_q1
                    ( dist_id = '000000000000000000000000000000F1' kind = 'R' who = c_role ack_req = abap_true )
                    ( dist_id = '000000000000000000000000000000F2' kind = 'U' who = c_org ack_req = abap_true )
                    ( dist_id = '000000000000000000000000000000F3' kind = 'K' who = 'DAVE' ack_req = abap_true )
                    ( dist_id = '000000000000000000000000000000F4' kind = 'K' who = 'EVE' ack_req = abap_false ) ).
    go_env->insert_test_data( lt_d ).
  ENDMETHOD.

  METHOD cr.
    DATA lt_c TYPE STANDARD TABLE OF zdh_qcr WITH EMPTY KEY.
    lt_c = VALUE #( ( cr_id = c_cr cr_no = 'DDT-2026-0009' qdoc_id = c_q1 reason = 'M' prio = 'H'
                      status = iv_status text = 'Eşikler güncellenmeli' created_by = iv_by ) ).
    go_env->insert_test_data( lt_c ).
  ENDMETHOD.

  METHOD row.
    SELECT SINGLE * FROM zdh_qdoc WHERE qdoc_id = @iv_id INTO @rs.
  ENDMETHOD.

  METHOD expect.
    cl_abap_unit_assert=>assert_bound( act = ix msg = |{ iv_msgno } bekleniyordu| ).
    cl_abap_unit_assert=>assert_equals( act = ix->if_t100_message~t100key-msgno exp = iv_msgno ).
  ENDMETHOD.

  METHOD next_review_12_months.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>next_review( iv_from = '20260312' iv_months = 12 )
                                        exp = '20270312' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>next_review( iv_from = '20261205' iv_months = 24 )
                                        exp = '20281205' ).
  ENDMETHOD.

  METHOD next_review_month_end.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>next_review( iv_from = '20260131' iv_months = 1 )
                                        exp = '20260228' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>next_review( iv_from = '20271130' iv_months = 3 )
                                        exp = '20280229' ).
  ENDMETHOD.

  METHOD release_first_keeps_rev.
    qdoc( iv_status = 'T' iv_rev = 1 iv_ack = abap_false ).
    zcl_dh_qdm=>check_doc_action( iv_qdoc = c_q1 iv_action = `release` ).
    zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `İlk yayın` iv_now = c_now ).
    DATA(ls_q) = row( ).
    cl_abap_unit_assert=>assert_equals( act = ls_q-rev exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_q-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_q-eff_date exp = '20261205' ).
    cl_abap_unit_assert=>assert_equals( act = ls_q-next_review exp = '20271205' ).
    SELECT SINGLE summary FROM zdh_qrev WHERE qdoc_id = @c_q1 AND rev = 1 INTO @DATA(lv_sum).
    cl_abap_unit_assert=>assert_equals( act = lv_sum exp = 'İlk yayın' ).
  ENDMETHOD.

  METHOD release_increments_and_closes.
    DATA lt_rev TYPE STANDARD TABLE OF zdh_qrev WITH EMPTY KEY.
    qdoc( iv_status = 'R' iv_rev = 4 iv_eff = '20260312' iv_ack = abap_false ).
    lt_rev = VALUE #( ( qdoc_id = c_q1 rev = 4 eff_from = '20260312' summary = 'Rev 4' ) ).
    go_env->insert_test_data( lt_rev ).
    zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `Kalıp temizliği` iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( )-rev exp = 5 ).
    SELECT SINGLE eff_to FROM zdh_qrev WHERE qdoc_id = @c_q1 AND rev = 4 INTO @DATA(lv_to).
    cl_abap_unit_assert=>assert_equals( act = lv_to exp = '20261205' ).
    SELECT SINGLE eff_from, eff_to FROM zdh_qrev WHERE qdoc_id = @c_q1 AND rev = 5 INTO @DATA(ls_new).
    cl_abap_unit_assert=>assert_equals( act = ls_new-eff_from exp = '20261205' ).
    cl_abap_unit_assert=>assert_initial( ls_new-eff_to ).
  ENDMETHOD.

  METHOD release_ack_once_per_person.
    qdoc( iv_status = 'R' iv_rev = 4 iv_eff = '20260312' ).
    dist( ).
    DATA(lv_count) = zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `x` iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 4 ).
    SELECT uname, due_date, status FROM zdh_qack WHERE qdoc_id = @c_q1 AND rev = 5 ORDER BY uname
      INTO TABLE @DATA(lt_ack).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_ack ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt_ack[ 1 ]-uname exp = 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = lt_ack[ 4 ]-uname exp = 'DAVE' ).
    cl_abap_unit_assert=>assert_equals( act = lt_ack[ 1 ]-due_date exp = '20261212' ).
    cl_abap_unit_assert=>assert_equals( act = lt_ack[ 1 ]-status exp = 'P' ).
    SELECT COUNT(*) FROM zdh_notif WHERE kind = 'ACK' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_equals( act = lv_notif exp = 4 ).
  ENDMETHOD.

  METHOD release_no_ack_unless_required.
    qdoc( iv_status = 'T' iv_ack = abap_false ).
    dist( ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `x` iv_now = c_now )
      exp = 0 ).
    SELECT COUNT(*) FROM zdh_qack INTO @DATA(lv_n).
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 0 ).
  ENDMETHOD.

  METHOD release_completes_cr.
    qdoc( iv_status = 'R' iv_rev = 2 iv_eff = '20260605' iv_cr = c_cr iv_ack = abap_false ).
    cr( 'A' ).
    zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `x` iv_now = c_now ).
    SELECT SINGLE status FROM zdh_qcr WHERE cr_id = @c_cr INTO @DATA(lv_st).
    cl_abap_unit_assert=>assert_equals( act = lv_st exp = 'C' ).
    cl_abap_unit_assert=>assert_initial( row( )-cr_id ).
  ENDMETHOD.

  METHOD release_from_e_140.
    qdoc( iv_status = 'E' iv_eff = '20260312' ).
    TRY.
        zcl_dh_qdm=>check_doc_action( iv_qdoc = c_q1 iv_action = `release` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '140' ).
  ENDMETHOD.

  METHOD start_revision_e_to_r.
    qdoc( iv_status = 'E' iv_eff = '20260312' ).
    zcl_dh_qdm=>check_doc_action( iv_qdoc = c_q1 iv_action = `startRevision` ).
    zcl_dh_qdm=>apply_start_revision( iv_qdoc = c_q1 iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( )-status exp = 'R' ).
  ENDMETHOD.

  METHOD reviewed_moves_next.
    qdoc( iv_status = 'E' iv_eff = '20251202' ).
    zcl_dh_qdm=>apply_reviewed( iv_qdoc = c_q1 iv_today = '20261204' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( )-next_review exp = '20271204' ).
  ENDMETHOD.

  METHOD withdraw_needs_reason_147.
    TRY.
        zcl_dh_qdm=>check_note( `` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '147' ).
  ENDMETHOD.

  METHOD remind_counts_pending.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    qdoc( iv_status = 'E' iv_rev = 6 iv_eff = '20251202' ).
    lt_ack = VALUE #( qdoc_id = c_q1 due_date = '20261209'
                      ( rev = 6 uname = 'ALICE' status = 'P' ) ( rev = 6 uname = 'BOB' status = 'D' )
                      ( rev = 5 uname = 'CAROL' status = 'P' ) ( rev = 6 uname = 'DAVE' status = 'P' ) ).
    go_env->insert_test_data( lt_ack ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>apply_remind( c_q1 ) exp = 2 ).
  ENDMETHOD.

  METHOD action_without_ch_040.
    qdoc( iv_status = 'E' iv_eff = '20260312' iv_doc = c_hide iv_org = c_org3 ).
    TRY.
        zcl_dh_qdm=>check_doc_action( iv_qdoc = c_q1 iv_action = `startRevision` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '040' ).
  ENDMETHOD.

  METHOD cr_number_and_notifies_manager.
    qdoc( iv_status = 'E' iv_eff = '20260312' ).
    cr( 'N' ).
    UPDATE zdh_qcr SET cr_no = @space WHERE cr_id = @c_cr.
    zcl_dh_qdm=>apply_cr_create( iv_cr = c_cr iv_today = '20261204' iv_now = c_now ).
    SELECT SINGLE cr_no, status FROM zdh_qcr WHERE cr_id = @c_cr INTO @DATA(ls_cr).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-cr_no exp = 'DDT-2026-0001' ).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-status exp = 'N' ).
    SELECT SINGLE @abap_true FROM zdh_notif WHERE uname = 'MGR' AND kind = 'CR' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_true( lv_notif ).
  ENDMETHOD.

  METHOD cr_on_withdrawn_140.
    qdoc( iv_status = 'W' iv_eff = '20240201' ).
    TRY.
        zcl_dh_qdm=>check_cr_create( VALUE #( qdoc_id = c_q1 reason = 'D' prio = 'N' text = 'x' ) ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '140' ).
  ENDMETHOD.

  METHOD cr_accept_starts_revision.
    qdoc( iv_status = 'E' iv_eff = '20251202' ).
    cr( 'N' ).
    zcl_dh_qdm=>check_cr_decide( iv_cr = c_cr iv_action = `accept` iv_note = `` ).
    zcl_dh_qdm=>apply_cr_accept( iv_cr = c_cr iv_note = `` iv_now = c_now ).
    SELECT SINGLE status, dec_by FROM zdh_qcr WHERE cr_id = @c_cr INTO @DATA(ls_cr).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-dec_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = row( )-status exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = row( )-cr_id exp = c_cr ).
  ENDMETHOD.

  METHOD cr_reject_needs_note_147.
    qdoc( iv_status = 'E' iv_eff = '20251202' ).
    cr( 'N' ).
    TRY.
        zcl_dh_qdm=>check_cr_decide( iv_cr = c_cr iv_action = `reject` iv_note = `` ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '147' ).
  ENDMETHOD.

  METHOD cr_reject_notifies_requester.
    qdoc( iv_status = 'E' iv_eff = '20251202' ).
    cr( 'N' ).
    zcl_dh_qdm=>apply_cr_reject( iv_cr = c_cr iv_note = `Unvan zaten güncel` iv_now = c_now ).
    SELECT SINGLE status, dec_note FROM zdh_qcr WHERE cr_id = @c_cr INTO @DATA(ls_cr).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-status exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-dec_note exp = 'Unvan zaten güncel' ).
    SELECT SINGLE @abap_true FROM zdh_notif WHERE uname = 'REQ' AND kind = 'CR' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_true( lv_notif ).
    cl_abap_unit_assert=>assert_equals( act = row( )-status exp = 'E' ).
  ENDMETHOD.

  METHOD ack_other_user_148.
    TRY.
        zcl_dh_qdm=>check_ack( iv_qdoc = c_q1 iv_rev = 6 iv_uname = 'ALICE' ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '148' ).
  ENDMETHOD.

  METHOD ack_twice_140.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    lt_ack = VALUE #( ( qdoc_id = c_q1 rev = 6 uname = sy-uname status = 'D' ) ).
    go_env->insert_test_data( lt_ack ).
    TRY.
        zcl_dh_qdm=>check_ack( iv_qdoc = c_q1 iv_rev = 6 iv_uname = sy-uname ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '140' ).
  ENDMETHOD.

  METHOD ack_sets_time.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    lt_ack = VALUE #( ( qdoc_id = c_q1 rev = 6 uname = sy-uname status = 'P' due_date = '20261209' ) ).
    go_env->insert_test_data( lt_ack ).
    zcl_dh_qdm=>check_ack( iv_qdoc = c_q1 iv_rev = 6 iv_uname = sy-uname ).
    zcl_dh_qdm=>apply_ack( iv_qdoc = c_q1 iv_rev = 6 iv_uname = sy-uname iv_now = c_now ).
    SELECT SINGLE status, ack_at FROM zdh_qack WHERE qdoc_id = @c_q1 AND uname = @sy-uname INTO @DATA(ls_ack).
    cl_abap_unit_assert=>assert_equals( act = ls_ack-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ack-ack_at exp = c_now ).
  ENDMETHOD.

  METHOD create_duplicate_code_146.
    qdoc( iv_status = 'E' iv_eff = '20260312' ).
    TRY.
        zcl_dh_qdm=>check_create( VALUE #( qdoc_id = c_q2 code = row( )-code doc_id = c_doc2 cat = 'PR' ) ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '146' ).
  ENDMETHOD.

  METHOD create_invisible_doc_150.
    TRY.
        zcl_dh_qdm=>check_create( VALUE #( qdoc_id = c_q2 code = 'PR-KYS-002' doc_id = c_hide cat = 'PR' ) ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '150' ).
  ENDMETHOD.

  METHOD create_ok.
    qdoc( iv_status = 'E' iv_eff = '20260312' ).
    zcl_dh_qdm=>check_create( VALUE #( qdoc_id = c_q2 code = 'PR-KYS-002' doc_id = c_doc2 cat = 'PR' ) ).
  ENDMETHOD.

  METHOD on_final_releases_linked.
    qdoc( iv_status = 'R' iv_rev = 2 iv_eff = '20260605' iv_cr = c_cr iv_ack = abap_false ).
    cr( 'A' ).
    zcl_dh_qdm=>on_final( iv_doc = c_doc iv_today = '20261205' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = row( )-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = row( )-rev exp = 3 ).
    SELECT SINGLE summary FROM zdh_qrev WHERE qdoc_id = @c_q1 AND rev = 3 INTO @DATA(lv_sum).
    cl_abap_unit_assert=>assert_equals( act = lv_sum exp = 'Eşikler güncellenmeli' ).
  ENDMETHOD.

  METHOD release_count_matches_dist.
    qdoc( iv_status = 'R' iv_rev = 4 iv_eff = '20260312' ).
    dist( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>release_count( c_q1 ) exp = 4 ).
    UPDATE zdh_qdoc SET ack_req = @abap_false WHERE qdoc_id = @c_q1.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>release_count( c_q1 ) exp = 0 ).
  ENDMETHOD.

  METHOD pending_count_current_rev.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    qdoc( iv_status = 'E' iv_rev = 6 iv_eff = '20251202' ).
    lt_ack = VALUE #( qdoc_id = c_q1 due_date = '20261209'
                      ( rev = 6 uname = 'ALICE' status = 'P' ) ( rev = 6 uname = 'BOB' status = 'D' )
                      ( rev = 5 uname = 'CAROL' status = 'P' ) ).
    go_env->insert_test_data( lt_ack ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_qdm=>pending_count( c_q1 ) exp = 1 ).
  ENDMETHOD.
  "! Son inceleme 1: yeni revizyon yayınlanınca eski revizyonun bekleyen onayları düşer, onaylananlar kalır.
  METHOD release_drops_old_pending.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    qdoc( iv_status = 'R' iv_rev = 5 iv_eff = '20260312' iv_ack = abap_false ).
    lt_ack = VALUE #( qdoc_id = c_q1 rev = 5 due_date = '20260319'
                      ( uname = sy-uname status = 'P' ) ( uname = 'BOB' status = 'D' ) ).
    go_env->insert_test_data( lt_ack ).
    zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `x` iv_now = c_now ).
    SELECT uname FROM zdh_qack WHERE qdoc_id = @c_q1 INTO TABLE @DATA(lt_left).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_left ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_left[ 1 ]-uname exp = 'BOB' ).
    TRY.
        zcl_dh_qdm=>check_ack( iv_qdoc = c_q1 iv_rev = 5 iv_uname = sy-uname ).
      CATCH zcx_dh INTO DATA(lx).
    ENDTRY.
    expect( ix = lx iv_msgno = '140' ).
  ENDMETHOD.

  "! Son inceleme 2: bağlı olmayan kabul edilmiş talepler de yayınla tamamlanır.
  METHOD release_closes_all_accepted.
    DATA lt_c TYPE STANDARD TABLE OF zdh_qcr WITH EMPTY KEY.
    qdoc( iv_status = 'R' iv_rev = 2 iv_eff = '20260605' iv_cr = c_cr iv_ack = abap_false ).
    cr( 'A' ).
    lt_c = VALUE #( ( cr_id = '0000000000000000000000000000E002' cr_no = 'DDT-2026-0010' qdoc_id = c_q1
                      reason = 'I' prio = 'N' status = 'A' text = 'İkinci' created_by = 'REQ' )
                    ( cr_id = '0000000000000000000000000000E003' cr_no = 'DDT-2026-0011' qdoc_id = c_q1
                      reason = 'I' prio = 'N' status = 'N' text = 'Yeni' created_by = 'REQ' ) ).
    go_env->insert_test_data( lt_c ).
    zcl_dh_qdm=>apply_release( iv_qdoc = c_q1 iv_eff = '20261205' iv_summary = `x` iv_now = c_now ).
    SELECT cr_id, status FROM zdh_qcr WHERE qdoc_id = @c_q1 ORDER BY cr_id INTO TABLE @DATA(lt_st).
    cl_abap_unit_assert=>assert_equals( act = lt_st[ 1 ]-status exp = 'C' ).
    cl_abap_unit_assert=>assert_equals( act = lt_st[ 2 ]-status exp = 'C' ).
    cl_abap_unit_assert=>assert_equals( act = lt_st[ 3 ]-status exp = 'N' ).
  ENDMETHOD.

  "! Son inceleme 1–2: geri çekmede bekleyen onaylar düşer, açık talepler gerekçeyle reddedilir.
  METHOD withdraw_drops_pending_crs.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    qdoc( iv_status = 'E' iv_rev = 3 iv_eff = '20260312' ).
    cr( 'N' ).
    lt_ack = VALUE #( qdoc_id = c_q1 rev = 3 due_date = '20260319'
                      ( uname = 'ALICE' status = 'P' ) ( uname = 'BOB' status = 'D' ) ).
    go_env->insert_test_data( lt_ack ).
    zcl_dh_qdm=>apply_withdraw( iv_qdoc = c_q1 iv_reason = `Yerine PR-KYS-002` iv_now = c_now ).
    SELECT COUNT(*) FROM zdh_qack WHERE qdoc_id = @c_q1 AND status = 'P' INTO @DATA(lv_p).
    cl_abap_unit_assert=>assert_equals( act = lv_p exp = 0 ).
    SELECT COUNT(*) FROM zdh_qack WHERE qdoc_id = @c_q1 AND status = 'D' INTO @DATA(lv_d).
    cl_abap_unit_assert=>assert_equals( act = lv_d exp = 1 ).
    SELECT SINGLE status, dec_note FROM zdh_qcr WHERE cr_id = @c_cr INTO @DATA(ls_cr).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-status exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = ls_cr-dec_note exp = 'Yerine PR-KYS-002' ).
  ENDMETHOD.

  METHOD withdraw_notifies_requesters.
    " C5: geri çekmede reddedilen açık talebin sahibine ret bildirimi (cr_reject gibi); kapanmış talebe gitmez.
    DATA lt_c TYPE STANDARD TABLE OF zdh_qcr WITH EMPTY KEY.
    qdoc( iv_status = 'E' iv_rev = 3 iv_eff = '20260312' ).
    cr( 'N' ).
    lt_c = VALUE #( qdoc_id = c_q1 reason = 'M' prio = 'L'
                    ( cr_id = '0000000000000000000000000000E002' cr_no = 'DDT-2026-0010' status = 'C' created_by = 'OLD' ) ).
    go_env->insert_test_data( lt_c ).
    zcl_dh_qdm=>apply_withdraw( iv_qdoc = c_q1 iv_reason = `Yerine PR-KYS-002` iv_now = c_now ).
    SELECT uname, kind FROM zdh_notif INTO TABLE @DATA(lt_notif).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_notif ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-uname exp = 'REQ' ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-kind exp = 'CR' ).
  ENDMETHOD.

  METHOD dist_role_skips_expired.
    " OLD'un rol ataması süresi geçmiş: kapsam görünümünde satırı yok.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = 'OLD' role_id = c_role org_id = c_org valid_to = '20200101' ) ).
    go_env->insert_test_data( lt_ur ).
    qdoc( iv_status = 'R' ).
    dist( ).
    DATA(lt_users) = zcl_dh_qdm=>resolve_dist( c_q1 ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_users[ table_line = `OLD` ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_users[ table_line = `ALICE` ] ) ) ).
  ENDMETHOD.

  METHOD dist_unit_home_user.
    " IVY'nin rolü yok; ana birimi alt birim (ZDH_USER): birim dağıtımına girer.
    DATA lt_user TYPE STANDARD TABLE OF zdh_user WITH EMPTY KEY.
    lt_user = VALUE #( ( uname = 'IVY' org_id = c_sub ) ).
    go_env->insert_test_data( lt_user ).
    qdoc( iv_status = 'R' ).
    dist( ).
    DATA(lt_users) = zcl_dh_qdm=>resolve_dist( c_q1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_users[ table_line = `IVY` ] ) ) ).
  ENDMETHOD.

  METHOD dist_unit_skips_locked.
    " BOB yalnız birim üzerinden listede; kilitlenince düşer.
    DATA lt_lock TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    lt_lock = VALUE #( ( uname = 'BOB' locked_by = 'ADMIN' ) ).
    go_env->insert_test_data( lt_lock ).
    qdoc( iv_status = 'R' ).
    dist( ).
    DATA(lt_users) = zcl_dh_qdm=>resolve_dist( c_q1 ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_users[ table_line = `BOB` ] ) ) ).
  ENDMETHOD.
ENDCLASS.

"! Görünürlük ve onay sayıları (plan M6 Ruling 4, 7): CDS test ortamıyla.
CLASS ltcl_cds DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_q1  TYPE zdh_uuid VALUE '0000000000000000000000000000C001'.
    CLASS-DATA go_vis TYPE REF TO if_cds_test_environment.
    CLASS-DATA go_cnt TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS visible_users
      IMPORTING iv_status TYPE zdh_qdoc_status
      RETURNING VALUE(rt) TYPE string_table.
    METHODS visible_follows_doc FOR TESTING.
    METHODS withdrawn_hidden_without_ch FOR TESTING.
    METHODS ack_count_current_rev FOR TESTING.
ENDCLASS.

CLASS ltcl_cds IMPLEMENTATION.
  METHOD class_setup.
    go_vis = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_QDOCVISIBLE' ).
    go_cnt = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_QACKCOUNT' ).
  ENDMETHOD.

  METHOD class_teardown.
    go_vis->destroy( ).
    go_cnt->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_ch TYPE STANDARD TABLE OF zi_dh_qdocch WITH EMPTY KEY.
    go_vis->clear_doubles( ).
    go_cnt->clear_doubles( ).
    lt_vis = VALUE #( docid = c_doc ( uname = 'READER' ) ( uname = 'EDITOR' ) ).
    lt_ch = VALUE #( ( qdocid = c_q1 uname = 'EDITOR' ) ).
    go_vis->insert_test_data( lt_vis ).
    go_vis->insert_test_data( lt_ch ).
  ENDMETHOD.

  METHOD visible_users.
    DATA lt_q TYPE STANDARD TABLE OF zdh_qdoc WITH EMPTY KEY.
    lt_q = VALUE #( ( qdoc_id = c_q1 code = 'PR-KYS-001' doc_id = c_doc status = iv_status rev = 1 ) ).
    go_vis->insert_test_data( lt_q ).
    SELECT uname FROM zi_dh_qdocvisible WHERE qdocid = @c_q1 ORDER BY uname INTO TABLE @rt.
  ENDMETHOD.

  METHOD visible_follows_doc.
    cl_abap_unit_assert=>assert_equals( act = visible_users( 'E' )
                                        exp = VALUE string_table( ( `EDITOR` ) ( `READER` ) ) ).
  ENDMETHOD.

  METHOD withdrawn_hidden_without_ch.
    cl_abap_unit_assert=>assert_equals( act = visible_users( 'W' )
                                        exp = VALUE string_table( ( `EDITOR` ) ) ).
  ENDMETHOD.

  METHOD ack_count_current_rev.
    DATA lt_q TYPE STANDARD TABLE OF zdh_qdoc WITH EMPTY KEY.
    DATA lt_ack TYPE STANDARD TABLE OF zdh_qack WITH EMPTY KEY.
    lt_q = VALUE #( ( qdoc_id = c_q1 code = 'PR-KYS-001' doc_id = c_doc status = 'E' rev = 6 ) ).
    " Geçmiş revizyon (5) sayılmaz; geciken: bekliyor ve son tarihi geçmiş.
    lt_ack = VALUE #( qdoc_id = c_q1
                      ( rev = 6 uname = 'A' status = 'D' due_date = '20200101' )
                      ( rev = 6 uname = 'B' status = 'P' due_date = '20200101' )
                      ( rev = 6 uname = 'C' status = 'P' due_date = '99991231' )
                      ( rev = 5 uname = 'D' status = 'P' due_date = '20200101' ) ).
    go_cnt->insert_test_data( lt_q ).
    go_cnt->insert_test_data( lt_ack ).
    SELECT SINGLE AckDone, AckTotal, AckLate FROM zi_dh_qackcount WHERE QdocId = @c_q1 INTO @DATA(ls_cnt).
    cl_abap_unit_assert=>assert_equals( act = ls_cnt-AckDone exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_cnt-AckTotal exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls_cnt-AckLate exp = 1 ).
  ENDMETHOD.
ENDCLASS.
