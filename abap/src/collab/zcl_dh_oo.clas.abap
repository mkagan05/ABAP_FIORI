"! OnlyOffice ile tarayıcıda düzenleme (plan M4 Ruling 4–6).
"! open: yapılandırmayı kurar ve imzalar, oturum satırını döner (yazmaz: RAP eyleminde çağrılır;
"! satırı kaydetme aşaması persist ile yazar). file: tek kullanımlık indirme jetonu. callback:
"! Document Server'ın imzalı geri çağırması; dosya yalnız OO_URL sunucusundan indirilir.
CLASS zcl_dh_oo DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_open,
             config     TYPE string,
             api_url    TYPE string,
             file_token TYPE string,
             check_out  TYPE abap_bool,
             session    TYPE zdh_oo_sess,
           END OF ty_open,
           BEGIN OF ty_file,
             found     TYPE abap_bool,
             gone      TYPE abap_bool,
             file_name TYPE string,
             mime      TYPE string,
             content   TYPE xstring,
           END OF ty_file.
    CONSTANTS: BEGIN OF gc_cfg,
                 url     TYPE zdh_config-conf_key VALUE 'OO_URL',
                 sap_url TYPE zdh_config-conf_key VALUE 'OO_SAP_URL',
                 hours   TYPE zdh_config-conf_key VALUE 'OO_SESSION_HOURS',
               END OF gc_cfg.
    CONSTANTS gc_default_hours TYPE i VALUE 8.

    "! iv_mode: T izleyerek düzenle, S öneri, V salt okunur (E dışarıya sunulmaz).
    CLASS-METHODS open
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_mode   TYPE char1
                iv_user   TYPE syuname
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_open
      RAISING   zcx_dh.
    "! Oturum satırını yazar. iv_separate: RAP eyleminden, ayrı veritabanı bağlantısında hemen
    "! (teslim alma eylemde EML ile); değilse aynı LUW'da ve gerekiyorsa teslim alma da yazılır.
    CLASS-METHODS persist
      IMPORTING is_open     TYPE ty_open
                iv_separate TYPE abap_bool DEFAULT abap_false.
    CLASS-METHODS file
      IMPORTING iv_token  TYPE string
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_file.
    "! Yanıt her zaman {"error":0} ya da {"error":1}.
    CLASS-METHODS callback
      IMPORTING iv_body   TYPE string
                iv_auth   TYPE string
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE string.
    "! Açık oturumun anahtarıyla komut servisine forcesave gönderir (plan M4 Ruling 10).
    CLASS-METHODS force_save
      IMPORTING iv_doc TYPE zdh_uuid
                iv_now TYPE timestampl
      RAISING   zcx_dh.
    "! Nihai sürüm için PDF/A (OnlyOffice ConvertService; plan M4 Ruling 10). Document Server dosyayı
    "! tek kullanımlık jetonla /file'dan indirir (C kipli oturum, 10 dk); çıktı yalnız OO_URL sunucusundan.
    "! Yetki çağıranda (iş). Hatalar: 126 kurulum yok, 127 anahtar yok, 136 dönüştürme hatası.
    CLASS-METHODS convert_pdf
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_ver    TYPE i
                iv_now    TYPE timestampl
      RETURNING VALUE(rv) TYPE xstring
      RAISING   zcx_dh.
    "! OO_URL, OO_SAP_URL ve JWT anahtarı tanımlı mı.
    CLASS-METHODS configured
      RETURNING VALUE(rv) TYPE abap_bool.
    "! ICF isteğinin Authorization başlığını Document Server anahtarıyla doğrular.
    CLASS-METHODS check_request
      IMPORTING iv_auth TYPE string
                iv_now  TYPE timestampl
      RAISING   zcx_dh.
    CLASS-METHODS token_hash
      IMPORTING iv_token TYPE string
      RETURNING VALUE(rv) TYPE zdh_oo_sess-token_hash.
    CLASS-METHODS set_secret_double
      IMPORTING io TYPE REF TO zif_dh_secret.
    CLASS-METHODS set_fetch_double
      IMPORTING io TYPE REF TO zif_dh_oo_fetch.
    "! Birim testleri: persist( iv_separate ) ayrı bağlantı yerine aynı LUW'a yazar.
    CLASS-METHODS set_inline_for_test
      IMPORTING iv TYPE abap_bool.
  PRIVATE SECTION.
    CONSTANTS gc_connection TYPE string VALUE `R/3*ZDH_OO`.
    TYPES: BEGIN OF ty_perm,
             edit     TYPE xsdboolean,
             review   TYPE xsdboolean,
             comment  TYPE xsdboolean,
             download TYPE xsdboolean,
             print    TYPE xsdboolean,
           END OF ty_perm,
           BEGIN OF ty_document,
             file_type   TYPE string,
             key         TYPE string,
             title       TYPE string,
             url         TYPE string,
             permissions TYPE ty_perm,
           END OF ty_document,
           BEGIN OF ty_user,
             id   TYPE string,
             name TYPE string,
           END OF ty_user,
           BEGIN OF ty_review,
             track_changes TYPE xsdboolean,
           END OF ty_review,
           BEGIN OF ty_custom,
             forcesave TYPE xsdboolean,
             review    TYPE ty_review,
           END OF ty_custom,
           BEGIN OF ty_editor,
             mode          TYPE string,
             lang          TYPE string,
             callback_url  TYPE string,
             user          TYPE ty_user,
             customization TYPE ty_custom,
           END OF ty_editor,
           BEGIN OF ty_config,
             document      TYPE ty_document,
             document_type TYPE string,
             editor_config TYPE ty_editor,
           END OF ty_config,
           BEGIN OF ty_cb,
             key    TYPE string,
             status TYPE i,
             url    TYPE string,
             users  TYPE string_table,
           END OF ty_cb,
           BEGIN OF ty_cb_wrap,
             payload TYPE ty_cb,
           END OF ty_cb_wrap,
           BEGIN OF ty_conv,
             end_convert TYPE abap_bool,
             file_url    TYPE string,
             error       TYPE i,
           END OF ty_conv.
    CONSTANTS gc_convert_secs TYPE i VALUE 600.
    CLASS-DATA go_secret TYPE REF TO zif_dh_secret.
    CLASS-DATA go_fetch TYPE REF TO zif_dh_oo_fetch.
    CLASS-DATA gv_inline TYPE abap_bool.
    CLASS-METHODS secret
      RETURNING VALUE(rv) TYPE xstring
      RAISING   zcx_dh.
    CLASS-METHODS fetcher
      RETURNING VALUE(ro) TYPE REF TO zif_dh_oo_fetch.
    CLASS-METHODS config_url
      IMPORTING iv_key    TYPE zdh_config-conf_key
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS origin
      IMPORTING iv_url    TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS new_hex
      IMPORTING iv_bytes  TYPE i
      RETURNING VALUE(rv) TYPE xstring.
    "! Oturum kimliği; UUID üretilemezse (CX_UUID_ERROR) güvenli rastgele 16 bayt.
    CLASS-METHODS new_sess_id
      RETURNING VALUE(rv) TYPE zdh_uuid.
    CLASS-METHODS reject
      IMPORTING iv_doc    TYPE zdh_uuid OPTIONAL
                iv_detail TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS read_callback
      IMPORTING iv_body   TYPE string
                iv_auth   TYPE string
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_cb
      RAISING   zcx_dh.
    CLASS-METHODS release
      IMPORTING iv_doc   TYPE zdh_uuid
                it_users TYPE string_table.
