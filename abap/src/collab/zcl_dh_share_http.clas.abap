"! <p class="shorttext synchronized">DocHub external share link (ICF /sap/bc/zdh_share)</p>
"! Dış paylaşım bağlantısı. Yönlendirme saf yöntemde (route) ve birim testli; IF_HTTP_EXTENSION kabuğu
"! yalnız isteği okur, yanıtı yazar, içeriği getirir, e-postayı gönderir ve kaydeder.
"! Sayfalar sunucuda üretilen düz HTML'dir: dış kaynak, betik yok. Jeton yalnız özetiyle aranır.
CLASS zcl_dh_share_http DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_extension.

    CONSTANTS:
      BEGIN OF gc_page,
        notfound TYPE char10 VALUE 'NOTFOUND',
        blocked  TYPE char10 VALUE 'BLOCKED',
        password TYPE char10 VALUE 'PASSWORD',
        otp      TYPE char10 VALUE 'OTP',
        otp_sent TYPE char10 VALUE 'OTP_SENT',
        viewer   TYPE char10 VALUE 'VIEWER',
        content  TYPE char10 VALUE 'CONTENT',
        download TYPE char10 VALUE 'DOWNLOAD',
      END OF gc_page.
    CONSTANTS gc_cookie TYPE string VALUE `ZDH_SHARE_PASS`.
    CONSTANTS gc_path TYPE string VALUE `/sap/bc/zdh_share`.
    "! ZDH_CONFIG: X ise damgalanamayan PDF filigranlı paylaşımda hiç verilmez (C9).
    CONSTANTS gc_wm_strict TYPE zdh_config-conf_key VALUE 'SHARE_WM_STRICT'.

    TYPES: BEGIN OF ty_state,
             form        TYPE tihttpnvp,
             pass        TYPE string,
             accept_lang TYPE string,
             ip          TYPE string,
             now         TYPE timestampl,
           END OF ty_state.
    TYPES: BEGIN OF ty_response,
             code     TYPE i,
             page     TYPE char10,
             reason   TYPE char10,
             lang     TYPE zdh_lang,
             headers  TYPE tihttpnvp,
             body     TYPE string,
             "! Yeni geçiş (çerez değeri); boşsa çerez yazılmaz.
             set_pass TYPE string,
             "! Gönderilecek tek kullanımlık kod e-postası (kabuk gönderir).
             mail_to  TYPE string,
             mail     TYPE zcl_dh_mail=>ty_mail,
             otp_code TYPE zcl_dh_share=>ty_otp_code,
             share    TYPE zdh_share,
           END OF ty_response.
    TYPES: BEGIN OF ty_file,
             found     TYPE abap_bool,
             file_name TYPE string,
             mime      TYPE string,
             content   TYPE xstring,
             "! PDF sunucuda filigranla damgalandı.
             stamped   TYPE abap_bool,
             "! Damgalanamadı ve SHARE_WM_STRICT açık: içerik verilmez (403).
             refused   TYPE abap_bool,
           END OF ty_file.

    "! @parameter iv_path | Hizmet yolundan sonrası: /jeton, /jeton/password, /jeton/otp, /jeton/verify,
    "!                       /jeton/content, /jeton/download
    CLASS-METHODS route
      IMPORTING iv_method TYPE string
                iv_path   TYPE string
                is_state  TYPE ty_state
      RETURNING VALUE(rs) TYPE ty_response.
    "! Accept-Language'den tr/en/ru/uz (ağırlık sırasıyla ilk desteklenen; yoksa en).
    CLASS-METHODS lang
      IMPORTING iv_accept TYPE string
      RETURNING VALUE(rv) TYPE zdh_lang.
    "! Cookie başlığından ad=değer (ilk eşleşen).
    CLASS-METHODS cookie
      IMPORTING iv_header TYPE string
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    "! Paylaşılan belgenin güncel sürümü (yetki denetimi route'ta, geçişle yapılmıştır).
    CLASS-METHODS content
      IMPORTING is_share  TYPE zdh_share
      RETURNING VALUE(rs) TYPE ty_file.
    "! Filigranlı paylaşımda PDF'i sunucuda damgalar (C9): alıcı dosyayı kaydetse de filigran içinde kalır.
    "! Diğer türler (resim, Office) olduğu gibi gider; ekran katmanı ve indirme yasağı sürer.
    "! Damgalanamayan PDF (xref akışı, şifreli, bozuk) günlüğe yazılır; SHARE_WM_STRICT = X ise verilmez.
    CLASS-METHODS protect
      IMPORTING is_share  TYPE zdh_share
                is_file   TYPE ty_file
      RETURNING VALUE(rs) TYPE ty_file.
    "! Filigran metni: alıcı adresi (yoksa DocHub) · paylaşım kimliğinin başı · bitiş tarihi.
    CLASS-METHODS mark_text
      IMPORTING is_share  TYPE zdh_share
      RETURNING VALUE(rv) TYPE string.

  PRIVATE SECTION.
    CLASS-METHODS page
      IMPORTING iv_lang   TYPE zdh_lang
                iv_title  TYPE string
                iv_inner  TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS t
      IMPORTING iv_lang   TYPE zdh_lang
                iv_key    TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS h
      IMPORTING iv_value  TYPE any
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS attr
      IMPORTING iv_value  TYPE any
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS form_value
      IMPORTING it_form   TYPE tihttpnvp
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS sec_headers
      IMPORTING iv_embed  TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rt) TYPE tihttpnvp.
    CLASS-METHODS not_found
      IMPORTING iv_lang   TYPE zdh_lang
      RETURNING VALUE(rs) TYPE ty_response.
    CLASS-METHODS blocked
      IMPORTING is_share  TYPE zdh_share
                is_state  TYPE ty_state
                iv_lang   TYPE zdh_lang
                iv_reason TYPE char10
      RETURNING VALUE(rs) TYPE ty_response.
    CLASS-METHODS password_page
      IMPORTING iv_token  TYPE string
                iv_lang   TYPE zdh_lang
                iv_error  TYPE abap_bool
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS otp_page
      IMPORTING iv_token    TYPE string
                iv_lang     TYPE zdh_lang
                iv_password TYPE string
      RETURNING VALUE(rv)   TYPE string.
    CLASS-METHODS verify_page
      IMPORTING iv_token    TYPE string
                iv_lang     TYPE zdh_lang
                iv_password TYPE string
                iv_error    TYPE abap_bool
      RETURNING VALUE(rv)   TYPE string.
    CLASS-METHODS viewer_page
      IMPORTING iv_token  TYPE string
                is_share  TYPE zdh_share
                iv_lang   TYPE zdh_lang
      RETURNING VALUE(rv) TYPE string.
    "! Mutlak adres: yanıt /jeton/password gibi alt yollarda durduğu için göreli adres /jeton/jeton/... olurdu.
    CLASS-METHODS url
      IMPORTING iv_token  TYPE string
                iv_op     TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS hidden_pw
      IMPORTING iv_password TYPE string
      RETURNING VALUE(rv)   TYPE string.
    CLASS-METHODS sap_langu
      IMPORTING iv_lang   TYPE zdh_lang
      RETURNING VALUE(rv) TYPE sylangu.
