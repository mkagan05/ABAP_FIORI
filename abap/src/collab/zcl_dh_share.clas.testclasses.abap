"! Paylaşım kuralları, açılış değerlendirmesi, parola, tek kullanımlık kod, geçiş (plan M3 Task 3).
"! Tablolar ve yetki kapsamı OSQL dublörü; saat parametreyle verilir.
CLASS ltcl_share DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_pub   TYPE zdh_uuid VALUE '000000000000000000000000000000D0',
               c_int   TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_conf  TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_now   TYPE timestampl VALUE '20261209100000',
               c_week  TYPE timestampl VALUE '20261216100000',
               c_base  TYPE string VALUE `https://dochub.example.uz/sap/bc/zdh_share`.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS config IMPORTING iv_key TYPE csequence iv_value TYPE csequence.
    METHODS req
      IMPORTING iv_doc      TYPE zdh_uuid DEFAULT c_pub
                iv_kind     TYPE zdh_share_kind DEFAULT 'L'
                iv_to       TYPE string OPTIONAL
                iv_expires  TYPE timestampl DEFAULT c_week
                iv_password TYPE string OPTIONAL
                iv_max      TYPE i DEFAULT 10
                iv_otp      TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)   TYPE zcl_dh_share=>ty_req.
    METHODS create
      IMPORTING is_req      TYPE zcl_dh_share=>ty_req
                iv_user     TYPE syuname DEFAULT 'ALICE'
      RETURNING VALUE(rt)   TYPE zcl_dh_share=>tt_prepared
      RAISING   zcx_dh.
    "! İlk hazırlanan satır (abaplint yöntem sonucuna tablo ifadesini çözemiyor).
    METHODS first
      IMPORTING is_req      TYPE zcl_dh_share=>ty_req
                iv_user     TYPE syuname DEFAULT 'ALICE'
      RETURNING VALUE(rs)   TYPE zcl_dh_share=>ty_prepared
      RAISING   zcx_dh.
    METHODS expect_msg
      IMPORTING is_req   TYPE zcl_dh_share=>ty_req
                iv_msgno TYPE symsgno
                iv_user  TYPE syuname DEFAULT 'ALICE'.
    METHODS share
      IMPORTING iv_id     TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_share.
    " Kurallar (Review Focus 3)
    METHODS secret_not_external FOR TESTING.
    METHODS domain_not_allowed FOR TESTING.
    METHODS subdomain_allowed FOR TESTING RAISING zcx_dh.
    METHODS max_days FOR TESTING.
    METHODS password_required_above_public FOR TESTING.
    METHODS mail_above_public_forces_otp FOR TESTING RAISING zcx_dh.
    METHODS invalid_email_106 FOR TESTING.
    METHODS internal_conf_needs_approval FOR TESTING RAISING zcx_dh.
    METHODS manager_shares_no_approval FOR TESTING RAISING zcx_dh.
    METHODS no_share_permission_100 FOR TESTING.
    METHODS no_base_url_101 FOR TESTING.
    METHODS token_only_hash_stored FOR TESTING RAISING zcx_dh.
    METHODS password_hashed_with_salt FOR TESTING RAISING zcx_dh.
    METHODS internal_writes_grant FOR TESTING RAISING zcx_dh.
    " Açılış (Review Focus 1, 2)
    METHODS expired_blocked_at_boundary FOR TESTING RAISING zcx_dh.
    METHODS revoked_blocked FOR TESTING RAISING zcx_dh.
    METHODS pending_blocked FOR TESTING RAISING zcx_dh.
    METHODS view_limit_counts_success_only FOR TESTING RAISING zcx_dh.
    METHODS wrong_password_blocked FOR TESTING RAISING zcx_dh.
    METHODS otp_expires FOR TESTING RAISING zcx_dh.
    METHODS otp_five_tries FOR TESTING RAISING zcx_dh.
    METHODS otp_only_to_recipient FOR TESTING RAISING zcx_dh.
    METHODS pass_bound_to_share FOR TESTING RAISING zcx_dh.
    METHODS notify_read_first_open_only FOR TESTING RAISING zcx_dh.
    METHODS find_by_token FOR TESTING RAISING zcx_dh.
    " İptal ve onay
    METHODS revoke_by_creator FOR TESTING RAISING zcx_dh.
    METHODS revoke_by_other_fails_100 FOR TESTING RAISING zcx_dh.
    METHODS manager_approves FOR TESTING RAISING zcx_dh.
    METHODS non_manager_cannot_approve_108 FOR TESTING RAISING zcx_dh.
    METHODS admin_can_revoke_and_decide FOR TESTING RAISING zcx_dh.
    " E-posta ve istatistik (plan M3 Task 6)
    METHODS share_mail_has_link FOR TESTING RAISING zcx_dh.
    METHODS otp_mail_has_code FOR TESTING RAISING zcx_dh.
    METHODS kpi_counts FOR TESTING RAISING zcx_dh.
    METHODS daily_last_14_days FOR TESTING RAISING zcx_dh.
    " Final inceleme (M3)
    METHODS self_share_rejected_120 FOR TESTING.
    METHODS edit_needs_change_right_121 FOR TESTING.
    METHODS invisible_doc_not_shared_100 FOR TESTING.
    METHODS bad_kind_or_perm_122 FOR TESTING.
    METHODS unknown_user_123 FOR TESTING.
    METHODS otp_reissue_keeps_tries FOR TESTING RAISING zcx_dh.
    METHODS otp_three_issues_per_hour FOR TESTING RAISING zcx_dh.
    METHODS password_throttle_window FOR TESTING RAISING zcx_dh.
    " Rol paylaşım izinleri (plan M7a Task 7, Ruling 5)
    "! Kişiye geçerli bir rol ve o rolün SHARE satırlarını verir (kod=değer).
    METHODS grant_share IMPORTING iv_user TYPE syuname iv_codes TYPE string_table.
    METHODS share_legacy_without_rows FOR TESTING RAISING zcx_dh.
    METHODS share_ext_needs_ext_code FOR TESTING.
    METHODS share_max_days_capped FOR TESTING.
    METHODS share_max_conf_capped FOR TESTING.
    METHODS share_nopw_needs_code FOR TESTING.
    METHODS share_revoke_code FOR TESTING RAISING zcx_dh.
    "! M7a: indirme izni (DW) olmayan kişi indirilebilir (D) ya da düzenlenebilir (E) paylaşım açamaz.
    METHODS share_download_needs_dw FOR TESTING RAISING zcx_dh.
    METHODS rules_default_days FOR TESTING.
    METHODS rules_default_days_capped FOR TESTING.
