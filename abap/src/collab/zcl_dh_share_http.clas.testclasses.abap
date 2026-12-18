"! Dış paylaşım bağlantısı yönlendirmesi (plan M3 Task 7). route saf yöntemdir: HTTP kabuğu yalnız
"! isteği okur, yanıtı yazar, içeriği getirir ve e-postayı gönderir. Saat ve çerez durumla verilir.
CLASS ltcl_share_http DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_pub  TYPE zdh_uuid VALUE '000000000000000000000000000000D0',
               c_now  TYPE timestampl VALUE '20261209100000',
               c_week TYPE timestampl VALUE '20261216100000',
               c_late TYPE timestampl VALUE '20261216100001',
               c_base TYPE string VALUE `https://dochub.example.uz/sap/bc/zdh_share`.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Paylaşım oluşturur; düz jetonu döner.
    METHODS make
      IMPORTING iv_kind      TYPE zdh_share_kind DEFAULT 'L'
                iv_to        TYPE string OPTIONAL
                iv_password  TYPE string OPTIONAL
                iv_otp       TYPE abap_bool DEFAULT abap_false
                iv_perm      TYPE zdh_share_perm DEFAULT 'V'
                iv_watermark TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(rv)    TYPE string.
    METHODS call
      IMPORTING iv_method TYPE string DEFAULT `GET`
                iv_path   TYPE string
                it_form   TYPE tihttpnvp OPTIONAL
                iv_pass   TYPE string OPTIONAL
                iv_lang   TYPE string DEFAULT `en-US,en;q=0.8`
                iv_now    TYPE timestampl DEFAULT c_now
      RETURNING VALUE(rs) TYPE zcl_dh_share_http=>ty_response.
    METHODS opens
      IMPORTING iv_result TYPE char1
      RETURNING VALUE(rv) TYPE i.
    METHODS header
      IMPORTING is_resp   TYPE zcl_dh_share_http=>ty_response
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    METHODS unknown_token_404_page FOR TESTING.
    METHODS expired_shows_expired_page FOR TESTING.
    METHODS password_form_then_viewer FOR TESTING.
    METHODS otp_flow_recipient_only FOR TESTING.
    METHODS content_without_pass_403 FOR TESTING.
    METHODS download_blocked_watermark FOR TESTING.
    METHODS download_allowed_plain FOR TESTING.
    METHODS security_headers_present FOR TESTING.
    METHODS language_from_header FOR TESTING.
    METHODS open_link_logs_once FOR TESTING.
    " Final inceleme (M3): mutlak adresler, çöpteki/gizliliği artan belge, parola deneme sınırı.
    METHODS urls_absolute_after_post FOR TESTING.
    METHODS trashed_or_raised_unavailable FOR TESTING.
    METHODS password_guesses_throttled FOR TESTING.
    " C9: filigranlı paylaşımda PDF sunucuda damgalanır.
    METHODS share_of
      IMPORTING iv_token  TYPE string
      RETURNING VALUE(rs) TYPE zdh_share.
    METHODS pdf_file
      IMPORTING iv_xref_stream TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)      TYPE zcl_dh_share_http=>ty_file.
    METHODS audits
      IMPORTING iv_action TYPE csequence
      RETURNING VALUE(rv) TYPE i.
    METHODS watermark_pdf_stamped FOR TESTING.
    METHODS plain_share_not_stamped FOR TESTING.
    METHODS unstampable_pdf_logged FOR TESTING.
ENDCLASS.