ENDCLASS.


CLASS zcl_dh_share_http IMPLEMENTATION.

  METHOD route.
    DATA lv_rest TYPE string.
    DATA lv_trimmed TYPE string.
    DATA lv_token TYPE string.
    DATA lv_op TYPE string.
    DATA(lv_lang) = lang( is_state-accept_lang ).

    lv_trimmed = iv_path.
    WHILE strlen( lv_trimmed ) > 0 AND lv_trimmed(1) = `/`.
      lv_trimmed = substring( val = lv_trimmed off = 1 ).
    ENDWHILE.
    SPLIT lv_trimmed AT `/` INTO lv_token lv_op lv_rest.
    IF lv_token IS INITIAL OR lv_rest IS NOT INITIAL.
      rs = not_found( lv_lang ).
      RETURN.
    ENDIF.

    DATA(ls_share) = zcl_dh_share=>find( lv_token ).
    IF ls_share-share_id IS INITIAL.
      " Paylaşımsız açılış satırı olmaz; yalnız denetim sayacı (tahmin denemesi izlenir).
      zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = VALUE #( ) iv_action = 'NOTFOUND'
                         iv_detail = is_state-ip ).
      rs = not_found( lv_lang ).
      RETURN.
    ENDIF.

    DATA(lv_op_ok) = SWITCH abap_bool( lv_op
                       WHEN `` OR `content` OR `download` THEN xsdbool( iv_method = `GET` )
                       WHEN `password` OR `otp` OR `verify` THEN xsdbool( iv_method = `POST` ) ).
    IF lv_op_ok = abap_false.
      rs = not_found( lv_lang ).
      RETURN.
    ENDIF.

    DATA(lv_has_pass) = xsdbool( is_state-pass IS NOT INITIAL
                                 AND zcl_dh_share=>pass_valid( iv_pass  = is_state-pass
                                                               iv_share = ls_share-share_id
                                                               iv_now   = is_state-now ) = abap_true ).
    DATA(lv_reason) = zcl_dh_share=>evaluate( is_share = ls_share iv_now = is_state-now ).
    IF lv_reason IS INITIAL AND zcl_dh_share=>doc_unavailable( ls_share ) = abap_true.
      lv_reason = 'UNAVAIL'.
    ENDIF.
    " Son izinli açılışı yapan kişi geçişi sürdükçe içeriği yükleyebilmeli.
    IF lv_reason = 'LIMIT' AND lv_has_pass = abap_true AND ( lv_op = `` OR lv_op = `content` OR lv_op = `download` ).
      CLEAR lv_reason.
    ENDIF.
    IF lv_reason IS NOT INITIAL.
      rs = blocked( is_share = ls_share is_state = is_state iv_lang = lv_lang iv_reason = lv_reason ).
      RETURN.
    ENDIF.

    " Parola tahmini: sınır dolduysa parola denenmez (PBKDF2 de çalıştırılmaz).
    IF ls_share-has_pw = abap_true AND ( lv_op = `password` OR lv_op = `otp` OR lv_op = `verify` )
       AND zcl_dh_share=>pw_throttled( iv_share = ls_share-share_id iv_now = is_state-now ) = abap_true.
      rs = blocked( is_share = ls_share is_state = is_state iv_lang = lv_lang iv_reason = 'THROTTLE' ).
      RETURN.
    ENDIF.

    DATA(lv_password) = form_value( it_form = is_state-form iv_name = `password` ).
    DATA(lv_grant) = abap_false.
    rs = VALUE #( code = 200 lang = lv_lang share = ls_share headers = sec_headers( ) ).

    " Parola gerektiren adımlarda parola her istekte yeniden denetlenir (ara durum saklanmaz).
    IF ls_share-has_pw = abap_true AND ( lv_op = `otp` OR lv_op = `verify` )
       AND zcl_dh_share=>check_password( is_share = ls_share iv_password = lv_password ) = abap_false.
      lv_op = `password`.
    ENDIF.

    CASE lv_op.
      WHEN ``.
        IF lv_has_pass = abap_true.
          rs-page = gc_page-viewer.
          rs-body = viewer_page( iv_token = lv_token is_share = ls_share iv_lang = lv_lang ).
        ELSEIF ls_share-has_pw = abap_true.
          rs-page = gc_page-password.
          rs-body = password_page( iv_token = lv_token iv_lang = lv_lang iv_error = abap_false ).
        ELSEIF ls_share-otp_req = abap_true.
          rs-page = gc_page-otp.
          rs-body = otp_page( iv_token = lv_token iv_lang = lv_lang iv_password = `` ).
        ELSE.
          lv_grant = abap_true.
        ENDIF.

      WHEN `password`.
        IF ls_share-has_pw = abap_true
           AND zcl_dh_share=>check_password( is_share = ls_share iv_password = lv_password ) = abap_false.
          zcl_dh_share=>log_open( iv_share = ls_share-share_id iv_now = is_state-now iv_ip = is_state-ip
                                  iv_result = 'B' iv_reason = 'PASSWORD' ).
          rs-code = 401.
          rs-page = gc_page-password.
          rs-body = password_page( iv_token = lv_token iv_lang = lv_lang iv_error = abap_true ).
        ELSEIF ls_share-otp_req = abap_true.
          rs-page = gc_page-otp.
          rs-body = otp_page( iv_token = lv_token iv_lang = lv_lang iv_password = lv_password ).
        ELSE.
          lv_grant = abap_true.
        ENDIF.

      WHEN `otp`.
        DATA(lv_email) = condense( form_value( it_form = is_state-form iv_name = `email` ) ).
        IF ls_share-otp_req = abap_false.
          rs = not_found( lv_lang ).
          RETURN.
        ENDIF.
        TRY.
            rs-otp_code = zcl_dh_share=>issue_otp( iv_share = ls_share-share_id iv_email = lv_email
                                                   iv_now = is_state-now ).
            rs-mail_to = lv_email.
            rs-mail = zcl_dh_share=>otp_mail( iv_code = rs-otp_code iv_langu = sap_langu( lv_lang ) ).
          CATCH zcx_dh.
            " Aynı yanıt: hangi adresin alıcı olduğu dışarıya söylenmez.
            CLEAR: rs-otp_code, rs-mail_to, rs-mail.
        ENDTRY.
        rs-page = gc_page-otp_sent.
        rs-body = verify_page( iv_token = lv_token iv_lang = lv_lang iv_password = lv_password iv_error = abap_false ).

      WHEN `verify`.
        DATA(lv_code_text) = condense( form_value( it_form = is_state-form iv_name = `code` ) ).
        DATA(lv_ok) = abap_false.
        IF ls_share-otp_req = abap_false.
          rs = not_found( lv_lang ).
          RETURN.
        ENDIF.
        IF strlen( lv_code_text ) = 6 AND lv_code_text CO '0123456789'.
          lv_ok = zcl_dh_share=>verify_otp( iv_share = ls_share-share_id iv_code = CONV zcl_dh_share=>ty_otp_code( lv_code_text )
                                            iv_now = is_state-now ).
        ENDIF.
        IF lv_ok = abap_true.
          lv_grant = abap_true.
        ELSE.
          zcl_dh_share=>log_open( iv_share = ls_share-share_id iv_now = is_state-now iv_ip = is_state-ip
                                  iv_result = 'B' iv_reason = 'OTP' ).
          rs-code = 401.
          rs-page = gc_page-otp_sent.
          rs-body = verify_page( iv_token = lv_token iv_lang = lv_lang iv_password = lv_password iv_error = abap_true ).
        ENDIF.

      WHEN `content` OR `download`.
        IF lv_has_pass = abap_false.
          rs = blocked( is_share = ls_share is_state = is_state iv_lang = lv_lang iv_reason = 'NOPASS' ).
          RETURN.
        ENDIF.
        IF lv_op = `download` AND ( ls_share-perm <> 'D' OR ls_share-watermark = abap_true ).
          rs = blocked( is_share = ls_share is_state = is_state iv_lang = lv_lang iv_reason = 'NODOWN' ).
          RETURN.
        ENDIF.
        rs-page = COND #( WHEN lv_op = `content` THEN gc_page-content ELSE gc_page-download ).
        rs-headers = sec_headers( iv_embed = abap_true ).
    ENDCASE.

    IF lv_grant = abap_true.
      zcl_dh_share=>log_open( iv_share = ls_share-share_id iv_now = is_state-now iv_ip = is_state-ip
                              iv_result = 'O' iv_reason = space ).
      rs-set_pass = zcl_dh_share=>issue_pass( iv_share = ls_share-share_id iv_now = is_state-now ).
      rs-page = gc_page-viewer.
      rs-body = viewer_page( iv_token = lv_token is_share = ls_share iv_lang = lv_lang ).
    ENDIF.
  ENDMETHOD.

  METHOD lang.
    DATA lt_parts TYPE string_table.
    SPLIT to_lower( iv_accept ) AT `,` INTO TABLE lt_parts.
    LOOP AT lt_parts INTO DATA(lv_part).
      DATA(lv_tag) = condense( segment( val = lv_part index = 1 sep = `;` ) ).
      DATA(lv_primary) = segment( val = lv_tag index = 1 sep = `-` ).
      IF lv_primary = `tr` OR lv_primary = `en` OR lv_primary = `ru` OR lv_primary = `uz`.
        rv = lv_primary.
        RETURN.
      ENDIF.
    ENDLOOP.
    rv = 'en'.
  ENDMETHOD.

  METHOD cookie.
    DATA lt_parts TYPE string_table.
    SPLIT iv_header AT `;` INTO TABLE lt_parts.
    LOOP AT lt_parts INTO DATA(lv_part).
      DATA(lv_pair) = condense( lv_part ).
      IF segment( val = lv_pair index = 1 sep = `=` ) = iv_name AND lv_pair CS `=`.
        rv = substring_after( val = lv_pair sub = `=` ).
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD content.
    SELECT SINGLE file_name, repo_id, storage_id, content FROM zdh_doc_ver
      WHERE doc_id = @is_share-target_id
        AND ver_no = ( SELECT cur_ver FROM zdh_doc WHERE doc_id = @is_share-target_id )
      INTO @DATA(ls_ver).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    rs-file_name = ls_ver-file_name.
    rs-mime = zcl_dh_file_rules=>mime_for( CONV #( ls_ver-file_name ) ).
    IF ls_ver-storage_id IS INITIAL.
      rs-content = ls_ver-content.
    ELSE.
      TRY.
          rs-content = zcl_dh_storage_factory=>get( ls_ver-repo_id )->read( CONV #( ls_ver-storage_id ) ).
        CATCH zcx_dh.
          RETURN.
      ENDTRY.
    ENDIF.
    rs-found = abap_true.
  ENDMETHOD.

  METHOD protect.
    rs = is_file.
    IF is_share-watermark = abap_false OR is_file-found = abap_false OR is_file-mime <> `application/pdf`.
      RETURN.
    ENDIF.
    DATA(ls_stamp) = zcl_dh_pdf_stamp=>stamp( iv_pdf = is_file-content iv_text = mark_text( is_share ) ).
    IF ls_stamp-reason IS INITIAL.
      rs-content = ls_stamp-pdf.
      rs-stamped = abap_true.
      RETURN.
    ENDIF.
    IF zcl_dh_config=>get_instance( )->get_value( gc_wm_strict ) = `X`.
      rs-refused = abap_true.
      rs-found = abap_false.
      CLEAR rs-content.
      zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = is_share-share_id iv_action = 'WM_BLOCK'
                         iv_detail = CONV #( ls_stamp-reason ) ).
    ELSE.
      " Asıl dosya gider (yalnız ekran katmanı); neden denetimde görünür.
      zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = is_share-share_id iv_action = 'WM_SKIP'
                         iv_detail = CONV #( ls_stamp-reason ) ).
    ENDIF.
  ENDMETHOD.

  METHOD mark_text.
    DATA lv_until TYPE timestamp.
    lv_until = is_share-expires_at.
    CONVERT TIME STAMP lv_until TIME ZONE 'UTC' INTO DATE DATA(lv_until_date).
    rv = |{ COND string( WHEN is_share-recipient IS NOT INITIAL THEN is_share-recipient
                         ELSE `DocHub` ) } · { is_share-share_id(4) } · { lv_until_date DATE = ISO }|.
  ENDMETHOD.

  METHOD if_http_extension~handle_request.
    DATA lt_form TYPE tihttpnvp.
    DATA lv_now TYPE timestampl.
    " Plan M7b Ruling 3: bu istekteki denetim satırları API kanalı ve istemci IP'siyle.
    zcl_dh_audit=>set_channel( iv_channel = 'A' iv_ip = server->request->get_header_field( `~remote_addr` ) ).
    GET TIME STAMP FIELD lv_now.
    server->request->get_form_fields( CHANGING fields = lt_form ).
    DATA(lv_path) = server->request->get_header_field( '~path_info' ).
    DATA(lv_pass) = cookie( iv_header = server->request->get_header_field( 'cookie' ) iv_name = gc_cookie ).

    DATA(ls) = route( iv_method = to_upper( server->request->get_method( ) )
                      iv_path   = lv_path
                      is_state  = VALUE #( form        = lt_form
                                           pass        = lv_pass
                                           accept_lang = server->request->get_header_field( 'accept-language' )
                                           ip          = server->request->get_header_field( '~remote_addr' )
                                           now         = lv_now ) ).

    server->response->set_status( code = ls-code reason = `` ).
    LOOP AT ls-headers INTO DATA(ls_header).
      server->response->set_header_field( name = ls_header-name value = ls_header-value ).
    ENDLOOP.
    IF ls-set_pass IS NOT INITIAL.
      " HttpOnly; Secure; SameSite=Strict; Path=/sap/bc/zdh_share (30 dakika, sunucuda da sınırlı).
      server->response->set_header_field(
        name  = `Set-Cookie`
        value = |{ gc_cookie }={ ls-set_pass }; Path={ gc_path }; Max-Age={ zcl_dh_share=>gc_pass_seconds }; | &&
                |HttpOnly; Secure; SameSite=Strict| ).
    ENDIF.

    IF ls-page = gc_page-content OR ls-page = gc_page-download.
      DATA(ls_file) = protect( is_share = ls-share is_file = content( ls-share ) ).
      IF ls_file-refused = abap_true.
        server->response->set_status( code = 403 reason = `` ).
        COMMIT WORK.
        RETURN.
      ENDIF.
      IF ls_file-found = abap_false.
        server->response->set_status( code = 404 reason = `` ).
        RETURN.
      ENDIF.
      server->response->set_header_field( name = `Content-Type` value = ls_file-mime ).
      server->response->set_header_field(
        name  = `Content-Disposition`
        value = |{ COND string( WHEN ls-page = gc_page-download THEN `attachment` ELSE `inline` ) }; | &&
                |filename*=UTF-8''{ escape( val = ls_file-file_name format = cl_abap_format=>e_url_full ) }| ).
      server->response->set_data( ls_file-content ).
    ELSE.
      server->response->set_header_field( name = `Content-Type` value = `text/html; charset=utf-8` ).
      server->response->set_cdata( ls-body ).
    ENDIF.

    IF ls-mail_to IS NOT INITIAL.
      TRY.
          zcl_dh_mail=>send_address( is_mail = ls-mail iv_email = ls-mail_to ).
        CATCH zcx_dh.
          zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = ls-share-share_id iv_action = 'MAIL_ERR' ).
      ENDTRY.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD not_found.
    rs = VALUE #( code    = 404
                  page    = gc_page-notfound
                  lang    = iv_lang
                  headers = sec_headers( )
                  body    = page( iv_lang  = iv_lang
                                  iv_title = t( iv_lang = iv_lang iv_key = `NOTFOUND` )
                                  iv_inner = |<p>{ h( t( iv_lang = iv_lang iv_key = `NOTFOUND_TEXT` ) ) }</p>| ) ).
  ENDMETHOD.

  METHOD blocked.
    zcl_dh_share=>log_open( iv_share = is_share-share_id iv_now = is_state-now iv_ip = is_state-ip
                            iv_result = 'B' iv_reason = iv_reason ).
    rs = VALUE #( code    = SWITCH #( iv_reason WHEN 'EXPIRED' OR 'REVOKED' OR 'LIMIT' OR 'UNAVAIL' THEN 410
                                            WHEN 'THROTTLE' THEN 429 ELSE 403 )
                  page    = gc_page-blocked
                  reason  = iv_reason
                  lang    = iv_lang
                  share   = is_share
                  headers = sec_headers( )
                  body    = page( iv_lang  = iv_lang
                                  iv_title = t( iv_lang = iv_lang iv_key = CONV #( iv_reason ) )
                                  iv_inner = |<p>{ h( t( iv_lang = iv_lang iv_key = `CONTACT` ) ) }</p>| ) ).
  ENDMETHOD.

  METHOD password_page.
    rv = page( iv_lang  = iv_lang
               iv_title = t( iv_lang = iv_lang iv_key = `PW_TITLE` )
               iv_inner = COND string( WHEN iv_error = abap_true
                                       THEN |<p class="err">{ h( t( iv_lang = iv_lang iv_key = `PW_WRONG` ) ) }</p>| )
                          && |<form method="post" action="{ url( iv_token = iv_token iv_op = `password` ) }" autocomplete="off">|
                          && |<label>{ h( t( iv_lang = iv_lang iv_key = `PW_LABEL` ) ) }|
                          && |<input type="password" name="password" required autofocus></label>|
                          && |<button type="submit">{ h( t( iv_lang = iv_lang iv_key = `CONTINUE` ) ) }</button></form>| ).
  ENDMETHOD.

  METHOD otp_page.
    rv = page( iv_lang  = iv_lang
               iv_title = t( iv_lang = iv_lang iv_key = `OTP_TITLE` )
               iv_inner = |<p>{ h( t( iv_lang = iv_lang iv_key = `OTP_INFO` ) ) }</p>|
                          && |<form method="post" action="{ url( iv_token = iv_token iv_op = `otp` ) }">{ hidden_pw( iv_password ) }|
                          && |<label>{ h( t( iv_lang = iv_lang iv_key = `EMAIL` ) ) }|
                          && |<input type="email" name="email" required autofocus></label>|
                          && |<button type="submit">{ h( t( iv_lang = iv_lang iv_key = `SEND_CODE` ) ) }</button></form>| ).
  ENDMETHOD.

  METHOD verify_page.
    rv = page( iv_lang  = iv_lang
               iv_title = t( iv_lang = iv_lang iv_key = `OTP_TITLE` )
               iv_inner = COND string( WHEN iv_error = abap_true
                                       THEN |<p class="err">{ h( t( iv_lang = iv_lang iv_key = `CODE_WRONG` ) ) }</p>|
                                       ELSE |<p>{ h( t( iv_lang = iv_lang iv_key = `OTP_SENT` ) ) }</p>| )
                          && |<form method="post" action="{ url( iv_token = iv_token iv_op = `verify` ) }" autocomplete="off">|
                          && hidden_pw( iv_password )
                          && |<label>{ h( t( iv_lang = iv_lang iv_key = `CODE` ) ) }|
                          && |<input name="code" inputmode="numeric" pattern="[0-9]\{6\}" maxlength="6" required autofocus>|
                          && |</label><button type="submit">{ h( t( iv_lang = iv_lang iv_key = `CONTINUE` ) ) }</button>|
                          && |</form>| ).
  ENDMETHOD.

  METHOD viewer_page.
    DATA lv_until TYPE timestamp.
    DATA lv_frame TYPE string.
    SELECT SINGLE title, cur_ver FROM zdh_doc WHERE doc_id = @is_share-target_id INTO @DATA(ls_doc).
    SELECT SINGLE file_name FROM zdh_doc_ver
      WHERE doc_id = @is_share-target_id AND ver_no = @ls_doc-cur_ver INTO @DATA(lv_file).
    DATA(lv_mime) = zcl_dh_file_rules=>mime_for( CONV #( lv_file ) ).
    lv_until = is_share-expires_at.
    DATA(lv_src) = url( iv_token = iv_token iv_op = `content` ).

    IF lv_mime CP 'image/*'.
      lv_frame = |<img class="doc" src="{ lv_src }" alt="{ attr( ls_doc-title ) }">|.
    ELSEIF lv_mime = `application/pdf` OR lv_mime CP 'text/plain*'.
      lv_frame = |<iframe class="doc" src="{ lv_src }" title="{ attr( ls_doc-title ) }"></iframe>|.
    ELSE.
      lv_frame = |<p class="note">{ h( t( iv_lang = iv_lang iv_key = `NO_PREVIEW` ) ) }</p>|.
    ENDIF.
    IF is_share-watermark = abap_true.
      " Filigran katmanı: alıcı adresi (yoksa bağlantı) ve tarih; olayları geçirir, kopyalanamaz.
      DATA(lv_mark) = h( mark_text( is_share ) ).
      DATA(lv_marks) = ``.
      DO 24 TIMES.
        lv_marks = |{ lv_marks }<span>{ lv_mark }</span>|.
      ENDDO.
      lv_frame = |<div class="wrap">{ lv_frame }<div class="watermark" aria-hidden="true">{ lv_marks }</div></div>|.
    ELSE.
      lv_frame = |<div class="wrap">{ lv_frame }</div>|.
    ENDIF.

    rv = page( iv_lang  = iv_lang
               iv_title = condense( CONV string( ls_doc-title ) )
               iv_inner = |<p class="meta">{ h( t( iv_lang = iv_lang iv_key = `SHARED_BY` ) ) }: |
                          && |{ h( is_share-created_by ) } · { h( t( iv_lang = iv_lang iv_key = `VALID_UNTIL` ) ) }: |
                          && |{ lv_until TIMESTAMP = ISO } UTC</p>|
                          && COND string( WHEN is_share-message IS NOT INITIAL
                                          THEN |<p class="msg">{ h( is_share-message ) }</p>| )
                          && lv_frame
                          && COND string( WHEN is_share-perm = 'D' AND is_share-watermark = abap_false
                                          THEN |<p><a class="btn" href="{ url( iv_token = iv_token iv_op = `download` ) }">|
                                               && |{ h( t( iv_lang = iv_lang iv_key = `DOWNLOAD` ) ) }</a></p>| ) ).
  ENDMETHOD.

  METHOD url.
    rv = attr( |{ gc_path }/{ iv_token }/{ iv_op }| ).
  ENDMETHOD.

  METHOD page.
    rv = |<!DOCTYPE html><html lang="{ iv_lang }"><head><meta charset="utf-8">|
      && |<meta name="viewport" content="width=device-width,initial-scale=1">|
      && |<meta name="robots" content="noindex,nofollow"><title>{ h( iv_title ) } · DocHub</title><style>|
      && |body\{margin:0;font-family:Arial,Helvetica,sans-serif;font-size:14px;color:#1d2d3e;background:#f5f6f7\}|
      && |header\{background:#fff;border-bottom:1px solid #d9d9d9;padding:12px 24px;font-weight:bold;color:#0a6ed1\}|
      && |main\{max-width:960px;margin:24px auto;padding:24px;background:#fff;border-radius:8px;|
      && |box-shadow:0 1px 4px rgba(0,0,0,.08)\}h1\{font-size:20px;margin:0 0 12px\}|
      && |label\{display:block;margin:12px 0\}input\{display:block;margin-top:4px;padding:8px;width:280px;|
      && |border:1px solid #89919a;border-radius:4px;font-size:14px\}|
      && |button,.btn\{padding:8px 16px;background:#0a6ed1;color:#fff;border:0;border-radius:4px;|
      && |font-size:14px;cursor:pointer;text-decoration:none;display:inline-block\}|
      && |.err\{color:#bb0000\}.meta,.note,footer\{color:#556b82\}.msg\{white-space:pre-wrap\}|
      && |.wrap\{position:relative;overflow:hidden;border:1px solid #d9d9d9;border-radius:4px\}|
      && |.doc\{display:block;width:100%;height:75vh;border:0;object-fit:contain\}|
      && |.watermark\{position:absolute;inset:0;pointer-events:none;user-select:none;display:flex;flex-wrap:wrap;|
      && |align-content:space-around;justify-content:space-around;transform:rotate(-30deg) scale(1.4);opacity:.18;|
      && |font-size:16px;color:#1d2d3e\}.watermark span\{padding:24px\}|
      && |footer\{max-width:960px;margin:0 auto 24px;font-size:12px;text-align:center\}|
      && |</style></head><body><header>DocHub</header><main><h1>{ h( iv_title ) }</h1>{ iv_inner }</main>|
      && |<footer>{ h( t( iv_lang = iv_lang iv_key = `LOGGED` ) ) }</footer></body></html>|.
  ENDMETHOD.

  METHOD sec_headers.
    rt = VALUE #( ( name = `Cache-Control` value = `no-store` )
                  ( name = `Pragma` value = `no-cache` )
                  ( name = `X-Content-Type-Options` value = `nosniff` )
                  ( name = `Referrer-Policy` value = `no-referrer` )
                  ( name = `X-Robots-Tag` value = `noindex, nofollow` ) ).
    IF iv_embed = abap_true.
      " İçerik yalnız kendi görüntüleyici sayfamızda çerçevelenir.
      APPEND VALUE #( name = `X-Frame-Options` value = `SAMEORIGIN` ) TO rt.
      APPEND VALUE #( name = `Content-Security-Policy` value = `default-src 'self'; frame-ancestors 'self'` ) TO rt.
    ELSE.
      APPEND VALUE #( name = `X-Frame-Options` value = `DENY` ) TO rt.
      APPEND VALUE #( name  = `Content-Security-Policy`
                      value = `default-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; `
                           && `form-action 'self'; base-uri 'none'` ) TO rt.
    ENDIF.
  ENDMETHOD.

  METHOD form_value.
    rv = VALUE #( it_form[ name = iv_name ]-value OPTIONAL ).
  ENDMETHOD.

  METHOD hidden_pw.
    IF iv_password IS NOT INITIAL.
      rv = |<input type="hidden" name="password" value="{ attr( iv_password ) }">|.
    ENDIF.
  ENDMETHOD.

  METHOD h.
    rv = escape( val = CONV string( iv_value ) format = cl_abap_format=>e_html_text ).
  ENDMETHOD.

  METHOD attr.
    rv = escape( val = CONV string( iv_value ) format = cl_abap_format=>e_html_attr ).
  ENDMETHOD.

  METHOD sap_langu.
    " Özbekçe SAP'de kurulu değil: ileti metinleri İngilizceden.
    rv = SWITCH #( iv_lang WHEN 'tr' THEN 'T' WHEN 'ru' THEN 'R' ELSE 'E' ).
  ENDMETHOD.

  METHOD t.
    CASE iv_key.
      WHEN `NOTFOUND`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bağlantı bulunamadı` WHEN 'ru' THEN `Ссылка не найдена`
                               WHEN 'uz' THEN `Havola topilmadi` ELSE `Link not found` ).
      WHEN `NOTFOUND_TEXT`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantı yok ya da hatalı yazılmış.`
                               WHEN 'ru' THEN `Эта ссылка не существует или введена с ошибкой.`
                               WHEN 'uz' THEN `Bu havola mavjud emas yoki xato yozilgan.`
                               ELSE `This link does not exist or was mistyped.` ).
      WHEN `EXPIRED`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantının süresi doldu` WHEN 'ru' THEN `Срок действия ссылки истёк`
                               WHEN 'uz' THEN `Havolaning muddati tugagan` ELSE `This link has expired` ).
      WHEN `UNAVAIL`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu belge artık paylaşımda değil`
                               WHEN 'ru' THEN `Документ больше не доступен по ссылке`
                               WHEN 'uz' THEN `Bu hujjat endi ulashilmaydi` ELSE `This document is no longer shared` ).
      WHEN `THROTTLE`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Çok fazla deneme; 15 dakika sonra yeniden deneyin`
                               WHEN 'ru' THEN `Слишком много попыток; повторите через 15 минут`
                               WHEN 'uz' THEN `Juda ko'p urinish; 15 daqiqadan so'ng qayta urining`
                               ELSE `Too many attempts; try again in 15 minutes` ).
      WHEN `REVOKED`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantı iptal edildi` WHEN 'ru' THEN `Ссылка отозвана`
                               WHEN 'uz' THEN `Havola bekor qilingan` ELSE `This link was revoked` ).
      WHEN `PENDING`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantı onay bekliyor` WHEN 'ru' THEN `Ссылка ожидает утверждения`
                               WHEN 'uz' THEN `Havola tasdiqlanishini kutmoqda` ELSE `This link is awaiting approval` ).
      WHEN `LIMIT`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantının görüntüleme sınırı doldu`
                               WHEN 'ru' THEN `Достигнут лимит просмотров по этой ссылке`
                               WHEN 'uz' THEN `Havola ko‘rishlar chegarasiga yetdi`
                               ELSE `This link has reached its view limit` ).
      WHEN `NODOWN`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantıyla indirme izni yok`
                               WHEN 'ru' THEN `Скачивание по этой ссылке запрещено`
                               WHEN 'uz' THEN `Bu havola orqali yuklab olish mumkin emas`
                               ELSE `Download is not allowed for this link` ).
      WHEN `NOPASS`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Oturumunuz sona erdi` WHEN 'ru' THEN `Сеанс завершён`
                               WHEN 'uz' THEN `Seans tugadi` ELSE `Your session has ended` ).
      WHEN `CONTACT`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bağlantıyı yeniden açın ya da gönderenden yeni bir bağlantı isteyin.`
                               WHEN 'ru' THEN `Откройте ссылку снова или попросите отправителя прислать новую.`
                               WHEN 'uz' THEN `Havolani qayta oching yoki yuboruvchidan yangisini so‘rang.`
                               ELSE `Open the link again or ask the sender for a new one.` ).
      WHEN `PW_TITLE`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu belge parolayla korunuyor` WHEN 'ru' THEN `Документ защищён паролем`
                               WHEN 'uz' THEN `Hujjat parol bilan himoyalangan`
                               ELSE `This document is password protected` ).
      WHEN `PW_LABEL`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Parola` WHEN 'ru' THEN `Пароль` WHEN 'uz' THEN `Parol` ELSE `Password` ).
      WHEN `PW_WRONG`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Parola yanlış.` WHEN 'ru' THEN `Неверный пароль.`
                               WHEN 'uz' THEN `Parol noto‘g‘ri.` ELSE `Wrong password.` ).
      WHEN `CONTINUE`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Devam` WHEN 'ru' THEN `Продолжить`
                               WHEN 'uz' THEN `Davom etish` ELSE `Continue` ).
      WHEN `OTP_TITLE`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `E-posta adresinizi doğrulayın`
                               WHEN 'ru' THEN `Подтвердите адрес электронной почты`
                               WHEN 'uz' THEN `Elektron pochta manzilingizni tasdiqlang`
                               ELSE `Verify your e-mail address` ).
      WHEN `OTP_INFO`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Belgenin paylaşıldığı adresi girin; tek kullanımlık bir kod göndereceğiz.`
                               WHEN 'ru' THEN `Введите адрес, которому отправлен документ; мы вышлем одноразовый код.`
                               WHEN 'uz' THEN `Hujjat yuborilgan manzilni kiriting; bir martalik kod yuboramiz.`
                               ELSE `Enter the address this document was shared with; we will send a one-time code.` ).
      WHEN `EMAIL`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `E-posta` WHEN 'ru' THEN `Эл. почта`
                               WHEN 'uz' THEN `Elektron pochta` ELSE `E-mail` ).
      WHEN `SEND_CODE`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Kod gönder` WHEN 'ru' THEN `Отправить код`
                               WHEN 'uz' THEN `Kod yuborish` ELSE `Send code` ).
      WHEN `OTP_SENT`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Adres eşleşiyorsa bir kod gönderildi; 10 dakika geçerlidir.`
                               WHEN 'ru' THEN `Если адрес совпадает, код отправлен; он действует 10 минут.`
                               WHEN 'uz' THEN `Manzil mos kelsa, kod yuborildi; u 10 daqiqa amal qiladi.`
                               ELSE `If the address matches, a code has been sent; it is valid for 10 minutes.` ).
      WHEN `CODE`.
        rv = SWITCH #( iv_lang WHEN 'ru' THEN `Код` ELSE `Kod` ).
        IF iv_lang = 'en'.
          rv = `Code`.
        ENDIF.
      WHEN `CODE_WRONG`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Kod yanlış ya da süresi dolmuş.` WHEN 'ru' THEN `Код неверен или истёк.`
                               WHEN 'uz' THEN `Kod noto‘g‘ri yoki muddati tugagan.`
                               ELSE `The code is wrong or has expired.` ).
      WHEN `SHARED_BY`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Paylaşan` WHEN 'ru' THEN `Поделился`
                               WHEN 'uz' THEN `Ulashgan` ELSE `Shared by` ).
      WHEN `VALID_UNTIL`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Geçerlilik` WHEN 'ru' THEN `Действует до`
                               WHEN 'uz' THEN `Amal qilish muddati` ELSE `Valid until` ).
      WHEN `DOWNLOAD`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `İndir` WHEN 'ru' THEN `Скачать`
                               WHEN 'uz' THEN `Yuklab olish` ELSE `Download` ).
      WHEN `NO_PREVIEW`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu dosya türü için önizleme yok.`
                               WHEN 'ru' THEN `Предпросмотр для этого типа файла недоступен.`
                               WHEN 'uz' THEN `Bu fayl turi uchun oldindan ko‘rish mavjud emas.`
                               ELSE `Preview is not available for this file type.` ).
      WHEN `LOGGED`.
        rv = SWITCH #( iv_lang WHEN 'tr' THEN `Bu bağlantının tüm açılışları günlüğe yazılır.`
                               WHEN 'ru' THEN `Все открытия этой ссылки записываются в журнал.`
                               WHEN 'uz' THEN `Ushbu havolaning barcha ochilishlari jurnalga yoziladi.`
                               ELSE `All openings of this link are logged.` ).
      WHEN OTHERS.
        rv = iv_key.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