ENDCLASS.

CLASS zcl_dh_oo IMPLEMENTATION.
  METHOD open.
    DATA ls_cfg TYPE ty_config.

    SELECT SINGLE title, cur_ver, co_by, final_lock FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(ls_doc).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    " Önce yetki: hakkı olmayana dosya türü ya da kurulum durumu söylenmez.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    DATA(lv_edit) = xsdbool( iv_mode = 'T' OR iv_mode = 'S' ).
    IF iv_mode <> 'T' AND iv_mode <> 'S' AND iv_mode <> 'V'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '122' iv_v1 = |{ iv_mode }| ).
    ENDIF.
    IF lo_auth->can_read( iv_doc ) = abap_false
       OR ( lv_edit = abap_true AND lo_auth->can_doc( iv_doc_id = iv_doc iv_action = 'CH' ) = abap_false ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    " Kilit, dosya türü ve kurulumdan önce: nihai belgede düzenleme hiçbir koşulda açılmaz.
    IF lv_edit = abap_true AND ls_doc-final_lock = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '129' ).
    ENDIF.
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @iv_doc AND ver_no = @ls_doc-cur_ver INTO @DATA(lv_file).
    DATA(lv_kind) = zcl_dh_version=>file_kind( lv_file ).
    ls_cfg-document_type = SWITCH #( lv_kind WHEN 'DOCX' THEN `word` WHEN 'XLSX' THEN `cell` WHEN 'PPTX' THEN `slide` ).
    IF ls_cfg-document_type IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '125' ).
    ENDIF.
    DATA(lv_oo_url) = config_url( gc_cfg-url ).
    DATA(lv_sap_url) = config_url( gc_cfg-sap_url ).
    IF lv_oo_url IS INITIAL OR lv_sap_url IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '126' ).
    ENDIF.
    DATA(lv_key) = secret( ).

    " Ortak düzenleme: belgede açık düzenleme oturumu (T/S) varsa anahtar paylaşılır; ara kayıt
    " güncel sürümü ilerletse de anahtar aynı kalır. Görüntüleme (V) kendi anahtarıyla açılır ve
    " anahtar vermez. Teslim alanın düzenleme oturumu yoksa başkası düzenleyemez (098).
    SELECT SINGLE doc_key FROM zdh_oo_sess
      WHERE doc_id = @iv_doc AND status = 'O' AND ( edit_mode = 'T' OR edit_mode = 'S' ) AND expires_at > @iv_now
      INTO @DATA(lv_doc_key).
    IF lv_edit = abap_false.
      CLEAR lv_doc_key.
    ENDIF.
    IF lv_edit = abap_true.
      IF ls_doc-co_by IS INITIAL.
        rs-check_out = abap_true.
      ELSEIF ls_doc-co_by <> iv_user AND lv_doc_key IS INITIAL.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '098' ).
      ENDIF.
    ENDIF.
    IF lv_doc_key IS INITIAL.
      lv_doc_key = |{ iv_doc }-{ ls_doc-cur_ver }-{ to_lower( CONV string( new_hex( 5 ) ) ) }|.
    ENDIF.

    rs-file_token = zcl_dh_jwt=>b64url_encode( new_hex( 32 ) ).
    DATA(lv_hours) = gc_default_hours.
    DATA(lv_conf_hours) = zcl_dh_config=>get_instance( )->get_value( gc_cfg-hours ).
    IF lv_conf_hours CO '0123456789' AND lv_conf_hours IS NOT INITIAL.
      lv_hours = lv_conf_hours.
    ENDIF.
    rs-session = VALUE #( sess_id    = new_sess_id( )
                          doc_id     = iv_doc
                          ver_no     = ls_doc-cur_ver
                          doc_key    = lv_doc_key
                          uname      = iv_user
                          edit_mode  = iv_mode
                          token_hash = token_hash( rs-file_token )
                          token_used = abap_false
                          expires_at = cl_abap_tstmp=>add( tstmp = iv_now secs = lv_hours * 3600 )
                          status     = 'O'
                          created_at = iv_now ).

    SELECT SINGLE name FROM zi_dh_wfuservh WHERE uname = @iv_user INTO @DATA(lv_name).
    SELECT SINGLE laiso FROM t002 WHERE spras = @sy-langu INTO @DATA(lv_lang).
    ls_cfg-document = VALUE #( file_type = to_lower( zcl_dh_file_rules=>extension( CONV #( lv_file ) ) )
                               key       = lv_doc_key
                               title     = ls_doc-title
                               url       = |{ lv_sap_url }/file?token={ rs-file_token }|
                               permissions = VALUE #( edit     = xsdbool( iv_mode = 'T' )
                                                      review   = lv_edit
                                                      comment  = abap_true
                                                      download = abap_true
                                                      print    = abap_true ) ).
    ls_cfg-editor_config = VALUE #( mode          = COND #( WHEN lv_edit = abap_true THEN `edit` ELSE `view` )
                                    lang          = COND #( WHEN lv_lang IS INITIAL THEN `en` ELSE to_lower( lv_lang ) )
                                    callback_url  = |{ lv_sap_url }/callback|
                                    user          = VALUE #( id   = iv_user
                                                             name = COND #( WHEN lv_name IS INITIAL THEN CONV string( iv_user )
                                                                            ELSE condense( CONV string( lv_name ) ) ) )
                                    customization = VALUE #( forcesave = lv_edit
                                                             review    = VALUE #( track_changes = xsdbool( iv_mode = 'T' ) ) ) ).
    DATA(lv_json) = /ui2/cl_json=>serialize( data        = ls_cfg
                                             pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).
    " Jeton yapılandırmanın kendisini imzalar; sonra yapılandırmaya eklenir.
    rs-config = |{ substring( val = lv_json len = strlen( lv_json ) - 1 ) },"token":"| &&
                |{ zcl_dh_jwt=>sign( iv_payload = lv_json iv_key = lv_key ) }"\}|.
    rs-api_url = |{ lv_oo_url }/web-apps/apps/api/documents/api.js|.
  ENDMETHOD.

  METHOD persist.
    IF iv_separate = abap_true AND gv_inline = abap_true.
      INSERT zdh_oo_sess FROM @is_open-session.
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = is_open-session-doc_id iv_action = 'OO_OPEN'
                         iv_detail = |{ is_open-session-edit_mode } { is_open-session-ver_no }| ).
      RETURN.
    ENDIF.
    IF iv_separate = abap_true.
      INSERT zdh_oo_sess CONNECTION (gc_connection) FROM @is_open-session.
      COMMIT CONNECTION (gc_connection).
      zcl_dh_audit=>log_committed( iv_obj_type = 'DOC' iv_obj_id = is_open-session-doc_id iv_action = 'OO_OPEN'
                                   iv_detail = |{ is_open-session-edit_mode } { is_open-session-ver_no }| ).
      RETURN.
    ENDIF.
    INSERT zdh_oo_sess FROM @is_open-session.
    IF is_open-check_out = abap_true.
      UPDATE zdh_doc SET co_by = @is_open-session-uname, co_at = @is_open-session-created_at
        WHERE doc_id = @is_open-session-doc_id AND co_by = @space.
    ENDIF.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = is_open-session-doc_id iv_action = 'OO_OPEN'
                       iv_detail = |{ is_open-session-edit_mode } { is_open-session-ver_no }| ).
  ENDMETHOD.

  METHOD file.
    DATA(lv_hash) = token_hash( iv_token ).
    SELECT SINGLE * FROM zdh_oo_sess WHERE token_hash = @lv_hash INTO @DATA(ls_sess).
    IF sy-subrc <> 0 OR iv_token IS INITIAL.
      RETURN.
    ENDIF.
    IF ls_sess-status <> 'O' OR ls_sess-token_used = abap_true OR ls_sess-expires_at <= iv_now.
      rs-gone = abap_true.
      RETURN.
    ENDIF.
    " Tek kullanım: önce işaretlenir (iki eşzamanlı istekten yalnız biri geçer).
    UPDATE zdh_oo_sess SET token_used = @abap_true
      WHERE sess_id = @ls_sess-sess_id AND token_used = @abap_false.
    IF sy-dbcnt <> 1.
      rs-gone = abap_true.
      RETURN.
    ENDIF.
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @ls_sess-doc_id AND ver_no = @ls_sess-ver_no
      INTO @DATA(lv_name).
    TRY.
        rs-content = zcl_dh_version=>content( iv_doc = ls_sess-doc_id iv_ver = ls_sess-ver_no ).
      CATCH zcx_dh.
        RETURN.
    ENDTRY.
    rs-found = abap_true.
    rs-file_name = lv_name.
    rs-mime = zcl_dh_file_rules=>mime_for( CONV #( lv_name ) ).
  ENDMETHOD.

  METHOD callback.
    DATA ls_cb TYPE ty_cb.
    TRY.
        ls_cb = read_callback( iv_body = iv_body iv_auth = iv_auth iv_now = iv_now ).
      CATCH zcx_dh INTO DATA(lx).
        rv = reject( iv_detail = lx->get_text( ) ).
        RETURN.
    ENDTRY.
    " Dönüştürme oturumlarının (C) geri çağırması yoktur; onların anahtarı burada bilinmez sayılır.
    SELECT * FROM zdh_oo_sess WHERE doc_key = @ls_cb-key AND edit_mode <> 'C' INTO TABLE @DATA(lt_sess).
    IF lt_sess IS INITIAL.
      rv = reject( iv_detail = |key { ls_cb-key }| ).
      RETURN.
    ENDIF.
    DATA(ls_first) = lt_sess[ 1 ].
    " Yalnız düzenleme oturumları (T/S) kaydeder ve teslim almayı bırakır; görüntüleme anahtarı bırakmaz.
    DATA lt_users TYPE string_table.
    DATA(lv_live) = abap_false.
    LOOP AT lt_sess INTO DATA(ls_s) WHERE edit_mode <> 'V'.
      INSERT CONV string( ls_s-uname ) INTO TABLE lt_users.
      " Açık (O) düzenleme oturumu süresi geçse de kaydeder: sekmesi uzun süre açık kalan kullanıcının
      " değişiklikleri kaybolmasın, belge teslim alınmış kalmasın. Süre yalnız dosya jetonunu sınırlar;
      " bildirim imzalıdır ve kaydedilen oturum S olduğundan yinelenemez.
      IF ls_s-status = 'O'.
        lv_live = abap_true.
      ENDIF.
    ENDLOOP.
    IF lt_users IS NOT INITIAL.
      APPEND LINES OF ls_cb-users TO lt_users.
    ENDIF.

    CASE ls_cb-status.
      WHEN 2 OR 6.
        IF lv_live = abap_false.
          " Yineleme: kaydedilmiş (S) oturumun durum 2'si yeniden yazılmaz. Kapanmış ya da yalnız
          " görüntüleme anahtarı kaydedemez.
          IF ls_cb-status = 2 AND line_exists( lt_sess[ status = 'S' ] ).
            rv = `{"error":0}`.
          ELSE.
            rv = reject( iv_doc = ls_first-doc_id iv_detail = |session { ls_cb-key }| ).
          ENDIF.
          RETURN.
        ENDIF.
        " SSRF: dosya yalnız yapılandırılmış Document Server'dan indirilir.
        IF origin( ls_cb-url ) IS INITIAL OR origin( ls_cb-url ) <> origin( config_url( gc_cfg-url ) ).
          rv = reject( iv_doc = ls_first-doc_id iv_detail = |url { ls_cb-url }| ).
          RETURN.
        ENDIF.
        TRY.
            DATA(lv_content) = fetcher( )->get( ls_cb-url ).
            SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @ls_first-doc_id AND ver_no = @ls_first-ver_no
              INTO @DATA(lv_name).
            DATA(lv_author) = CONV syuname( COND #( WHEN ls_cb-users IS NOT INITIAL THEN ls_cb-users[ 1 ]
                                                    ELSE ls_first-uname ) ).
            zcl_dh_version=>write( iv_doc = ls_first-doc_id iv_file_name = CONV #( lv_name ) iv_content = lv_content
                                   iv_user = lv_author iv_now = iv_now
                                   iv_note = COND #( WHEN ls_cb-status = 6 THEN `OnlyOffice: ara kayıt` ELSE `OnlyOffice` ) ).
          CATCH zcx_dh INTO DATA(lx_save).
            rv = reject( iv_doc = ls_first-doc_id iv_detail = lx_save->get_text( ) ).
            RETURN.
        ENDTRY.
        IF ls_cb-status = 2.
          UPDATE zdh_oo_sess SET status = 'S' WHERE doc_key = @ls_cb-key.
          release( iv_doc = ls_first-doc_id it_users = lt_users ).
        ENDIF.
      WHEN 4.
        UPDATE zdh_oo_sess SET status = 'C' WHERE doc_key = @ls_cb-key.
        release( iv_doc = ls_first-doc_id it_users = lt_users ).
      WHEN 3 OR 7.
        " Kaydetme hatası: kilit kalır (yönetici bırakır), denetime yazılır.
        UPDATE zdh_oo_sess SET status = 'X' WHERE doc_key = @ls_cb-key.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_first-doc_id iv_action = 'OO_ERR'
                           iv_detail = |status { ls_cb-status }| ).
    ENDCASE.
    rv = `{"error":0}`.
  ENDMETHOD.

  METHOD read_callback.
    DATA ls_wrap TYPE ty_cb_wrap.
    DATA lv_token TYPE string.
    IF iv_auth CP 'Bearer *'.
      lv_token = condense( substring( val = iv_auth off = 7 ) ).
    ELSE.
      FIND PCRE `"token"\s*:\s*"([^"]+)"` IN iv_body SUBMATCHES lv_token.
    ENDIF.
    IF lv_token IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = `format` ).
    ENDIF.
    " Yalnız imzalı yük okunur; gövdenin imzasız alanlarına güvenilmez.
    DATA(lv_payload) = zcl_dh_jwt=>verify( iv_token = lv_token iv_key = secret( ) iv_now = iv_now ).
    /ui2/cl_json=>deserialize( EXPORTING json = lv_payload CHANGING data = ls_wrap ).
    IF ls_wrap-payload-key IS NOT INITIAL.
      rs = ls_wrap-payload.
    ELSE.
      /ui2/cl_json=>deserialize( EXPORTING json = lv_payload CHANGING data = rs ).
    ENDIF.
    IF rs-key IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = `format` ).
    ENDIF.
  ENDMETHOD.

  METHOD release.
    SELECT SINGLE co_by FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(lv_holder).
    IF lv_holder IS NOT INITIAL AND line_exists( it_users[ table_line = CONV string( lv_holder ) ] ).
      UPDATE zdh_doc SET co_by = @space, co_at = 0 WHERE doc_id = @iv_doc.
    ENDIF.
  ENDMETHOD.

  METHOD force_save.
    SELECT SINGLE doc_key FROM zdh_oo_sess
      WHERE doc_id = @iv_doc AND status = 'O' AND ( edit_mode = 'T' OR edit_mode = 'S' ) AND expires_at > @iv_now
      INTO @DATA(lv_doc_key).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = `session` ).
    ENDIF.
    DATA(lv_body) = |\{"c":"forcesave","key":"{ lv_doc_key }"\}|.
    DATA(lv_jwt) = zcl_dh_jwt=>sign( iv_payload = lv_body iv_key = secret( ) ).
    DATA(lv_answer) = fetcher( )->command(
      iv_body = |{ substring( val = lv_body len = strlen( lv_body ) - 1 ) },"token":"{ lv_jwt }"\}|
      iv_auth = |Bearer { lv_jwt }| ).
    " error 0 kaydedildi, 4 değişiklik yok; diğerleri hata.
    IF NOT ( lv_answer CS `"error":0` OR lv_answer CS `"error":4` ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = lv_answer ).
    ENDIF.
  ENDMETHOD.

  METHOD convert_pdf.
    DATA ls_answer TYPE ty_conv.
    DATA(lv_oo_url) = config_url( gc_cfg-url ).
    DATA(lv_sap_url) = config_url( gc_cfg-sap_url ).
    IF lv_oo_url IS INITIAL OR lv_sap_url IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '126' ).
    ENDIF.
    DATA(lv_key) = secret( ).
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @iv_doc AND ver_no = @iv_ver INTO @DATA(lv_file).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = |{ iv_ver }| ).
    ENDIF.
    DATA(lv_token) = zcl_dh_jwt=>b64url_encode( new_hex( 32 ) ).
    DATA(ls_open) = VALUE ty_open(
      session = VALUE #( sess_id    = new_sess_id( )
                         doc_id     = iv_doc
                         ver_no     = iv_ver
                         doc_key    = |{ iv_doc }-{ iv_ver }-pdf-{ to_lower( CONV string( new_hex( 5 ) ) ) }|
                         uname      = sy-uname
                         edit_mode  = 'C'
                         token_hash = token_hash( lv_token )
                         token_used = abap_false
                         expires_at = cl_abap_tstmp=>add( tstmp = iv_now secs = gc_convert_secs )
                         status     = 'O'
                         created_at = iv_now ) ).
    " Document Server dosyayı bu çağrı sürerken ayrı bir HTTP isteğiyle alır: oturum önceden kaydedilir.
    persist( is_open = ls_open iv_separate = abap_true ).
    DATA(lv_body) = |\{"async":false,"filetype":"{ to_lower( zcl_dh_file_rules=>extension( CONV #( lv_file ) ) ) }",| &&
                    |"key":"{ ls_open-session-doc_key }","outputtype":"pdf","pdf":\{"pdfa":true\},| &&
                    |"url":"{ lv_sap_url }/file?token={ lv_token }"\}|.
    DATA(lv_jwt) = zcl_dh_jwt=>sign( iv_payload = lv_body iv_key = lv_key ).
    TRY.
        DATA(lv_answer) = fetcher( )->convert(
          iv_body = |{ substring( val = lv_body len = strlen( lv_body ) - 1 ) },"token":"{ lv_jwt }"\}|
          iv_auth = |Bearer { lv_jwt }| ).
        /ui2/cl_json=>deserialize( EXPORTING json        = lv_answer
                                             pretty_name = /ui2/cl_json=>pretty_mode-camel_case
                                   CHANGING  data        = ls_answer ).
        IF ls_answer-end_convert = abap_false OR ls_answer-file_url IS INITIAL.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = |convert { ls_answer-error }| ).
        ENDIF.
        IF origin( ls_answer-file_url ) <> origin( lv_oo_url ).
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = `origin` ).
        ENDIF.
        rv = fetcher( )->get( ls_answer-file_url ).
        UPDATE zdh_oo_sess SET status = 'C' WHERE sess_id = @ls_open-session-sess_id.
      CATCH zcx_dh INTO DATA(lx).
        UPDATE zdh_oo_sess SET status = 'X' WHERE sess_id = @ls_open-session-sess_id.
        RAISE EXCEPTION lx.
    ENDTRY.
  ENDMETHOD.

  METHOD configured.
    IF config_url( gc_cfg-url ) IS INITIAL OR config_url( gc_cfg-sap_url ) IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        secret( ).
        rv = abap_true.
      CATCH zcx_dh.
        rv = abap_false.
    ENDTRY.
  ENDMETHOD.

  METHOD check_request.
    IF iv_auth NP 'Bearer *'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = `format` ).
    ENDIF.
    zcl_dh_jwt=>verify( iv_token = condense( substring( val = iv_auth off = 7 ) ) iv_key = secret( ) iv_now = iv_now ).
  ENDMETHOD.

  METHOD token_hash.
    TRY.
        cl_abap_message_digest=>calculate_hash_for_raw( EXPORTING if_algorithm  = 'SHA256'
                                                                  if_data       = cl_abap_codepage=>convert_to( iv_token )
                                                        IMPORTING ef_hashxstring = DATA(lv_hash) ).
        rv = lv_hash.
      CATCH cx_abap_message_digest.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD set_secret_double.
    go_secret = io.
  ENDMETHOD.

  METHOD set_inline_for_test.
    gv_inline = iv.
  ENDMETHOD.

  METHOD set_fetch_double.
    go_fetch = io.
  ENDMETHOD.

  METHOD secret.
    IF go_secret IS NOT BOUND.
      go_secret = NEW zcl_dh_secret( ).
    ENDIF.
    rv = go_secret->get( zcl_dh_secret=>gc_oo_jwt ).
  ENDMETHOD.

  METHOD fetcher.
    IF go_fetch IS NOT BOUND.
      go_fetch = NEW zcl_dh_oo_fetch( ).
    ENDIF.
    ro = go_fetch.
  ENDMETHOD.

  METHOD config_url.
    rv = condense( zcl_dh_config=>get_instance( )->get_value( iv_key ) ).
    WHILE rv IS NOT INITIAL AND substring( val = rv off = strlen( rv ) - 1 ) = `/`.
      rv = substring( val = rv len = strlen( rv ) - 1 ).
    ENDWHILE.
  ENDMETHOD.

  METHOD origin.
    " Şema + sunucu (+ kapı), küçük harf; "https://oo.example.com.evil.net" ayrı bir sunucudur.
    FIND PCRE `^(https?://[^/?#]+)` IN iv_url SUBMATCHES rv.
    rv = to_lower( rv ).
  ENDMETHOD.

  METHOD new_sess_id.
    TRY.
        rv = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        rv = new_hex( 16 ).
    ENDTRY.
  ENDMETHOD.

  METHOD new_hex.
    CALL FUNCTION 'GENERATE_SEC_RANDOM'
      EXPORTING
        length = iv_bytes
      IMPORTING
        random = rv
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      CLEAR rv.
    ENDIF.
  ENDMETHOD.

  METHOD reject.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc iv_action = 'OO_ERR' iv_detail = iv_detail ).
    rv = `{"error":1}`.
  ENDMETHOD.
ENDCLASS.