ENDCLASS.

CLASS ltcl_share IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_SHARE' ) ( 'ZDH_SHARE_OPEN' ) ( 'ZDH_SHARE_OTP' ) ( 'ZDH_SHARE_PASS' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_USER_LOCK' )
      ( 'ZDH_NOTIF' ) ( 'ZDH_DOC' ) ( 'ZDH_CONFIG' ) ( 'ZDH_ORG' ) ( 'ZI_DH_USERSCOPE' )
      ( 'ZI_DH_DOCVISIBLE' ) ( 'USR02' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_APP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( org_id = c_org doctype = 'ZFI_INV' status = 'A' cur_ver = 1
                      ( doc_id = c_pub title = 'Genel belge' conf_level = '0' )
                      ( doc_id = c_int title = 'Kuruma özel belge' conf_level = '1' )
                      ( doc_id = c_conf title = 'Gizli belge' conf_level = '2' ) ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'U1' manager = 'MGR' ) ).
    lt_scope = VALUE #( orgid = c_org doctype = '*' conflevel = '4'
                        ( uname = 'ALICE' action = 'RD' ) ( uname = 'ALICE' action = 'SH' )
                        ( uname = 'MGR' action = 'RD' ) ( uname = 'MGR' action = 'SH' )
                        ( uname = 'ALICE' action = 'CH' ) ( uname = 'ALICE' action = 'DW' )
                        ( uname = 'BOB' action = 'RD' ) ( uname = 'CAROL' action = 'SH' ) ).
    go_env->insert_test_data( lt_doc ).
    " Görünürlük: ALICE, MGR, BOB üç belgeyi görür; CAROL (SH var) hiçbirini görmez.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_usr TYPE STANDARD TABLE OF usr02 WITH EMPTY KEY.
    LOOP AT VALUE string_table( ( `ALICE` ) ( `MGR` ) ( `BOB` ) ) INTO DATA(lv_u).
      LOOP AT lt_doc INTO DATA(ls_d).
        APPEND VALUE #( docid = ls_d-doc_id uname = lv_u ) TO lt_vis.
      ENDLOOP.
      APPEND VALUE #( bname = lv_u ) TO lt_usr.
    ENDLOOP.
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_usr ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_scope ).
    config( iv_key = 'SHARE_BASE_URL' iv_value = c_base ).
    config( iv_key = 'SHARE_DOMAINS' iv_value = '*.uz,*.gov.uz' ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD config.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_cfg = VALUE #( ( conf_key = iv_key conf_value = iv_value ) ).
    go_env->insert_test_data( lt_cfg ).
  ENDMETHOD.

  METHOD req.
    rs = VALUE #( doc_id     = iv_doc
                  kind       = iv_kind
                  recipients = COND #( WHEN iv_to IS NOT INITIAL THEN VALUE #( ( iv_to ) ) )
                  perm       = 'V'
                  expires_at = iv_expires
                  password   = iv_password
                  max_views  = iv_max
                  watermark  = abap_true
                  otp_req    = iv_otp ).
  ENDMETHOD.

  METHOD create.
    rt = zcl_dh_share=>prepare( is_req = is_req iv_user = iv_user iv_now = c_now ).
    zcl_dh_share=>persist( rt ).
  ENDMETHOD.

  METHOD first.
    DATA(lt) = create( is_req = is_req iv_user = iv_user ).
    rs = lt[ 1 ].
  ENDMETHOD.

  METHOD expect_msg.
    TRY.
        create( is_req = is_req iv_user = iv_user ).
        cl_abap_unit_assert=>fail( msg = |{ iv_msgno } bekleniyordu| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = iv_msgno ).
    ENDTRY.
    SELECT COUNT(*) FROM zdh_share INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 0 msg = 'Reddedilen paylaşım yazılmamalı' ).
  ENDMETHOD.

  METHOD share.
    SELECT SINGLE * FROM zdh_share WHERE share_id = @iv_id INTO @rs.
  ENDMETHOD.

  " ---------------------------------------------------------------- Kurallar
  METHOD secret_not_external.
    expect_msg( is_req = req( iv_doc = c_conf iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) iv_msgno = '102' ).
  ENDMETHOD.

  METHOD domain_not_allowed.
    expect_msg( is_req = req( iv_kind = 'E' iv_to = `x@gmail.com` ) iv_msgno = '103' ).
  ENDMETHOD.

  METHOD subdomain_allowed.
    DATA(lt) = create( req( iv_kind = 'E' iv_to = `Legal@Mail.Navoimetall.UZ` ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = share( lt[ 1 ]-share-share_id )-status exp = 'A' ).
  ENDMETHOD.

  METHOD max_days.
    " 30 günden uzun: 2026-12-09 + 31 gün
    expect_msg( is_req = req( iv_expires = '20270109100001' ) iv_msgno = '104' ).
  ENDMETHOD.

  METHOD password_required_above_public.
    expect_msg( is_req = req( iv_doc = c_int ) iv_msgno = '105' ).
  ENDMETHOD.

  METHOD mail_above_public_forces_otp.
    " E-postayla gönderilen bağlantıda parola alanı yok: alıcıya kod doğrulaması zorunlu olur.
    DATA(lt) = create( iv_user = 'MGR' is_req = req( iv_doc = c_int iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) ).
    cl_abap_unit_assert=>assert_true( share( lt[ 1 ]-share-share_id )-otp_req ).
  ENDMETHOD.

  METHOD invalid_email_106.
    expect_msg( is_req = req( iv_kind = 'E' iv_to = `not-an-address` ) iv_msgno = '106' ).
  ENDMETHOD.

  METHOD internal_conf_needs_approval.
    DATA(lt) = create( req( iv_doc = c_int iv_password = `Gizli-123` ) ).
    DATA(ls) = share( lt[ 1 ]-share-share_id ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 'P' ).
    SELECT SINGLE * FROM zdh_notif WHERE uname = 'MGR' INTO @DATA(ls_notif).
    cl_abap_unit_assert=>assert_equals( act = ls_notif-kind exp = 'SHARE_APPR' ).
  ENDMETHOD.

  METHOD manager_shares_no_approval.
    DATA(lt) = create( iv_user = 'MGR' is_req = req( iv_doc = c_int iv_password = `Gizli-123` ) ).
    cl_abap_unit_assert=>assert_equals( act = share( lt[ 1 ]-share-share_id )-status exp = 'A' ).
  ENDMETHOD.

  METHOD no_share_permission_100.
    expect_msg( is_req = req( ) iv_user = 'BOB' iv_msgno = '100' ).
  ENDMETHOD.

  METHOD no_base_url_101.
    DELETE FROM zdh_config WHERE conf_key = 'SHARE_BASE_URL'.
    expect_msg( is_req = req( ) iv_msgno = '101' ).
  ENDMETHOD.

  METHOD token_only_hash_stored.
    DATA(lt) = create( req( ) ).
    DATA(ls_prep) = lt[ 1 ].
    cl_abap_unit_assert=>assert_not_initial( ls_prep-token ).
    cl_abap_unit_assert=>assert_equals( act = ls_prep-url exp = |{ c_base }/{ ls_prep-token }| ).
    DATA(ls) = share( ls_prep-share-share_id ).
    cl_abap_unit_assert=>assert_equals( act = ls-token_hash exp = zcl_dh_share=>sha256( ls_prep-token ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_prep-token exp = '++++++++++++++++++++++++++++++++++++++++++*' ).
    cl_abap_unit_assert=>assert_false( xsdbool( ls-recipient CS ls_prep-token OR ls-message CS ls_prep-token ) ).
  ENDMETHOD.

  METHOD password_hashed_with_salt.
    DATA(lt) = create( req( iv_password = `Parola-1` ) ).
    DATA(ls) = share( lt[ 1 ]-share-share_id ).
    cl_abap_unit_assert=>assert_not_initial( ls-pw_salt ).
    cl_abap_unit_assert=>assert_true( ls-has_pw ).
    cl_abap_unit_assert=>assert_false( share( first( req( ) )-share-share_id )-has_pw ).
    cl_abap_unit_assert=>assert_equals(
      act = ls-pw_hash
      exp = CONV zdh_share-pw_hash( zcl_dh_pbkdf2=>derive( iv_password = `Parola-1` iv_salt = CONV xstring( ls-pw_salt )
                                   iv_iterations = zcl_dh_share=>gc_pbkdf2_iterations iv_length = 32 ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>check_password( is_share = ls iv_password = `Parola-1` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>check_password( is_share = ls iv_password = `parola-1` ) ).
  ENDMETHOD.

  METHOD internal_writes_grant.
    DATA(ls_req) = req( iv_kind = 'I' iv_to = `BOB` iv_expires = '20261231235959' ).
    ls_req-perm = 'E'.
    DATA(lt) = create( ls_req ).
    SELECT SINGLE * FROM zdh_doc_grant WHERE doc_id = @c_pub AND uname = 'BOB' INTO @DATA(ls_grant).
    cl_abap_unit_assert=>assert_equals( act = ls_grant-perm exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_grant-valid_to exp = '20261231' ).
    cl_abap_unit_assert=>assert_equals( act = ls_grant-share_id exp = lt[ 1 ]-share-share_id ).
    cl_abap_unit_assert=>assert_initial( lt[ 1 ]-token ).
    SELECT SINGLE kind FROM zdh_notif WHERE uname = 'BOB' INTO @DATA(lv_kind).
    cl_abap_unit_assert=>assert_equals( act = lv_kind exp = 'SHARE' ).
  ENDMETHOD.

  " ---------------------------------------------------------------- Açılış
  METHOD expired_blocked_at_boundary.
    DATA(ls) = share( first( req( ) )-share-share_id ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_share=>evaluate( is_share = ls iv_now = c_week ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>evaluate( is_share = ls iv_now = '20261216100001' )
                                        exp = 'EXPIRED' ).
  ENDMETHOD.

  METHOD revoked_blocked.
    DATA(lv_id) = first( req( ) )-share-share_id.
    zcl_dh_share=>revoke( iv_share = lv_id iv_user = 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>evaluate( is_share = share( lv_id ) iv_now = c_now )
                                        exp = 'REVOKED' ).
  ENDMETHOD.

  METHOD pending_blocked.
    DATA(lv_id) = first( req( iv_doc = c_int iv_password = `Gizli-123` ) )-share-share_id.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>evaluate( is_share = share( lv_id ) iv_now = c_now )
                                        exp = 'PENDING' ).
  ENDMETHOD.

  METHOD view_limit_counts_success_only.
    DATA(lv_id) = first( req( iv_max = 2 ) )-share-share_id.
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `10.0.0.1` iv_result = 'B' iv_reason = 'PASSWORD' ).
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `10.0.0.1` iv_result = 'O' iv_reason = '' ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_share=>evaluate( is_share = share( lv_id ) iv_now = c_now ) ).
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `10.0.0.1` iv_result = 'O' iv_reason = '' ).
    cl_abap_unit_assert=>assert_equals( act = share( lv_id )-views exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>evaluate( is_share = share( lv_id ) iv_now = c_now )
                                        exp = 'LIMIT' ).
    SELECT COUNT(*) FROM zdh_share_open WHERE share_id = @lv_id INTO @DATA(lv_logged).
    cl_abap_unit_assert=>assert_equals( act = lv_logged exp = 3 ).
  ENDMETHOD.

  METHOD wrong_password_blocked.
    DATA(ls) = share( first( req( iv_password = `Doğru-1` ) )-share-share_id ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>check_password( is_share = ls iv_password = `Yanlış` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>check_password( is_share = ls iv_password = `` ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>check_password( is_share = ls iv_password = `Doğru-1` ) ).
  ENDMETHOD.

  METHOD otp_expires.
    DATA(lv_id) = first( req( iv_otp = abap_true ) )-share-share_id.
    DATA(lv_code) = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = c_now ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code
                                                                 iv_now = '20261209101001' ) ).
    lv_code = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = c_now ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code
                                                                iv_now = '20261209100959' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code
                                                                 iv_now = '20261209100959' ) ).
  ENDMETHOD.

  METHOD otp_five_tries.
    DATA(lv_id) = first( req( iv_otp = abap_true ) )-share-share_id.
    DATA(lv_code) = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = c_now ).
    DATA(lv_wrong) = CONV zcl_dh_share=>ty_otp_code( COND i( WHEN lv_code = '000000' THEN 1 ELSE 0 ) ).
    DO 5 TIMES.
      cl_abap_unit_assert=>assert_false( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_wrong iv_now = c_now ) ).
    ENDDO.
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code iv_now = c_now ) ).
    SELECT SINGLE code_hash FROM zdh_share_otp WHERE share_id = @lv_id INTO @DATA(lv_hash).
    cl_abap_unit_assert=>assert_differs( act = lv_hash exp = zcl_dh_share=>sha256( |{ lv_code }| ) ).
  ENDMETHOD.

  METHOD otp_only_to_recipient.
    DATA(lv_id) = first( req( iv_kind = 'E' iv_to = `legal@navoimetall.uz` iv_otp = abap_true ) )-share-share_id.
    TRY.
        zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `someone@navoimetall.uz` iv_now = c_now ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '106' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_not_initial(
      zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `LEGAL@navoimetall.uz` iv_now = c_now ) ).
  ENDMETHOD.

  METHOD pass_bound_to_share.
    DATA(lv_a) = first( req( ) )-share-share_id.
    DATA(lv_b) = first( req( ) )-share-share_id.
    DATA(lv_pass) = zcl_dh_share=>issue_pass( iv_share = lv_a iv_now = c_now ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>pass_valid( iv_pass = lv_pass iv_share = lv_a iv_now = '20261209102959' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>pass_valid( iv_pass = lv_pass iv_share = lv_b iv_now = c_now ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>pass_valid( iv_pass = lv_pass iv_share = lv_a iv_now = '20261209103001' ) ).
    SELECT COUNT(*) FROM zdh_share_pass WHERE pass_hash = @( zcl_dh_share=>sha256( lv_pass ) ) INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
  ENDMETHOD.

  METHOD notify_read_first_open_only.
    DATA(ls_req) = req( iv_kind = 'E' iv_to = `legal@navoimetall.uz` ).
    ls_req-notify_read = abap_true.
    DATA(lv_id) = first( ls_req )-share-share_id.
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    SELECT COUNT(*) FROM zdh_notif WHERE uname = 'ALICE' AND kind = 'SHARE_READ' INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 1 ).
  ENDMETHOD.

  METHOD find_by_token.
    DATA(ls_prep) = first( req( ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>find( ls_prep-token )-share_id exp = ls_prep-share-share_id ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_share=>find( `unknown-token` ) ).
  ENDMETHOD.

  " ---------------------------------------------------------------- İptal ve onay
  METHOD revoke_by_creator.
    DATA(lv_id) = first( req( ) )-share-share_id.
    zcl_dh_share=>revoke( iv_share = lv_id iv_user = 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = share( lv_id )-status exp = 'X' ).
  ENDMETHOD.

  METHOD revoke_by_other_fails_100.
    DATA(lv_id) = first( req( ) )-share-share_id.
    TRY.
        zcl_dh_share=>revoke( iv_share = lv_id iv_user = 'BOB' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '100' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = share( lv_id )-status exp = 'A' ).
  ENDMETHOD.

  METHOD manager_approves.
    DATA(lv_id) = first( req( iv_doc = c_int iv_password = `Gizli-123` ) )-share-share_id.
    zcl_dh_share=>decide( iv_share = lv_id iv_approve = abap_true iv_user = 'MGR' iv_now = c_now ).
    DATA(ls) = share( lv_id ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls-decided_by exp = 'MGR' ).
    SELECT COUNT(*) FROM zdh_notif WHERE uname = 'ALICE' AND kind = 'SHARE_APPR' INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 1 ).
  ENDMETHOD.

  METHOD non_manager_cannot_approve_108.
    DATA(lv_id) = first( req( iv_doc = c_int iv_password = `Gizli-123` ) )-share-share_id.
    TRY.
        zcl_dh_share=>decide( iv_share = lv_id iv_approve = abap_true iv_user = 'BOB' iv_now = c_now ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '108' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = share( lv_id )-status exp = 'P' ).
  ENDMETHOD.

  METHOD admin_can_revoke_and_decide.
    DATA(ls) = share( first( req( iv_doc = c_int iv_password = `Gizli-123` ) )-share-share_id ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>can_revoke( is_share = ls iv_user = 'BOB' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>can_decide( is_share = ls iv_user = 'BOB' ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>can_decide( is_share = ls iv_user = 'MGR' ) ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>can_revoke( is_share = ls iv_user = 'BOB' ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>can_decide( is_share = ls iv_user = 'BOB' ) ).
    " Karar verilmiş paylaşım yeniden onaylanmaz.
    ls-status = 'A'.
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>can_decide( is_share = ls iv_user = 'MGR' ) ).
  ENDMETHOD.

  METHOD share_mail_has_link.
    DATA(ls_req) = req( iv_kind = 'E' iv_to = `legal@navoimetall.uz` ).
    ls_req-message = `<b>Lütfen</b> inceleyin`.
    DATA(ls_prep) = first( ls_req ).
    DATA(ls_mail) = zcl_dh_share=>share_mail( is_share = ls_prep-share iv_url = ls_prep-url iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `ALICE shared a document with you` ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_mail-body CS ls_prep-url ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_mail-body CS `Genel belge` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_mail-body CS `&lt;b&gt;Lütfen&lt;/b&gt;` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( ls_mail-body CS `<b>Lütfen` ) ).
  ENDMETHOD.

  METHOD otp_mail_has_code.
    DATA(ls_mail) = zcl_dh_share=>otp_mail( iv_code = '042917' iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `Your access code: 042917` ).
    cl_abap_unit_assert=>assert_true( xsdbool( ls_mail-body CS `042917` ) ).
  ENDMETHOD.

  METHOD kpi_counts.
    " ALICE: iki dış bağlantı (biri yarın doluyor), bir iç paylaşım; BOB'un paylaşımı sayılmaz.
    DATA(lv_ext) = first( req( ) )-share-share_id.
    DATA(lv_soon) = first( req( iv_expires = '20261210090000' ) )-share-share_id.
    DATA(ls_int) = req( iv_kind = 'I' iv_to = `BOB` ).
    first( ls_int ).
    zcl_dh_share=>revoke( iv_share = first( req( ) )-share-share_id iv_user = 'ALICE' ).
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    zcl_dh_share=>log_open( iv_share = lv_soon iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'B' iv_reason = 'PASSWORD' ).
    " Sekiz gün önceki açılış haftaya girmez.
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = '20261201100000' iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    DATA(ls_kpi) = zcl_dh_share=>kpi( iv_user = 'ALICE' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-active exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-external exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-expiring exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-opens_week exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-recipients_week exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-blocked_week exp = 1 ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_share=>kpi( iv_user = 'BOB' iv_now = c_now ) ).
  ENDMETHOD.

  METHOD daily_last_14_days.
    DATA(lv_ext) = first( req( ) )-share-share_id.
    DATA(ls_int) = req( iv_kind = 'I' iv_to = `BOB` ).
    DATA(lv_int) = first( ls_int )-share-share_id.
    " Dış: başarılı açılışlar (engellenen sayılmaz); iç: o gün verilen kişiye özel paylaşımlar.
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = c_now iv_ip = `1.1.1.1` iv_result = 'B' iv_reason = 'LIMIT' ).
    zcl_dh_share=>log_open( iv_share = lv_ext iv_now = '20261208100000' iv_ip = `1.1.1.1` iv_result = 'O' iv_reason = '' ).
    DATA(lt) = zcl_dh_share=>daily( iv_user = 'ALICE' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 14 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-day exp = '20261126' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 14 ]-day exp = '20261209' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 14 ]-external exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 14 ]-internal exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 13 ]-external exp = 1 ).
    cl_abap_unit_assert=>assert_initial( lt[ 13 ]-internal ).
    cl_abap_unit_assert=>assert_not_initial( lv_int ).
  ENDMETHOD.
  " ---------------------------------------------------------------- Final inceleme (M3)
  METHOD self_share_rejected_120.
    expect_msg( is_req = req( iv_kind = 'I' iv_to = `alice` ) iv_msgno = '120' ).
  ENDMETHOD.

  METHOD edit_needs_change_right_121.
    " MGR'de CH yok: kendi yapamadığı düzenlemeyi başkasına (ya da kendine) veremez.
    DATA(ls_req) = req( iv_kind = 'I' iv_to = `BOB` ).
    ls_req-perm = 'E'.
    expect_msg( is_req = ls_req iv_user = 'MGR' iv_msgno = '121' ).
  ENDMETHOD.

  METHOD invisible_doc_not_shared_100.
    " CAROL'un SH kapsamı var ama belgeyi göremiyor (gizlilik/klasör engeli).
    expect_msg( is_req = req( iv_kind = 'I' iv_to = `BOB` ) iv_user = 'CAROL' iv_msgno = '100' ).
  ENDMETHOD.

  METHOD bad_kind_or_perm_122.
    DATA(ls_req) = req( ).
    ls_req-kind = 'Z'.
    expect_msg( is_req = ls_req iv_msgno = '122' ).
    ls_req = req( ).
    ls_req-perm = 'Q'.
    expect_msg( is_req = ls_req iv_msgno = '122' ).
  ENDMETHOD.

  METHOD unknown_user_123.
    expect_msg( is_req = req( iv_kind = 'I' iv_to = `NOBODY` ) iv_msgno = '123' ).
  ENDMETHOD.

  METHOD otp_reissue_keeps_tries.
    " Yeni kod istemek deneme sayacını sıfırlamaz (saatlik pencere).
    DATA(lv_id) = first( req( iv_otp = abap_true ) )-share-share_id.
    DATA(lv_code) = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = c_now ).
    DATA(lv_wrong) = CONV zcl_dh_share=>ty_otp_code( COND i( WHEN lv_code = '000000' THEN 1 ELSE 0 ) ).
    DO 5 TIMES.
      zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_wrong iv_now = c_now ).
    ENDDO.
    TRY.
        lv_code = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = '20261209100100' ).
        cl_abap_unit_assert=>assert_false( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code
                                                                     iv_now = '20261209100100' ) ).
      CATCH zcx_dh.
        " Sınır dolduysa kod hiç verilmez: o da kabul.
    ENDTRY.
    " Bir saat sonra yeni pencere: yeni kod çalışır.
    lv_code = zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = '20261209110100' ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>verify_otp( iv_share = lv_id iv_code = lv_code
                                                                iv_now = '20261209110100' ) ).
  ENDMETHOD.

  METHOD otp_three_issues_per_hour.
    DATA(lv_id) = first( req( iv_otp = abap_true ) )-share-share_id.
    DO 3 TIMES.
      zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = c_now ).
    ENDDO.
    TRY.
        zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = '20261209105900' ).
        cl_abap_unit_assert=>fail( 'Saatte en çok 3 kod' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '124' ).
    ENDTRY.
    zcl_dh_share=>issue_otp( iv_share = lv_id iv_email = `audit@kpmg.uz` iv_now = '20261209110001' ).
  ENDMETHOD.

  METHOD password_throttle_window.
    DATA(lv_id) = first( req( iv_password = `Parola-1` ) )-share-share_id.
    DO 9 TIMES.
      zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `x` iv_result = 'B' iv_reason = 'PASSWORD' ).
    ENDDO.
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>pw_throttled( iv_share = lv_id iv_now = c_now ) ).
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `x` iv_result = 'B' iv_reason = 'OTP' ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>pw_throttled( iv_share = lv_id iv_now = c_now ) ).
    zcl_dh_share=>log_open( iv_share = lv_id iv_now = c_now iv_ip = `x` iv_result = 'B' iv_reason = 'PASSWORD' ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>pw_throttled( iv_share = lv_id iv_now = '20261209101500' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>pw_throttled( iv_share = lv_id iv_now = '20261209101501' ) ).
  ENDMETHOD.
  " ---------------------------------------------------------------- Rol paylaşım izinleri
  METHOD grant_share.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    DATA(lv_role) = CONV zdh_uuid( |000000000000000000000000000000{ COND string( WHEN iv_user = 'BOB' THEN `B2` ELSE `B1` ) }| ).
    lt_ur = VALUE #( ( uname = iv_user role_id = lv_role org_id = c_org ) ).
    LOOP AT iv_codes INTO DATA(lv_code).
      SPLIT lv_code AT '=' INTO DATA(lv_c) DATA(lv_v).
      APPEND VALUE #( role_id = lv_role area = 'SHARE' code = lv_c value = COND i( WHEN lv_v IS INITIAL THEN 1 ELSE lv_v ) )
        TO lt_app.
    ENDLOOP.
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD share_legacy_without_rows.
    " Rolünde SHARE satırı olmayan kişi eskisi gibi bağlantı ve e-posta paylaşımı yapar (Review Focus 5).
    cl_abap_unit_assert=>assert_equals( act = lines( create( req( ) ) ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lines( create( req( iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) ) ) exp = 1 ).
  ENDMETHOD.

  METHOD share_ext_needs_ext_code.
    grant_share( iv_user = 'ALICE' iv_codes = VALUE #( ( `INT` ) ( `LINK` ) ) ).
    expect_msg( is_req = req( iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) iv_msgno = '100' ).
  ENDMETHOD.

  METHOD share_max_days_capped.
    " Genel üst sınır 30 gün; rol 7 gün: 30 günlük istek 104.
    grant_share( iv_user = 'ALICE' iv_codes = VALUE #( ( `LINK` ) ( `MAXDAYS=7` ) ) ).
    expect_msg( is_req = req( iv_expires = '20270108100000' ) iv_msgno = '104' ).
  ENDMETHOD.

  METHOD share_max_conf_capped.
    " MAXCONF 1 = yalnız genel belgeler dışarı; kuruma özel (1) belge 102.
    grant_share( iv_user = 'ALICE' iv_codes = VALUE #( ( `EXT` ) ( `MAXCONF=1` ) ) ).
    expect_msg( is_req = req( iv_doc = c_int iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) iv_msgno = '102' ).
  ENDMETHOD.

  METHOD share_nopw_needs_code.
    grant_share( iv_user = 'ALICE' iv_codes = VALUE #( ( `LINK` ) ) ).
    expect_msg( is_req = req( ) iv_msgno = '100' ).
  ENDMETHOD.

  METHOD share_revoke_code.
    DATA(ls) = first( req( ) )-share.
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>can_revoke( is_share = ls iv_user = 'BOB' ) ).
    grant_share( iv_user = 'BOB' iv_codes = VALUE #( ( `REVOKE` ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_share=>can_revoke( is_share = ls iv_user = 'BOB' ) ).
    " Belgeyi göremeyen kişi REVOKE ile de iptal edemez.
    grant_share( iv_user = 'CAROL' iv_codes = VALUE #( ( `REVOKE` ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_share=>can_revoke( is_share = ls iv_user = 'CAROL' ) ).
  ENDMETHOD.

  METHOD share_download_needs_dw.
    DATA(ls_req) = req( ).
    ls_req-perm = 'D'.
    expect_msg( is_req = ls_req iv_user = 'MGR' iv_msgno = '100' ).
    cl_abap_unit_assert=>assert_equals( act = lines( create( ls_req ) ) exp = 1 ).
  ENDMETHOD.

  METHOD rules_default_days.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>rules( )-default_days exp = 7 ).
    lt_cfg = VALUE #( ( conf_key = 'SHARE_DEFAULT_DAYS' conf_value = '14' ) ).
    go_env->insert_test_data( lt_cfg ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>rules( )-default_days exp = 14 ).
  ENDMETHOD.

  METHOD rules_default_days_capped.
    " Varsayılan süre en uzun süreyi aşmaz (final inceleme #13): pencere doğrulama hatasıyla açılmasın.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_cfg = VALUE #( ( conf_key = 'SHARE_DEFAULT_DAYS' conf_value = '60' ) ( conf_key = 'SHARE_MAX_DAYS' conf_value = '30' ) ).
    go_env->insert_test_data( lt_cfg ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_share=>rules( )-default_days exp = 30 ).
  ENDMETHOD.
ENDCLASS.
