"! <p class="shorttext synchronized">DocHub sharing rules and access</p>
"! Paylaşım (plan M3 Task 3, Ruling 1–6; spec §6.7). Kurallar ZDH_CONFIG'ten; jeton, parola ve
"! tek kullanımlık kod yalnız özetle saklanır. prepare etkileşim aşamasında (tablolara yazmaz),
"! persist kayıt aşamasında çağrılır; açılış yöntemleri dış bağlantı işleyicisinin LUW'unda.
"! COMMIT çağıranındır.
CLASS zcl_dh_share DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! 6 haneli tek kullanımlık kod (OTP).
    TYPES ty_otp_code TYPE n LENGTH 6.
    TYPES: BEGIN OF ty_req,
             doc_id      TYPE zdh_uuid,
             kind        TYPE zdh_share_kind,
             recipients  TYPE string_table,
             perm        TYPE zdh_share_perm,
             expires_at  TYPE timestampl,
             password    TYPE string,
             max_views   TYPE i,
             watermark   TYPE abap_bool,
             otp_req     TYPE abap_bool,
             notify_read TYPE abap_bool,
             subject     TYPE string,
             message     TYPE string,
           END OF ty_req.
    TYPES: BEGIN OF ty_prepared,
             share    TYPE zdh_share,
             "! Düz jeton: yalnız burada, bir kez (bağlantı ve e-posta için); saklanmaz.
             token    TYPE string,
             url      TYPE string,
             approver TYPE syuname,
             doc      TYPE zdh_doc,
           END OF ty_prepared.
    TYPES tt_prepared TYPE STANDARD TABLE OF ty_prepared WITH EMPTY KEY.
    TYPES: BEGIN OF ty_kpi,
             active          TYPE i,
             external        TYPE i,
             expiring        TYPE i,
             opens_week      TYPE i,
             recipients_week TYPE i,
             blocked_week    TYPE i,
           END OF ty_kpi.
    TYPES: BEGIN OF ty_daily,
             day      TYPE d,
             internal TYPE i,
             external TYPE i,
           END OF ty_daily.
    TYPES tt_daily TYPE STANDARD TABLE OF ty_daily WITH EMPTY KEY.
    TYPES tt_share TYPE STANDARD TABLE OF zdh_share WITH EMPTY KEY.
    TYPES: BEGIN OF ty_rules,
             max_days     TYPE i,
             domains      TYPE string,
             ext_max_conf TYPE i,
             nopw_max     TYPE i,
             approve_conf TYPE i,
             links_active TYPE abap_bool,
             default_days TYPE i,
           END OF ty_rules.

    CONSTANTS:
      BEGIN OF gc_key,
        base_url     TYPE zdh_config-conf_key VALUE 'SHARE_BASE_URL',
        max_days     TYPE zdh_config-conf_key VALUE 'SHARE_MAX_DAYS',
        domains      TYPE zdh_config-conf_key VALUE 'SHARE_DOMAINS',
        ext_max_conf TYPE zdh_config-conf_key VALUE 'SHARE_EXT_MAX_CONF',
        nopw_max     TYPE zdh_config-conf_key VALUE 'SHARE_NOPW_MAX_CONF',
        approve_conf TYPE zdh_config-conf_key VALUE 'SHARE_APPROVE_CONF',
      END OF gc_key.
    CONSTANTS gc_default_max_days TYPE i VALUE 30.
    CONSTANTS gc_default_ext_max_conf TYPE i VALUE 1.
    CONSTANTS gc_default_nopw_max TYPE i VALUE 0.
    CONSTANTS gc_default_approve_conf TYPE i VALUE 1.
    CONSTANTS gc_pbkdf2_iterations TYPE i VALUE 10000.
    CONSTANTS gc_otp_seconds TYPE i VALUE 600.
    CONSTANTS gc_otp_tries TYPE i VALUE 5.
    CONSTANTS gc_pass_seconds TYPE i VALUE 1800.
    "! Kod penceresi: saatte en çok 3 kod ve toplam 5 yanlış deneme (yeni kod sayacı sıfırlamaz).
    CONSTANTS gc_otp_window TYPE i VALUE 3600.
    CONSTANTS gc_otp_issues TYPE i VALUE 3.
    "! Parola: 15 dakikada 10 yanlış denemeden sonra parola denenmez (PBKDF2 de çalışmaz).
    CONSTANTS gc_pw_window TYPE i VALUE 900.
    CONSTANTS gc_pw_tries TYPE i VALUE 10.

    "! Kuralları denetler, satırları ve jetonları hazırlar; yazmaz.
    "! @raising zcx_dh | 100 izin/görünürlük, 101 adres, 102 gizlilik, 103 alan adı, 104 süre, 105 parola,
    "!                   106 adres biçimi, 120 kendine, 121 düzenleme izni, 122 tür/izin, 123 kullanıcı yok
    CLASS-METHODS prepare
      IMPORTING is_req       TYPE ty_req
                iv_user      TYPE syuname DEFAULT sy-uname
                iv_now       TYPE timestampl
      RETURNING VALUE(rt)    TYPE tt_prepared
      RAISING   zcx_dh.
    "! Paylaşım satırları, iç izinler ve bildirimler.
    CLASS-METHODS persist IMPORTING it_prepared TYPE tt_prepared.
    "! Açılabilir mi: boş = evet; NOTFOUND REVOKED PENDING EXPIRED LIMIT.
    CLASS-METHODS evaluate
      IMPORTING is_share         TYPE zdh_share
                iv_now           TYPE timestampl
      RETURNING VALUE(rv_reason) TYPE char10.
    "! Belge dışarıda açılamaz hale geldiyse UNAVAIL: çöpte, silinmiş ya da gizliliği SHARE_EXT_MAX_CONF üstüne çıkmış.
    CLASS-METHODS doc_unavailable
      IMPORTING is_share         TYPE zdh_share
      RETURNING VALUE(rv)        TYPE abap_bool.
    "! Son 15 dakikada 10 yanlış parola (B/PASSWORD) var mı.
    CLASS-METHODS pw_throttled
      IMPORTING iv_share  TYPE zdh_uuid
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS find
      IMPORTING iv_token     TYPE string
      RETURNING VALUE(rs)    TYPE zdh_share.
    CLASS-METHODS check_password
      IMPORTING is_share    TYPE zdh_share
                iv_password TYPE string
      RETURNING VALUE(rv)   TYPE abap_bool.
    "! Yeni kod (öncekini geçersiz kılar). E-posta: alıcıya bağlı paylaşımda yalnız alıcı; bağlantıda izinli alan adı.
    "! Saatlik pencerede en çok 3 kod; pencerede 5 yanlış deneme dolduysa kod verilmez (124).
    CLASS-METHODS issue_otp
      IMPORTING iv_share       TYPE zdh_uuid
                iv_email       TYPE string
                iv_now         TYPE timestampl
      RETURNING VALUE(rv_code) TYPE ty_otp_code
      RAISING   zcx_dh.
    CLASS-METHODS verify_otp
      IMPORTING iv_share  TYPE zdh_uuid
                iv_code   TYPE ty_otp_code
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Parola ve kod geçildikten sonra 30 dakikalık geçiş (çerez değeri).
    CLASS-METHODS issue_pass
      IMPORTING iv_share       TYPE zdh_uuid
                iv_now         TYPE timestampl
      RETURNING VALUE(rv_pass) TYPE string.
    CLASS-METHODS pass_valid
      IMPORTING iv_pass   TYPE string
                iv_share  TYPE zdh_uuid
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Açılış günlüğü; başarılıysa görüntüleme sayacı artar, ilk açılışta istenmişse SHARE_READ bildirimi.
    CLASS-METHODS log_open
      IMPORTING iv_share  TYPE zdh_uuid
                iv_now    TYPE timestampl
                iv_ip     TYPE csequence
                iv_result TYPE char1
                iv_reason TYPE char10.
    "! Yalnız oluşturan ya da yönetici (100). İç paylaşımın izni de kalkar.
    CLASS-METHODS revoke
      IMPORTING iv_share TYPE zdh_uuid
                iv_user  TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Onay bekleyen dış paylaşım: belgenin biriminin yöneticisi ya da yönetici (108).
    "! @parameter rv_token | Onaylanan e-posta paylaşımı için yeni jeton (e-posta bununla gider)
    CLASS-METHODS decide
      IMPORTING iv_share        TYPE zdh_uuid
                iv_approve      TYPE abap_bool
                iv_user         TYPE syuname DEFAULT sy-uname
                iv_now          TYPE timestampl
      RETURNING VALUE(rv_token) TYPE string
      RAISING   zcx_dh.
    "! Geçerli kurallar (yapılandırma, yoksa varsayılan).
    CLASS-METHODS rules RETURNING VALUE(rs) TYPE ty_rules.
    "! Oluşturan, yönetici ya da rolünde SHARE REVOKE olan ve belgeyi görebilen kişi.
    CLASS-METHODS can_revoke
      IMPORTING is_share  TYPE zdh_share
                iv_user   TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Onay bekliyor ve kişi belgenin biriminin yöneticisi ya da yönetici.
    CLASS-METHODS can_decide
      IMPORTING is_share  TYPE zdh_share
                iv_user   TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv) TYPE abap_bool.
    "! Dış alıcıya giden e-posta (gönderenin dilinde): konu 114, belge, ileti, bağlantı, bitiş.
    CLASS-METHODS share_mail
      IMPORTING is_share  TYPE zdh_share
                iv_url    TYPE string
                iv_langu  TYPE sylangu DEFAULT sy-langu
      RETURNING VALUE(rs) TYPE zcl_dh_mail=>ty_mail.
    CLASS-METHODS otp_mail
      IMPORTING iv_code   TYPE ty_otp_code
                iv_langu  TYPE sylangu
      RETURNING VALUE(rs) TYPE zcl_dh_mail=>ty_mail.
    "! Paylaşımlar ekranı göstergeleri: kişinin paylaşımları (yönetici hepsi); hafta = son 7 gün.
    CLASS-METHODS kpi
      IMPORTING iv_user   TYPE syuname DEFAULT sy-uname
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_kpi.
    "! Son 14 gün (UTC günü): iç = o gün verilen kişiye özel paylaşım, dış = başarılı dış açılış
    "! (iç alıcının belgeyi açması okuma isteğinde yazılmaz; okuma yolunda yazma yok).
    CLASS-METHODS daily
      IMPORTING iv_user   TYPE syuname DEFAULT sy-uname
                iv_now    TYPE timestampl
      RETURNING VALUE(rt) TYPE tt_daily.
    CLASS-METHODS sha256
      IMPORTING iv_text        TYPE csequence
      RETURNING VALUE(rv_hash) TYPE zdh_share-token_hash.
    CLASS-METHODS url
      IMPORTING iv_token     TYPE string
      RETURNING VALUE(rv)    TYPE string.
    "! Alan adı izinli mi: liste boşsa hepsi; "*.uz" alt alan adlarını da kapsar.
    CLASS-METHODS domain_allowed
      IMPORTING iv_email  TYPE string
      RETURNING VALUE(rv) TYPE abap_bool.

  PRIVATE SECTION.
    CLASS-METHODS cfg_int
      IMPORTING iv_key    TYPE zdh_config-conf_key
                iv_def    TYPE i
      RETURNING VALUE(rv) TYPE i.
    CLASS-METHODS random_bytes
      IMPORTING iv_length TYPE i
      RETURNING VALUE(rv) TYPE xstring.
    CLASS-METHODS new_token RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS new_id RETURNING VALUE(rv) TYPE zdh_uuid.
    CLASS-METHODS is_email
      IMPORTING iv_email  TYPE string
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS mine
      IMPORTING iv_user   TYPE syuname
      RETURNING VALUE(rt) TYPE tt_share.
    CLASS-METHODS otp_hash
      IMPORTING iv_share  TYPE zdh_uuid
                iv_code   TYPE ty_otp_code
      RETURNING VALUE(rv) TYPE zdh_share-token_hash.