CLASS ltcl_share_http IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_SHARE' ) ( 'ZDH_SHARE_OPEN' ) ( 'ZDH_SHARE_OTP' ) ( 'ZDH_SHARE_PASS' ) ( 'ZDH_DOC_GRANT' )
      ( 'ZDH_NOTIF' ) ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_CONFIG' ) ( 'ZDH_ORG' ) ( 'ZI_DH_USERSCOPE' )
      ( 'ZDH_AUDIT' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'USR02' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_pub org_id = c_org title = 'Yıllık rapor <2026>' doctype = 'ZFI_INV'
                        status = 'A' conf_level = '0' cur_ver = 1 ) ).
    lt_ver = VALUE #( ( doc_id = c_pub ver_no = 1 file_name = 'rapor.pdf' ) ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'U1' manager = 'MGR' ) ).
    lt_scope = VALUE #( uname = 'ALICE' orgid = c_org doctype = '*' conflevel = '4'
                        ( action = 'RD' ) ( action = 'SH' ) ( action = 'DW' ) ).
    lt_cfg = VALUE #( ( conf_key = 'SHARE_BASE_URL' conf_value = c_base )
                      ( conf_key = 'SHARE_DOMAINS' conf_value = '*.uz' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_scope ).
    go_env->insert_test_data( lt_cfg ).
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    lt_vis = VALUE #( ( docid = c_pub uname = 'ALICE' ) ).
    go_env->insert_test_data( lt_vis ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD make.
    TRY.
        DATA(lt) = zcl_dh_share=>prepare(
          is_req  = VALUE #( doc_id     = c_pub
                             kind       = iv_kind
                             recipients = COND #( WHEN iv_to IS NOT INITIAL THEN VALUE #( ( iv_to ) ) )
                             perm       = iv_perm
                             expires_at = c_week
                             password   = iv_password
                             max_views  = 10
                             watermark  = iv_watermark
                             otp_req    = iv_otp )
          iv_user = 'ALICE'
          iv_now  = c_now ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>fail( lx->get_text( ) ).
    ENDTRY.
    zcl_dh_share=>persist( lt ).
    LOOP AT lt INTO DATA(ls).
      rv = ls-token.
    ENDLOOP.
  ENDMETHOD.

  METHOD call.
    rs = zcl_dh_share_http=>route( iv_method = iv_method
                                   iv_path   = iv_path
                                   is_state  = VALUE #( form        = it_form
                                                        pass        = iv_pass
                                                        accept_lang = iv_lang
                                                        ip          = `203.0.113.7`
                                                        now         = iv_now ) ).
  ENDMETHOD.

  METHOD opens.
    SELECT COUNT(*) FROM zdh_share_open WHERE open_result = @iv_result INTO @rv.
  ENDMETHOD.

  METHOD header.
    rv = VALUE #( is_resp-headers[ name = iv_name ]-value OPTIONAL ).
  ENDMETHOD.

  METHOD unknown_token_404_page.
    DATA(ls) = call( `/bilinmeyen-jeton` ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 404 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-notfound ).
    " Paylaşımsız açılış günlüğe yazılmaz; yalnız denetim sayacı.
    cl_abap_unit_assert=>assert_equals( act = opens( 'B' ) exp = 0 ).
    SELECT COUNT(*) FROM zdh_audit WHERE action = 'NOTFOUND' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = call( `/` )-code exp = 404 ).
  ENDMETHOD.

  METHOD expired_shows_expired_page.
    DATA(lv_token) = make( ).
    DATA(ls) = call( iv_path = |/{ lv_token }| iv_now = c_late ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 410 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-blocked ).
    cl_abap_unit_assert=>assert_equals( act = ls-reason exp = 'EXPIRED' ).
    SELECT SINGLE reason FROM zdh_share_open WHERE open_result = 'B' INTO @DATA(lv_reason).
    cl_abap_unit_assert=>assert_equals( act = lv_reason exp = 'EXPIRED' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = '*expired*' ).
  ENDMETHOD.

  METHOD password_form_then_viewer.
    DATA(lv_token) = make( iv_password = `Gizli-Parola-1` ).
    DATA(ls) = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-password ).
    cl_abap_unit_assert=>assert_initial( ls-set_pass ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = |*action="/sap/bc/zdh_share/{ lv_token }/password"*| ).

    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/password|
               it_form = VALUE #( ( name = `password` value = `yanlis` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 401 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-password ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'B' ) exp = 1 ).

    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/password|
               it_form = VALUE #( ( name = `password` value = `Gizli-Parola-1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-viewer ).
    cl_abap_unit_assert=>assert_not_initial( ls-set_pass ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'O' ) exp = 1 ).
    " Başlık kaçışlı yazılır.
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = '*Yıllık rapor &lt;2026&gt;*' ).

    " Geçişle yeniden açılış: form yok, yeni açılış sayılmaz.
    DATA(ls_again) = call( iv_path = |/{ lv_token }| iv_pass = ls-set_pass ).
    cl_abap_unit_assert=>assert_equals( act = ls_again-page exp = zcl_dh_share_http=>gc_page-viewer ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'O' ) exp = 1 ).
  ENDMETHOD.

  METHOD otp_flow_recipient_only.
    DATA(lv_token) = make( iv_kind = 'E' iv_to = `legal@navoimetall.uz` iv_otp = abap_true ).
    DATA(ls) = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-otp ).

    " Başka adres: aynı sayfa (adres sızdırılmaz), ama kod gitmez.
    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/otp|
               it_form = VALUE #( ( name = `email` value = `someone@navoimetall.uz` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-otp_sent ).
    cl_abap_unit_assert=>assert_initial( ls-mail_to ).

    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/otp|
               it_form = VALUE #( ( name = `email` value = `legal@navoimetall.uz` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-mail_to exp = `legal@navoimetall.uz` ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-mail-body exp = |*{ ls-otp_code }*| ).
    DATA(lv_code) = ls-otp_code.

    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/verify|
               it_form = VALUE #( ( name = `code` value = `000000` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 401 ).
    cl_abap_unit_assert=>assert_initial( ls-set_pass ).

    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/verify|
               it_form = VALUE #( ( name = `code` value = CONV #( lv_code ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-viewer ).
    cl_abap_unit_assert=>assert_not_initial( ls-set_pass ).
  ENDMETHOD.

  METHOD content_without_pass_403.
    DATA(lv_token) = make( ).
    DATA(ls) = call( |/{ lv_token }/content| ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 403 ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'B' ) exp = 1 ).
    DATA(lv_pass) = call( |/{ lv_token }| )-set_pass.
    ls = call( iv_path = |/{ lv_token }/content| iv_pass = lv_pass ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-content ).
    cl_abap_unit_assert=>assert_equals( act = ls-share-target_id exp = c_pub ).
  ENDMETHOD.

  METHOD download_blocked_watermark.
    DATA(lv_token) = make( iv_perm = 'D' iv_watermark = abap_true ).
    DATA(lv_pass) = call( |/{ lv_token }| )-set_pass.
    DATA(ls) = call( iv_path = |/{ lv_token }/download| iv_pass = lv_pass ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 403 ).
    SELECT SINGLE reason FROM zdh_share_open WHERE open_result = 'B' INTO @DATA(lv_reason).
    cl_abap_unit_assert=>assert_equals( act = lv_reason exp = 'NODOWN' ).
  ENDMETHOD.

  METHOD download_allowed_plain.
    DATA(lv_token) = make( iv_perm = 'D' iv_watermark = abap_false ).
    DATA(ls_view) = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_view-body exp = |*href="/sap/bc/zdh_share/{ lv_token }/download"*| ).
    DATA(ls) = call( iv_path = |/{ lv_token }/download| iv_pass = ls_view-set_pass ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-download ).
  ENDMETHOD.

  METHOD security_headers_present.
    DATA(lv_token) = make( ).
    LOOP AT VALUE string_table( ( `/nope` ) ( |/{ lv_token }| ) ( |/{ lv_token }/content| ) ) INTO DATA(lv_path).
      DATA(ls) = call( lv_path ).
      cl_abap_unit_assert=>assert_equals( act = header( is_resp = ls iv_name = `Cache-Control` ) exp = `no-store` ).
      cl_abap_unit_assert=>assert_equals( act = header( is_resp = ls iv_name = `X-Frame-Options` ) exp = `DENY` ).
      cl_abap_unit_assert=>assert_char_cp( act = header( is_resp = ls iv_name = `Content-Security-Policy` )
                                           exp = `default-src 'self'*frame-ancestors 'none'*` ).
      cl_abap_unit_assert=>assert_equals( act = header( is_resp = ls iv_name = `X-Content-Type-Options` )
                                          exp = `nosniff` ).
    ENDLOOP.
    " Görüntüleyici sayfası içeriği kendi kökeninden gömer; içerik yanıtı yalnız aynı kökende çerçevelenir.
    DATA(lv_pass) = call( |/{ lv_token }| )-set_pass.
    ls = call( iv_path = |/{ lv_token }/content| iv_pass = lv_pass ).
    cl_abap_unit_assert=>assert_equals( act = header( is_resp = ls iv_name = `X-Frame-Options` ) exp = `SAMEORIGIN` ).
    cl_abap_unit_assert=>assert_char_cp( act = header( is_resp = ls iv_name = `Content-Security-Policy` )
                                         exp = `*frame-ancestors 'self'*` ).
  ENDMETHOD.

  METHOD language_from_header.
    DATA(ls) = call( iv_path = `/nope` iv_lang = `ru-RU,ru;q=0.9,en;q=0.5` ).
    cl_abap_unit_assert=>assert_equals( act = ls-lang exp = 'ru' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = '*lang="ru"*' ).
    cl_abap_unit_assert=>assert_equals( act = call( iv_path = `/nope` iv_lang = `uz-Latn-UZ` )-lang exp = 'uz' ).
    cl_abap_unit_assert=>assert_equals( act = call( iv_path = `/nope` iv_lang = `de-DE,tr;q=0.7` )-lang exp = 'tr' ).
    cl_abap_unit_assert=>assert_equals( act = call( iv_path = `/nope` iv_lang = `fr` )-lang exp = 'en' ).
  ENDMETHOD.

  METHOD open_link_logs_once.
    DATA(lv_token) = make( ).
    DATA(ls) = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-viewer ).
    cl_abap_unit_assert=>assert_not_initial( ls-set_pass ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = '*watermark*' ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'O' ) exp = 1 ).
    SELECT SINGLE views FROM zdh_share INTO @DATA(lv_views).
    cl_abap_unit_assert=>assert_equals( act = lv_views exp = 1 ).
  ENDMETHOD.

  METHOD urls_absolute_after_post.
    " Yanıt /jeton/password adresinde durur: göreli adresler /jeton/jeton/... olurdu (404).
    DATA(lv_token) = make( iv_password = `Gizli-Parola-1` iv_perm = 'D' iv_watermark = abap_false ).
    DATA(ls) = call( iv_method = `POST` iv_path = |/{ lv_token }/password|
                     it_form = VALUE #( ( name = `password` value = `Gizli-Parola-1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-viewer ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = |*src="/sap/bc/zdh_share/{ lv_token }/content"*| ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = |*href="/sap/bc/zdh_share/{ lv_token }/download"*| ).
    cl_abap_unit_assert=>assert_false( xsdbool( ls-body CS |="{ lv_token }/| ) ).
    DATA(lv_otp) = make( iv_password = `Gizli-Parola-1` iv_otp = abap_true ).
    ls = call( iv_method = `POST` iv_path = |/{ lv_otp }/password|
               it_form = VALUE #( ( name = `password` value = `Gizli-Parola-1` ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-body exp = |*action="/sap/bc/zdh_share/{ lv_otp }/otp"*| ).
  ENDMETHOD.

  METHOD trashed_or_raised_unavailable.
    DATA(lv_token) = make( ).
    UPDATE zdh_doc SET status = 'T' WHERE doc_id = @c_pub.
    DATA(ls) = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-blocked ).
    cl_abap_unit_assert=>assert_equals( act = ls-reason exp = 'UNAVAIL' ).
    " Gizlilik SHARE_EXT_MAX_CONF (1) üstüne çıkarıldı: bağlantı da kapanır.
    UPDATE zdh_doc SET status = 'A', conf_level = '2' WHERE doc_id = @c_pub.
    ls = call( |/{ lv_token }| ).
    cl_abap_unit_assert=>assert_equals( act = ls-reason exp = 'UNAVAIL' ).
    cl_abap_unit_assert=>assert_equals( act = opens( 'O' ) exp = 0 ).
    UPDATE zdh_doc SET conf_level = '0' WHERE doc_id = @c_pub.
    cl_abap_unit_assert=>assert_equals( act = call( |/{ lv_token }| )-page exp = zcl_dh_share_http=>gc_page-viewer ).
  ENDMETHOD.

  METHOD share_of.
    rs = zcl_dh_share=>find( iv_token ).
    cl_abap_unit_assert=>assert_not_initial( rs-share_id ).
  ENDMETHOD.

  METHOD pdf_file.
    " Tek sayfalık PDF; xref konumları hesaplanır. İstenirse son xref bir akıştır (PDF 1.5).
    DATA(lv_lf) = |\n|.
    DATA(lv) = |%PDF-1.4{ lv_lf }|.
    DATA(lv_o1) = strlen( lv ).
    lv = |{ lv }1 0 obj{ lv_lf }<< /Type /Catalog /Pages 2 0 R >>{ lv_lf }endobj{ lv_lf }|.
    DATA(lv_o2) = strlen( lv ).
    lv = |{ lv }2 0 obj{ lv_lf }<< /Type /Pages /Kids [3 0 R] /Count 1 >>{ lv_lf }endobj{ lv_lf }|.
    DATA(lv_o3) = strlen( lv ).
    lv = |{ lv }3 0 obj{ lv_lf }<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>{ lv_lf }endobj{ lv_lf }|.
    DATA(lv_xref) = strlen( lv ).
    IF iv_xref_stream = abap_true.
      lv = |{ lv }4 0 obj{ lv_lf }<< /Type /XRef /Size 5 /W [1 2 1] /Root 1 0 R /Length 0 >>{ lv_lf }|
        && |stream{ lv_lf }{ lv_lf }endstream{ lv_lf }endobj{ lv_lf }|.
    ELSE.
      lv = |{ lv }xref{ lv_lf }0 4{ lv_lf }0000000000 65535 f { lv_lf }|
        && |{ lv_o1 WIDTH = 10 ALIGN = RIGHT PAD = '0' } 00000 n { lv_lf }|
        && |{ lv_o2 WIDTH = 10 ALIGN = RIGHT PAD = '0' } 00000 n { lv_lf }|
        && |{ lv_o3 WIDTH = 10 ALIGN = RIGHT PAD = '0' } 00000 n { lv_lf }|
        && |trailer{ lv_lf }<< /Size 4 /Root 1 0 R >>{ lv_lf }|.
    ENDIF.
    lv = |{ lv }startxref{ lv_lf }{ lv_xref }{ lv_lf }%%EOF|.
    rs = VALUE #( found = abap_true file_name = `rapor.pdf` mime = `application/pdf`
                  content = cl_abap_codepage=>convert_to( lv ) ).
  ENDMETHOD.

  METHOD audits.
    SELECT COUNT(*) FROM zdh_audit WHERE action = @iv_action INTO @rv.
  ENDMETHOD.

  METHOD watermark_pdf_stamped.
    DATA(ls_share) = share_of( make( iv_kind = 'E' iv_to = `legal@navoimetall.uz` ) ).
    DATA(ls_in) = pdf_file( ).
    DATA(ls) = zcl_dh_share_http=>protect( is_share = ls_share is_file = ls_in ).
    cl_abap_unit_assert=>assert_true( ls-stamped ).
    cl_abap_unit_assert=>assert_false( ls-refused ).
    DATA(lv_len) = xstrlen( ls_in-content ).
    cl_abap_unit_assert=>assert_true( xsdbool( xstrlen( ls-content ) > lv_len ) ).
    DATA(lv_head) = ls-content(lv_len).
    cl_abap_unit_assert=>assert_equals( act = lv_head exp = ls_in-content ).
    " Filigran metni ekran katmanıyla aynı: alıcı · paylaşım · bitiş tarihi.
    DATA(lv_text) = cl_abap_codepage=>convert_from( source = ls-content codepage = `ISO-8859-1` ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = '*/ZdhWm*(legal@navoimetall.uz · *) Tj*/Prev *' ).
    cl_abap_unit_assert=>assert_equals( act = audits( 'WM_SKIP' ) exp = 0 ).
    " Resim damgalanmaz (ekran katmanı ve indirme yasağı sürer).
    ls_in-mime = `image/png`.
    ls = zcl_dh_share_http=>protect( is_share = ls_share is_file = ls_in ).
    cl_abap_unit_assert=>assert_false( ls-stamped ).
    cl_abap_unit_assert=>assert_equals( act = ls-content exp = ls_in-content ).
  ENDMETHOD.

  METHOD plain_share_not_stamped.
    DATA(ls_in) = pdf_file( ).
    DATA(ls) = zcl_dh_share_http=>protect( is_share = share_of( make( iv_perm = 'D' iv_watermark = abap_false ) )
                                           is_file  = ls_in ).
    cl_abap_unit_assert=>assert_false( ls-stamped ).
    cl_abap_unit_assert=>assert_equals( act = ls-content exp = ls_in-content ).
  ENDMETHOD.

  METHOD unstampable_pdf_logged.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    DATA(ls_share) = share_of( make( ) ).
    DATA(ls_in) = pdf_file( iv_xref_stream = abap_true ).
    " Varsayılan: asıl dosya gider (yalnız ekran katmanı), neden denetime yazılır.
    DATA(ls) = zcl_dh_share_http=>protect( is_share = ls_share is_file = ls_in ).
    cl_abap_unit_assert=>assert_false( ls-stamped ).
    cl_abap_unit_assert=>assert_false( ls-refused ).
    cl_abap_unit_assert=>assert_equals( act = ls-content exp = ls_in-content ).
    cl_abap_unit_assert=>assert_equals( act = audits( 'WM_SKIP' ) exp = 1 ).
    SELECT SINGLE detail FROM zdh_audit WHERE action = 'WM_SKIP' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_equals( act = condense( CONV string( lv_detail ) ) exp = `XREF_STREAM` ).
    " SHARE_WM_STRICT = X: damgasız PDF hiç verilmez.
    lt_cfg = VALUE #( ( conf_key = zcl_dh_share_http=>gc_wm_strict conf_value = 'X' ) ).
    go_env->insert_test_data( lt_cfg ).
    ls = zcl_dh_share_http=>protect( is_share = ls_share is_file = ls_in ).
    cl_abap_unit_assert=>assert_true( ls-refused ).
    cl_abap_unit_assert=>assert_false( ls-found ).
    cl_abap_unit_assert=>assert_initial( ls-content ).
    cl_abap_unit_assert=>assert_equals( act = audits( 'WM_BLOCK' ) exp = 1 ).
  ENDMETHOD.

  METHOD password_guesses_throttled.
    DATA(lv_token) = make( iv_password = `Gizli-Parola-1` ).
    DO 10 TIMES.
      call( iv_method = `POST` iv_path = |/{ lv_token }/password|
            it_form = VALUE #( ( name = `password` value = `yanlis` ) ) ).
    ENDDO.
    " 15 dakikada 10 yanlış parola: doğru parola da artık denenmez.
    DATA(ls) = call( iv_method = `POST` iv_path = |/{ lv_token }/password|
                     it_form = VALUE #( ( name = `password` value = `Gizli-Parola-1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-code exp = 429 ).
    cl_abap_unit_assert=>assert_equals( act = ls-reason exp = 'THROTTLE' ).
    cl_abap_unit_assert=>assert_initial( ls-set_pass ).
    " 16 dakika sonra yeniden denenebilir.
    ls = call( iv_method = `POST` iv_path = |/{ lv_token }/password| iv_now = '20261209101600'
               it_form = VALUE #( ( name = `password` value = `Gizli-Parola-1` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-page exp = zcl_dh_share_http=>gc_page-viewer ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_cookie DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS cookie_parsed FOR TESTING.
ENDCLASS.

CLASS ltcl_cookie IMPLEMENTATION.
  METHOD cookie_parsed.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_share_http=>cookie( iv_header = `sap-usercontext=x; ZDH_SHARE_PASS=ab-c_9; other=1`
                                       iv_name   = `ZDH_SHARE_PASS` )
      exp = `ab-c_9` ).
    cl_abap_unit_assert=>assert_initial(
      zcl_dh_share_http=>cookie( iv_header = `XZDH_SHARE_PASS=1` iv_name = `ZDH_SHARE_PASS` ) ).
  ENDMETHOD.
ENDCLASS.