ENDCLASS.

CLASS zcl_dh_share IMPLEMENTATION.
  METHOD prepare.
    DATA lv_external TYPE abap_bool.

    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @is_req-doc_id INTO @DATA(ls_doc).
    IF sy-subrc <> 0 OR zcl_dh_auth=>get( iv_user )->can( iv_action  = 'SH'
                                                          iv_doctype = ls_doc-doctype
                                                          iv_org_id  = ls_doc-org_id
                                                          iv_conf_level = ls_doc-conf_level ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '100' ).
    ENDIF.
    " Paylaşan belgeyi kendisi görmeli (gizlilik, klasör engeli); göremediğini izinle açamaz.
    DATA(lo_auth) = zcl_dh_auth=>get( iv_user ).
    IF lo_auth->can_read( ls_doc-doc_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '100' ).
    ENDIF.
    IF NOT ( is_req-kind = 'E' OR is_req-kind = 'L' OR is_req-kind = 'I' )
       OR NOT ( is_req-perm IS INITIAL OR is_req-perm = 'V' OR is_req-perm = 'D' OR is_req-perm = 'E' ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '122' ).
    ENDIF.
    " Düzenleme izni yalnız belgeyi değiştirebilen kişiden ve yalnız kişiye (dış alıcı düzenleyemez).
    IF is_req-perm = 'E' AND ( is_req-kind <> 'I' OR lo_auth->can_doc( iv_doc_id = ls_doc-doc_id
                                                                      iv_action = 'CH' ) = abap_false ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '121' ).
    ENDIF.
    " İndirilebilir (D) ya da düzenlenebilir (E) paylaşımda alıcı indirebilir: paylaşanın kendisi indirebilmeli (DW).
    IF ( is_req-perm = 'D' OR is_req-perm = 'E' )
       AND lo_auth->can_doc( iv_doc_id = ls_doc-doc_id iv_action = 'DW' ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '100' ).
    ENDIF.
    lv_external = xsdbool( is_req-kind = 'E' OR is_req-kind = 'L' ).
    DATA(lv_conf) = CONV i( ls_doc-conf_level ).
    " Rol paylaşım izinleri (Ruling 5): rollerde SHARE satırı yoksa eski davranış.
    DATA(lv_role_rules) = lo_auth->has_area( 'SHARE' ).
    IF lv_role_rules = abap_true.
      DATA(lv_need) = SWITCH string( is_req-kind WHEN 'I' THEN `INT` WHEN 'E' THEN `EXT` ELSE `LINK` ).
      IF lo_auth->app_allowed( iv_area = 'SHARE' iv_code = lv_need ) = abap_false
         OR ( is_req-kind = 'L' AND is_req-password IS INITIAL
              AND lo_auth->app_allowed( iv_area = 'SHARE' iv_code = `NOPW` ) = abap_false )
         OR ( is_req-perm = 'D' AND lo_auth->app_allowed( iv_area = 'SHARE' iv_code = `DL` ) = abap_false ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '100' ).
      ENDIF.
      " MAXCONF 1 genel, 2 kuruma özel, 3 gizli: belge seviyesi (0'dan) değer - 1'i aşamaz.
      DATA(lv_role_conf) = lo_auth->app_value( iv_area = 'SHARE' iv_code = `MAXCONF` ).
      IF lv_external = abap_true AND lv_role_conf > 0 AND lv_conf > lv_role_conf - 1.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '102' ).
      ENDIF.
    ENDIF.

    IF lv_external = abap_true.
      IF zcl_dh_config=>get_instance( )->get_value( gc_key-base_url ) IS INITIAL.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '101' ).
      ENDIF.
      IF lv_conf > cfg_int( iv_key = gc_key-ext_max_conf iv_def = gc_default_ext_max_conf ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '102' ).
      ENDIF.
    ENDIF.

    " Süre: gelecekte ve en çok SHARE_MAX_DAYS gün.
    DATA(lv_max_days) = cfg_int( iv_key = gc_key-max_days iv_def = gc_default_max_days ).
    " Rolün MAXDAYS değeri her türde (iç dahil) üst sınırdır; genel sınırdan büyükse genel geçerli.
    DATA(lv_role_days) = COND i( WHEN lv_role_rules = abap_true
                                 THEN lo_auth->app_value( iv_area = 'SHARE' iv_code = `MAXDAYS` ) ).
    DATA(lv_cap_all) = xsdbool( lv_role_days > 0 ).
    IF lv_cap_all = abap_true.
      lv_max_days = nmin( val1 = lv_max_days val2 = lv_role_days ).
    ENDIF.
    TRY.
        DATA(lv_seconds) = cl_abap_tstmp=>subtract( tstmp1 = is_req-expires_at tstmp2 = iv_now ).
      CATCH cx_parameter_invalid_range cx_parameter_invalid_type.
        lv_seconds = -1.
    ENDTRY.
    IF lv_seconds <= 0 OR ( ( lv_external = abap_true OR lv_cap_all = abap_true ) AND lv_seconds > lv_max_days * 86400 ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '104' iv_v1 = lv_max_days ).
    ENDIF.

    DATA(lv_needs_pw) = xsdbool( lv_conf > cfg_int( iv_key = gc_key-nopw_max iv_def = gc_default_nopw_max ) ).
    IF is_req-kind = 'L' AND lv_needs_pw = abap_true AND is_req-password IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '105' ).
    ENDIF.

    " Alıcılar: e-postada her adres ayrı paylaşım (ayrı jeton, ayrı açılış günlüğü).
    DATA(lt_to) = is_req-recipients.
    LOOP AT lt_to ASSIGNING FIELD-SYMBOL(<lv_to>).
      <lv_to> = condense( <lv_to> ).
    ENDLOOP.
    DELETE lt_to WHERE table_line IS INITIAL.
    IF is_req-kind = 'L'.
      lt_to = VALUE #( ( `` ) ).
    ELSEIF lt_to IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '106' iv_v1 = `` ).
    ENDIF.
    IF is_req-kind = 'I'.
      LOOP AT lt_to INTO DATA(lv_user).
        DATA(lv_uname) = CONV syuname( to_upper( lv_user ) ).
        IF lv_uname = iv_user.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '120' ).
        ENDIF.
        SELECT SINGLE @abap_true FROM usr02 WHERE bname = @lv_uname INTO @DATA(lv_exists).
        IF sy-subrc <> 0 OR lv_exists = abap_false.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '123' iv_v1 = lv_uname ).
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF is_req-kind = 'E'.
      LOOP AT lt_to INTO DATA(lv_mail).
        IF is_email( lv_mail ) = abap_false.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '106' iv_v1 = lv_mail ).
        ENDIF.
        IF domain_allowed( lv_mail ) = abap_false.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '103' iv_v1 = segment( val = lv_mail sep = `@` index = 2 ) ).
        ENDIF.
      ENDLOOP.
    ENDIF.

    " Onay: belirli gizlilikteki dış paylaşım birim yöneticisine gider (yönetici kendisi paylaşıyorsa gerekmez).
    DATA(lv_status) = CONV zdh_share_status( 'A' ).
    DATA lv_approver TYPE syuname.
    IF lv_external = abap_true
       AND lv_conf >= cfg_int( iv_key = gc_key-approve_conf iv_def = gc_default_approve_conf ).
      lv_approver = zcl_dh_wf_assign=>manager_of( ls_doc-org_id ).
      IF lv_approver <> iv_user.
        lv_status = 'P'.
      ENDIF.
    ENDIF.

    DATA lv_salt TYPE xstring.
    DATA lv_hash TYPE xstring.
    IF is_req-password IS NOT INITIAL AND lv_external = abap_true.
      lv_salt = random_bytes( 16 ).
      lv_hash = zcl_dh_pbkdf2=>derive( iv_password = is_req-password iv_salt = lv_salt
                                       iv_iterations = gc_pbkdf2_iterations iv_length = 32 ).
    ENDIF.

    LOOP AT lt_to INTO DATA(lv_recipient).
      DATA(ls_prep) = VALUE ty_prepared( doc = ls_doc approver = COND #( WHEN lv_status = 'P' THEN lv_approver ) ).
      ls_prep-share = VALUE #( share_id    = new_id( )
                               target_kind = 'D'
                               target_id   = ls_doc-doc_id
                               kind        = is_req-kind
                               recipient   = COND #( WHEN is_req-kind = 'I' THEN to_upper( lv_recipient )
                                                     ELSE to_lower( lv_recipient ) )
                               perm        = COND #( WHEN is_req-perm IS INITIAL THEN 'V' ELSE is_req-perm )
                               expires_at  = is_req-expires_at
                               pw_hash     = lv_hash
                               pw_salt     = lv_salt
                               has_pw      = xsdbool( lv_hash IS NOT INITIAL )
                               max_views   = COND #( WHEN lv_external = abap_true THEN is_req-max_views )
                               watermark   = is_req-watermark
                               " E-postada parola alanı yok: parola gereken gizlilikte alıcıya kod zorunlu.
                               otp_req     = xsdbool( is_req-otp_req = abap_true
                                                      OR ( is_req-kind = 'E' AND lv_needs_pw = abap_true ) )
                               notify_read = is_req-notify_read
                               status      = lv_status
                               subject     = is_req-subject
                               message     = is_req-message
                               created_by  = iv_user
                               created_at  = iv_now ).
      IF lv_external = abap_true.
        ls_prep-token = new_token( ).
        ls_prep-url = url( ls_prep-token ).
        ls_prep-share-token_hash = sha256( ls_prep-token ).
      ENDIF.
      APPEND ls_prep TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD persist.
    DATA lt_share TYPE STANDARD TABLE OF zdh_share WITH EMPTY KEY.
    LOOP AT it_prepared INTO DATA(ls_prep).
      APPEND ls_prep-share TO lt_share.
      IF ls_prep-share-kind = 'I'.
        CONVERT TIME STAMP ls_prep-share-expires_at TIME ZONE 'UTC' INTO DATE DATA(lv_valid_to).
        MODIFY zdh_doc_grant FROM @( VALUE zdh_doc_grant( doc_id     = ls_prep-share-target_id
                                              uname      = ls_prep-share-recipient
                                              perm       = ls_prep-share-perm
                                              valid_to   = lv_valid_to
                                              granted_by = ls_prep-share-created_by
                                              granted_at = ls_prep-share-created_at
                                              share_id   = ls_prep-share-share_id ) ).
        zcl_dh_notif=>add( iv_user   = CONV #( ls_prep-share-recipient )
                           iv_kind   = 'SHARE'
                           it_params = VALUE #( ( CONV #( ls_prep-doc-title ) ) ( CONV #( ls_prep-share-created_by ) ) )
                           iv_link   = zcl_dh_notif=>doc_link( ls_prep-share-target_id )
                           iv_actor  = ls_prep-share-created_by ).
      ENDIF.
      IF ls_prep-share-status = 'P'.
        zcl_dh_notif=>add( iv_user   = ls_prep-approver
                           iv_kind   = 'SHARE_APPR'
                           it_params = VALUE #( ( `ASK` ) ( CONV #( ls_prep-doc-title ) )
                                                ( CONV #( ls_prep-share-recipient ) ) ( CONV #( ls_prep-share-created_by ) ) )
                           iv_link   = `shares`
                           iv_actor  = ls_prep-share-created_by ).
      ENDIF.
    ENDLOOP.
    INSERT zdh_share FROM TABLE @lt_share.
  ENDMETHOD.

  METHOD evaluate.
    IF is_share IS INITIAL.
      rv_reason = 'NOTFOUND'.
    ELSEIF is_share-status = 'X' OR is_share-status = 'J'.
      rv_reason = 'REVOKED'.
    ELSEIF is_share-status = 'P'.
      rv_reason = 'PENDING'.
    ELSEIF iv_now > is_share-expires_at.
      rv_reason = 'EXPIRED'.
    ELSEIF is_share-max_views > 0 AND is_share-views >= is_share-max_views.
      rv_reason = 'LIMIT'.
    ENDIF.
  ENDMETHOD.

  METHOD doc_unavailable.
    IF is_share-target_kind <> 'D'.
      RETURN.
    ENDIF.
    SELECT SINGLE status, conf_level FROM zdh_doc WHERE doc_id = @is_share-target_id INTO @DATA(ls_doc).
    rv = xsdbool( sy-subrc <> 0
                  OR ls_doc-status = 'T'
                  OR ( ( is_share-kind = 'E' OR is_share-kind = 'L' )
                       AND CONV i( ls_doc-conf_level ) > cfg_int( iv_key = gc_key-ext_max_conf
                                                                  iv_def = gc_default_ext_max_conf ) )
                  " Belge sonradan parola gerektiren düzeye çıkarıldıysa parolasız bağlantı açılmaz.
                  OR ( is_share-kind = 'L' AND is_share-has_pw = abap_false
                       AND CONV i( ls_doc-conf_level ) > cfg_int( iv_key = gc_key-nopw_max
                                                                  iv_def = gc_default_nopw_max ) ) ).
  ENDMETHOD.

  METHOD pw_throttled.
    DATA(lv_from) = cl_abap_tstmp=>subtractsecs( tstmp = iv_now secs = gc_pw_window ).
    SELECT COUNT(*) FROM zdh_share_open
      WHERE share_id = @iv_share AND open_result = 'B' AND reason = 'PASSWORD' AND opened_at >= @lv_from AND opened_at <= @iv_now
      INTO @DATA(lv_count).
    rv = xsdbool( lv_count >= gc_pw_tries ).
  ENDMETHOD.

  METHOD find.
    IF iv_token IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_hash) = sha256( iv_token ).
    " Özet hesaplanamazsa boş döner: boş özet iç paylaşım satırlarıyla (özeti boş) eşleşmesin.
    IF lv_hash IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE * FROM zdh_share WHERE token_hash = @lv_hash INTO @rs.
  ENDMETHOD.

  METHOD check_password.
    IF is_share-pw_hash IS INITIAL.
      rv = abap_true.
      RETURN.
    ENDIF.
    IF iv_password IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_hash) = zcl_dh_pbkdf2=>derive( iv_password = iv_password iv_salt = CONV xstring( is_share-pw_salt )
                                           iv_iterations = gc_pbkdf2_iterations iv_length = 32 ).
    rv = xsdbool( lv_hash = CONV xstring( is_share-pw_hash ) ).
  ENDMETHOD.

  METHOD issue_otp.
    DATA lv_rnd TYPE x LENGTH 4.
    SELECT SINGLE * FROM zdh_share WHERE share_id = @iv_share INTO @DATA(ls_share).
    DATA(lv_mail) = to_lower( condense( iv_email ) ).
    IF is_email( lv_mail ) = abap_false
       OR ( ls_share-kind = 'E' AND lv_mail <> to_lower( ls_share-recipient ) ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '106' iv_v1 = iv_email ).
    ENDIF.
    IF ls_share-kind = 'L' AND domain_allowed( lv_mail ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '103' iv_v1 = segment( val = lv_mail sep = `@` index = 2 ) ).
    ENDIF.
    " Pencere: yeni kod deneme sayacını sıfırlamaz; pencere bir saat sonra yenilenir.
    SELECT SINGLE * FROM zdh_share_otp WHERE share_id = @iv_share INTO @DATA(ls_old).
    DATA(ls_otp) = VALUE zdh_share_otp( share_id = iv_share window_from = iv_now ).
    IF sy-subrc = 0 AND ls_old-window_from IS NOT INITIAL
       AND iv_now <= cl_abap_tstmp=>add( tstmp = ls_old-window_from secs = gc_otp_window ).
      ls_otp-window_from = ls_old-window_from.
      ls_otp-tries = ls_old-tries.
      ls_otp-issues = ls_old-issues.
    ENDIF.
    IF ls_otp-issues >= gc_otp_issues OR ls_otp-tries >= gc_otp_tries.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '124' ).
    ENDIF.
    lv_rnd = random_bytes( 4 ).
    IF lv_rnd IS INITIAL.
      " Güvenli rastgele üretilemezse kod verilmez (hep 000000 olurdu).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '124' ).
    ENDIF.
    DATA(lv_int) = CONV i( lv_rnd ).
    rv_code = CONV ty_otp_code( abs( lv_int MOD 1000000 ) ).
    ls_otp-code_hash = otp_hash( iv_share = iv_share iv_code = rv_code ).
    ls_otp-expires_at = cl_abap_tstmp=>add( tstmp = iv_now secs = gc_otp_seconds ).
    ls_otp-issues = ls_otp-issues + 1.
    MODIFY zdh_share_otp FROM @ls_otp.
  ENDMETHOD.

  METHOD verify_otp.
    " Önce denemeyi say (koşullu, tek deyim): eşzamanlı istekler de 5 denemeyi aşamaz.
    UPDATE zdh_share_otp SET tries = tries + 1
      WHERE share_id = @iv_share AND tries < @gc_otp_tries AND expires_at >= @iv_now.
    IF sy-dbcnt <> 1.
      RETURN.
    ENDIF.
    SELECT SINGLE code_hash FROM zdh_share_otp WHERE share_id = @iv_share INTO @DATA(lv_hash).
    IF sy-subrc <> 0 OR otp_hash( iv_share = iv_share iv_code = iv_code ) <> lv_hash.
      RETURN.
    ENDIF.
    DELETE FROM zdh_share_otp WHERE share_id = @iv_share.
    rv = abap_true.
  ENDMETHOD.

  METHOD issue_pass.
    rv_pass = new_token( ).
    INSERT zdh_share_pass FROM @( VALUE zdh_share_pass( pass_hash  = sha256( rv_pass )
                                           share_id   = iv_share
                                           expires_at = cl_abap_tstmp=>add( tstmp = iv_now secs = gc_pass_seconds ) ) ).
  ENDMETHOD.

  METHOD pass_valid.
    IF iv_pass IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_hash) = sha256( iv_pass ).
    SELECT SINGLE @abap_true FROM zdh_share_pass
      WHERE pass_hash = @lv_hash AND share_id = @iv_share AND expires_at >= @iv_now
      INTO @rv.
  ENDMETHOD.

  METHOD log_open.
    SELECT SINGLE * FROM zdh_share WHERE share_id = @iv_share INTO @DATA(ls_share).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    SELECT MAX( open_no ) FROM zdh_share_open WHERE share_id = @iv_share INTO @DATA(lv_no).
    " Eşzamanlı istekler aynı sıra numarasını okur: satır kaybolmasın diye (parola deneme sınırı bu satırları
    " sayar) anahtar doluysa sonraki numara denenir.
    DO 50 TIMES.
      lv_no = lv_no + 1.
      INSERT zdh_share_open FROM @( VALUE zdh_share_open( share_id = iv_share
                                             open_no  = lv_no
                                             opened_at = iv_now
                                             ip       = iv_ip
                                             open_result = iv_result
                                             reason   = iv_reason ) ).
      IF sy-subrc = 0.
        EXIT.
      ENDIF.
    ENDDO.
    IF iv_result <> 'O'.
      RETURN.
    ENDIF.
    UPDATE zdh_share SET views = views + 1 WHERE share_id = @iv_share.
    IF ls_share-views = 0 AND ls_share-notify_read = abap_true.
      SELECT SINGLE title FROM zdh_doc WHERE doc_id = @ls_share-target_id INTO @DATA(lv_title).
      zcl_dh_notif=>add( iv_user   = ls_share-created_by
                         iv_kind   = 'SHARE_READ'
                         it_params = VALUE #( ( CONV #( lv_title ) ) ( CONV #( ls_share-recipient ) ) )
                         iv_link   = zcl_dh_notif=>doc_link( ls_share-target_id )
                         iv_actor  = space ).
    ENDIF.
  ENDMETHOD.

  METHOD revoke.
    SELECT SINGLE * FROM zdh_share WHERE share_id = @iv_share INTO @DATA(ls_share).
    IF sy-subrc <> 0 OR can_revoke( is_share = ls_share iv_user = iv_user ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '100' ).
    ENDIF.
    UPDATE zdh_share SET status = 'X' WHERE share_id = @iv_share.
    IF ls_share-kind = 'I'.
      DELETE FROM zdh_doc_grant WHERE doc_id = @ls_share-target_id AND share_id = @iv_share.
    ENDIF.
  ENDMETHOD.

  METHOD decide.
    SELECT SINGLE * FROM zdh_share WHERE share_id = @iv_share INTO @DATA(ls_share).
    IF sy-subrc <> 0 OR can_decide( is_share = ls_share iv_user = iv_user ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '108' ).
    ENDIF.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @ls_share-target_id INTO @DATA(lv_title).
    DATA(lv_status) = COND zdh_share_status( WHEN iv_approve = abap_true THEN 'A' ELSE 'J' ).
    " E-postayla gidecek bağlantının jetonu saklanmadığından onayda yenisi verilir.
    DATA(lv_hash) = ls_share-token_hash.
    IF iv_approve = abap_true AND ls_share-kind = 'E'.
      rv_token = new_token( ).
      lv_hash = sha256( rv_token ).
    ENDIF.
    UPDATE zdh_share SET status = @lv_status, decided_by = @iv_user, decided_at = @iv_now, token_hash = @lv_hash
      WHERE share_id = @iv_share.
    zcl_dh_notif=>add( iv_user   = ls_share-created_by
                       iv_kind   = 'SHARE_APPR'
                       it_params = VALUE #( ( COND #( WHEN iv_approve = abap_true THEN `OK` ELSE `NO` ) )
                                            ( CONV #( lv_title ) ) ( CONV #( ls_share-recipient ) ) )
                       iv_link   = `shares`
                       iv_actor  = iv_user ).
  ENDMETHOD.

  METHOD rules.
    DATA(lo_config) = zcl_dh_config=>get_instance( ).
    rs = VALUE #( max_days     = cfg_int( iv_key = gc_key-max_days iv_def = gc_default_max_days )
                  domains      = lo_config->get_value( gc_key-domains )
                  ext_max_conf = cfg_int( iv_key = gc_key-ext_max_conf iv_def = gc_default_ext_max_conf )
                  nopw_max     = cfg_int( iv_key = gc_key-nopw_max iv_def = gc_default_nopw_max )
                  approve_conf = cfg_int( iv_key = gc_key-approve_conf iv_def = gc_default_approve_conf )
                  links_active = xsdbool( lo_config->get_value( gc_key-base_url ) IS NOT INITIAL )
                  default_days = lo_config->get_share_days( ) ).
    " Varsayılan süre en uzun dış paylaşım süresini aşmaz; yoksa pencere doğrulama hatasıyla açılır.
    IF rs-max_days > 0 AND rs-default_days > rs-max_days.
      rs-default_days = rs-max_days.
    ENDIF.
  ENDMETHOD.

  METHOD can_revoke.
    DATA(lo_auth) = zcl_dh_auth=>get( iv_user ).
    rv = xsdbool( is_share-created_by = iv_user OR lo_auth->is_admin( ) = abap_true ).
    " Rolünde SHARE REVOKE olan kişi başkasının paylaşımını da iptal eder; yalnız görebildiği belgede.
    IF rv = abap_false AND lo_auth->app_allowed( iv_area = 'SHARE' iv_code = `REVOKE` ) = abap_true.
      rv = lo_auth->can_read( is_share-target_id ).
    ENDIF.
  ENDMETHOD.

  METHOD can_decide.
    IF is_share-status <> 'P'.
      RETURN.
    ENDIF.
    SELECT SINGLE org_id FROM zdh_doc WHERE doc_id = @is_share-target_id INTO @DATA(lv_org).
    rv = xsdbool( ( lv_org IS NOT INITIAL AND zcl_dh_wf_assign=>manager_of( lv_org ) = iv_user )
                  OR zcl_dh_auth=>get( iv_user )->is_admin( ) = abap_true ).
  ENDMETHOD.

  METHOD share_mail.
    DATA lv_until TYPE timestamp.
    SELECT SINGLE title FROM zdh_doc WHERE doc_id = @is_share-target_id INTO @DATA(lv_title).
    rs-subject = zcl_dh_mail=>text( iv_msgno = '114' iv_langu = iv_langu iv_v1 = is_share-created_by ).
    lv_until = is_share-expires_at.
    rs-body = |<html><body style="font-family:Arial,sans-serif;font-size:13px">|
           && |<h2 style="font-size:16px">{ zcl_dh_mail=>html( rs-subject ) }</h2>|
           && |<p>{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '119' iv_langu = iv_langu
                                                          iv_v1 = condense( CONV string( lv_title ) ) ) ) }</p>|.
    IF is_share-message IS NOT INITIAL.
      rs-body = |{ rs-body }<p>{ zcl_dh_mail=>html( is_share-message ) }</p>|.
    ENDIF.
    rs-body = |{ rs-body }<p><a href="{ escape( val = iv_url format = cl_abap_format=>e_html_attr ) }">|
           && |{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '116' iv_langu = iv_langu ) ) }</a></p>|
           && |<p>{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '115' iv_langu = iv_langu
                                                          iv_v1 = |{ lv_until TIMESTAMP = ISO }| ) ) } (UTC)</p>|
           && |</body></html>|.
    IF is_share-subject IS NOT INITIAL.
      rs-subject = |{ rs-subject }: { is_share-subject }|.
    ENDIF.
  ENDMETHOD.

  METHOD otp_mail.
    rs-subject = zcl_dh_mail=>text( iv_msgno = '117' iv_langu = iv_langu iv_v1 = iv_code ).
    rs-body = |<html><body style="font-family:Arial,sans-serif;font-size:13px">|
           && |<h2 style="font-size:20px;letter-spacing:4px">{ iv_code }</h2>|
           && |<p>{ zcl_dh_mail=>html( zcl_dh_mail=>text( iv_msgno = '118' iv_langu = iv_langu ) ) }</p>|
           && |</body></html>|.
  ENDMETHOD.

  METHOD mine.
    IF zcl_dh_auth=>get( iv_user )->is_admin( ) = abap_true.
      SELECT * FROM zdh_share INTO TABLE @rt.
    ELSE.
      SELECT * FROM zdh_share WHERE created_by = @iv_user INTO TABLE @rt.
    ENDIF.
  ENDMETHOD.

  METHOD kpi.
    DATA(lt_share) = mine( iv_user ).
    IF lt_share IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_tomorrow) = cl_abap_tstmp=>add( tstmp = iv_now secs = 86400 ).
    DATA(lv_week_ago) = cl_abap_tstmp=>add( tstmp = iv_now secs = -7 * 86400 ).
    LOOP AT lt_share INTO DATA(ls_share) WHERE status = 'A' AND expires_at >= iv_now.
      rs-active += 1.
      IF ls_share-kind <> 'I'.
        rs-external += 1.
      ENDIF.
      IF ls_share-expires_at <= lv_tomorrow.
        rs-expiring += 1.
      ENDIF.
    ENDLOOP.
    SELECT share_id, open_result FROM zdh_share_open
      FOR ALL ENTRIES IN @lt_share
      WHERE share_id = @lt_share-share_id AND opened_at >= @lv_week_ago AND opened_at <= @iv_now
      INTO TABLE @DATA(lt_open).
    DATA lt_opened TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    LOOP AT lt_open INTO DATA(ls_open).
      IF ls_open-open_result = 'O'.
        rs-opens_week += 1.
        INSERT ls_open-share_id INTO TABLE lt_opened.
      ELSE.
        rs-blocked_week += 1.
      ENDIF.
    ENDLOOP.
    " "Farklı alıcı": açılan farklı paylaşım (bağlantının alıcısı adsızdır).
    rs-recipients_week = lines( lt_opened ).
  ENDMETHOD.

  METHOD daily.
    DATA lv_from TYPE timestampl.
    DATA lv_date TYPE d.
    CONVERT TIME STAMP iv_now TIME ZONE 'UTC' INTO DATE DATA(lv_today).
    DO 14 TIMES.
      APPEND VALUE #( day = lv_today - 14 + sy-index ) TO rt.
    ENDDO.
    DATA(lt_share) = mine( iv_user ).
    IF lt_share IS INITIAL.
      RETURN.
    ENDIF.
    CONVERT DATE rt[ 1 ]-day TIME '000000' INTO TIME STAMP lv_from TIME ZONE 'UTC'.
    SELECT share_id, opened_at FROM zdh_share_open
      FOR ALL ENTRIES IN @lt_share
      WHERE share_id = @lt_share-share_id AND open_result = 'O' AND opened_at >= @lv_from AND opened_at <= @iv_now
      INTO TABLE @DATA(lt_open).
    LOOP AT lt_open INTO DATA(ls_open).
      CONVERT TIME STAMP ls_open-opened_at TIME ZONE 'UTC' INTO DATE lv_date.
      READ TABLE rt ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY day = lv_date.
      IF sy-subrc = 0.
        <ls_day>-external += 1.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_share INTO DATA(ls_share) WHERE kind = 'I' AND created_at >= lv_from AND created_at <= iv_now.
      CONVERT TIME STAMP ls_share-created_at TIME ZONE 'UTC' INTO DATE lv_date.
      READ TABLE rt ASSIGNING <ls_day> WITH KEY day = lv_date.
      IF sy-subrc = 0.
        <ls_day>-internal += 1.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD sha256.
    TRY.
        cl_abap_message_digest=>calculate_hash_for_char( EXPORTING if_algorithm  = 'SHA256'
                                                                   if_data       = iv_text
                                                         IMPORTING ef_hashxstring = DATA(lv_hash) ).
        rv_hash = lv_hash.
      CATCH cx_abap_message_digest.
        CLEAR rv_hash.
    ENDTRY.
  ENDMETHOD.

  METHOD url.
    DATA(lv_base) = zcl_dh_config=>get_instance( )->get_value( gc_key-base_url ).
    WHILE lv_base IS NOT INITIAL AND substring( val = lv_base off = strlen( lv_base ) - 1 len = 1 ) = `/`.
      lv_base = substring( val = lv_base len = strlen( lv_base ) - 1 ).
    ENDWHILE.
    rv = |{ lv_base }/{ iv_token }|.
  ENDMETHOD.

  METHOD domain_allowed.
    DATA(lv_domain) = to_lower( segment( val = iv_email sep = `@` index = 2 ) ).
    DATA(lv_list) = to_lower( zcl_dh_config=>get_instance( )->get_value( gc_key-domains ) ).
    IF lv_list IS INITIAL.
      rv = abap_true.
      RETURN.
    ENDIF.
    SPLIT lv_list AT `,` INTO TABLE DATA(lt_patterns).
    LOOP AT lt_patterns INTO DATA(lv_pattern).
      lv_pattern = condense( lv_pattern ).
      IF lv_pattern IS INITIAL.
        CONTINUE.
      ENDIF.
      IF strlen( lv_pattern ) > 2 AND lv_pattern(2) = `*.`.
        DATA(lv_suffix) = substring( val = lv_pattern off = 1 ).
        IF strlen( lv_domain ) > strlen( lv_suffix )
           AND substring( val = lv_domain off = strlen( lv_domain ) - strlen( lv_suffix ) ) = lv_suffix.
          rv = abap_true.
          RETURN.
        ENDIF.
      ELSEIF lv_domain = lv_pattern.
        rv = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD cfg_int.
    DATA(lv_value) = zcl_dh_config=>get_instance( )->get_value( iv_key ).
    IF lv_value IS INITIAL OR lv_value CN '0123456789'.
      rv = iv_def.
    ELSE.
      rv = lv_value.
    ENDIF.
  ENDMETHOD.

  METHOD random_bytes.
    CALL FUNCTION 'GENERATE_SEC_RANDOM'
      EXPORTING
        length         = iv_length
      IMPORTING
        random         = rv
      EXCEPTIONS
        invalid_length = 1
        no_memory      = 2
        internal_error = 3
        OTHERS         = 4.
    IF sy-subrc <> 0.
      " Güvenli rastgele üretilemezse jeton verilmez (boş jeton find ile hiçbir şeye eşleşmez).
      CLEAR rv.
    ENDIF.
  ENDMETHOD.

  METHOD new_token.
    DATA(lv_b64) = cl_web_http_utility=>encode_x_base64( random_bytes( 32 ) ).
    rv = translate( val = lv_b64 from = `+/` to = `-_` ).
    REPLACE ALL OCCURRENCES OF `=` IN rv WITH ``.
  ENDMETHOD.

  METHOD new_id.
    TRY.
        rv = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD is_email.
    rv = xsdbool( matches( val = iv_email regex = `[^@\s]+@[^@\s]+\.[^@\s]+` ) ).
  ENDMETHOD.

  METHOD otp_hash.
    rv = sha256( |{ iv_share }{ iv_code }| ).
  ENDMETHOD.
ENDCLASS.
