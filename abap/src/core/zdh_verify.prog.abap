*&---------------------------------------------------------------------*
*& ZDH_VERIFY — DocHub sistem doğrulama paketi (docs/bekleyen-kararlar.md bölüm B)
*& Yalnız okur: veritabanına yazmaz, COMMIT yoktur, gizli değer yazdırmaz.
*& Her satır PASS / FAIL / SKIP ve bir ipucu verir. FAIL satırının yedek çözümü
*& docs/yedek/ altındadır (kurulum "Sistem doğrulama paketi").
*& Paket dışı nesneler (doc, collab, reg, qm) dinamik adla okunur: bir paket
*& etkinleşmemiş olsa da rapor etkinleşir ve o satır FAIL/SKIP olur.
*& Yetki: ZDH_APP ACTVT 02 (yönetim).
*&---------------------------------------------------------------------*
REPORT zdh_verify.

PARAMETERS p_days TYPE i DEFAULT 30.
PARAMETERS p_cs AS CHECKBOX DEFAULT abap_true.

CLASS lcl_verify DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             status TYPE c LENGTH 4,
             item   TYPE c LENGTH 3,
             check  TYPE string,
             detail TYPE string,
             hint   TYPE string,
           END OF ty_result.
    TYPES tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY.
    METHODS run RETURNING VALUE(rt) TYPE tt_result.
  PRIVATE SECTION.
    " Tip havuzu ABAP'taki abap_func_exporting / abap_func_importing değerleri (dinamik çağrı).
    CONSTANTS gc_exporting TYPE i VALUE 10.
    CONSTANTS gc_importing TYPE i VALUE 20.
    TYPES: BEGIN OF ty_pse,
             context TYPE c LENGTH 4,
             applic  TYPE c LENGTH 6,
             label   TYPE string,
           END OF ty_pse.
    TYPES: BEGIN OF ty_pair,
             ts         TYPE timestampl,
             created_at TYPE timestampl,
           END OF ty_pair.
    TYPES tt_pair TYPE STANDARD TABLE OF ty_pair WITH EMPTY KEY.
    DATA mt TYPE tt_result.
    METHODS add
      IMPORTING iv_status TYPE string
                iv_item   TYPE string
                iv_check  TYPE string
                iv_detail TYPE string OPTIONAL
                iv_hint   TYPE string OPTIONAL.
    METHODS count_rows
      IMPORTING iv_from       TYPE string
                iv_where      TYPE string OPTIONAL
      RETURNING VALUE(rv_cnt) TYPE i
      RAISING   cx_sy_dynamic_osql_error.
    METHODS quote IMPORTING iv TYPE clike RETURNING VALUE(rv) TYPE string.
    METHODS check_config.
    METHODS check_repo.
    METHODS check_secret.
    METHODS check_cert.
    METHODS check_cert_pse IMPORTING is_pse TYPE ty_pse.
    METHODS check_failed_logon.
    METHODS check_cs_reach.
    METHODS check_auth_views.
    METHODS check_session_assoc.
    METHODS check_qwho.
    METHODS check_action_save.
    METHODS check_action_pairs
      IMPORTING iv_from   TYPE string
                iv_fields TYPE string
                iv_where  TYPE string
                iv_check  TYPE string
                iv_manual TYPE string.
    "! Fonksiyon parametresi için arayüzdeki tiple veri oluşturur (sürüm farkına dayanıklı).
    METHODS param_ref
      IMPORTING iv_func       TYPE string
                iv_param      TYPE string
                iv_default    TYPE string
      RETURNING VALUE(rr_ref) TYPE REF TO data.
    METHODS parse_validto
      IMPORTING ir_cert        TYPE REF TO data
      RETURNING VALUE(rv_date) TYPE d.
ENDCLASS.


CLASS lcl_verify IMPLEMENTATION.

  METHOD run.
    check_config( ).
    check_repo( ).
    check_secret( ).
    check_cert( ).
    check_failed_logon( ).
    check_cs_reach( ).
    check_auth_views( ).
    check_session_assoc( ).
    check_qwho( ).
    check_action_save( ).
    rt = mt.
  ENDMETHOD.

  METHOD add.
    APPEND VALUE #( status = iv_status item = iv_item check = iv_check detail = iv_detail hint = iv_hint ) TO mt.
  ENDMETHOD.

  METHOD quote.
    rv = cl_abap_dyn_prg=>quote( condense( CONV string( iv ) ) ).
  ENDMETHOD.

  METHOD count_rows.
    IF iv_where IS INITIAL.
      SELECT COUNT(*) FROM (iv_from) INTO @rv_cnt.
    ELSE.
      SELECT COUNT(*) FROM (iv_from) WHERE (iv_where) INTO @rv_cnt.
    ENDIF.
  ENDMETHOD.

  METHOD check_config.
    " ZDH_SETUP'ın yazdığı üç anahtar (kurulum 3). Değerler yazdırılmaz, yalnız varlık.
    DATA lt_need TYPE string_table.
    DATA lt_missing TYPE string_table.
    lt_need = VALUE #( ( `MAX_FILE_MB` ) ( `ALLOWED_EXTENSIONS` ) ( `TRASH_DAYS` ) ).
    SELECT conf_key FROM zdh_config INTO TABLE @DATA(lt_keys).
    LOOP AT lt_need INTO DATA(lv_need).
      IF NOT line_exists( lt_keys[ conf_key = lv_need ] ).
        APPEND lv_need TO lt_missing.
      ENDIF.
    ENDLOOP.
    IF lt_missing IS INITIAL.
      add( iv_status = `PASS` iv_item = `CFG` iv_check = `ZDH_CONFIG temel satırlar`
           iv_detail = |{ lines( lt_keys ) } satır| ).
    ELSE.
      add( iv_status = `FAIL` iv_item = `CFG` iv_check = `ZDH_CONFIG temel satırlar`
           iv_detail = |Eksik: { concat_lines_of( table = lt_missing sep = `, ` ) }|
           iv_hint   = `ZDH_SETUP'ı çalıştırın (kurulum 3).` ).
    ENDIF.
  ENDMETHOD.

  METHOD check_repo.
    SELECT repo_id, storage_kind, active FROM zdh_repo INTO TABLE @DATA(lt_repo).
    IF lt_repo IS INITIAL.
      add( iv_status = `FAIL` iv_item = `CFG` iv_check = `ZDH_REPO depo satırı`
           iv_detail = `Depo tanımı yok`
           iv_hint   = `Geliştirmede ZDH_SETUP (ZD), üretimde Yönetim > Depolar ile OAC0 kimliği (kurulum 8).` ).
      RETURN.
    ENDIF.
    DATA(lv_list) = REDUCE string( INIT s = `` FOR r IN lt_repo
                                   NEXT s = s && COND #( WHEN s IS NOT INITIAL THEN `, ` )
                                            && |{ r-repo_id }/{ r-storage_kind }{ COND #( WHEN r-active = abap_true THEN `` ELSE `(pasif)` ) }| ).
    IF line_exists( lt_repo[ active = abap_true ] ).
      add( iv_status = `PASS` iv_item = `CFG` iv_check = `ZDH_REPO depo satırı` iv_detail = lv_list ).
    ELSE.
      add( iv_status = `FAIL` iv_item = `CFG` iv_check = `ZDH_REPO depo satırı` iv_detail = lv_list
           iv_hint   = `Etkin depo yok: Yönetim > Depolar'da bir depoyu etkinleştirin.` ).
    ENDIF.
  ENDMETHOD.

  METHOD check_secret.
    " Yalnız satırın varlığı; değer okunmaz ve yazdırılmaz.
    TRY.
        DATA(lv_cnt) = count_rows( iv_from = `ZDH_SECRET` iv_where = |SECRET_KEY = { quote( 'OO_JWT' ) }| ).
        IF lv_cnt > 0.
          add( iv_status = `PASS` iv_item = `CFG` iv_check = `ZDH_SECRET OO_JWT satırı` iv_detail = `Var (değer gösterilmez)` ).
        ELSE.
          add( iv_status = `FAIL` iv_item = `CFG` iv_check = `ZDH_SECRET OO_JWT satırı` iv_detail = `Yok`
               iv_hint   = `OnlyOffice kuruluysa ZDH_OO_SECRET ile anahtarı girin (kurulum 13.5); kurulmadıysa yok sayın.` ).
        ENDIF.
      CATCH cx_sy_dynamic_osql_error.
        add( iv_status = `FAIL` iv_item = `CFG` iv_check = `ZDH_SECRET OO_JWT satırı` iv_detail = `Tablo okunamadı`
             iv_hint   = `ZDOCHUB_COLLAB paketi etkin mi (kurulum 13.1)?` ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_cert.
    " B6: STRUST'taki PSE'lerin sertifika bitişi okunabiliyor mu.
    DATA lt_pse TYPE STANDARD TABLE OF ty_pse WITH EMPTY KEY.
    lt_pse = VALUE #( ( context = 'SSLC' applic = 'ANONYM' label = `SSL client Anonymous` )
                      ( context = 'SSLC' applic = 'DFAULT' label = `SSL client Standard` )
                      ( context = 'SSLS' applic = 'DFAULT' label = `SSL server Standard` )
                      ( context = 'SSFA' applic = 'ZDHOO'  label = `SSF ZDHOO (gizli anahtar zarfı)` ) ).
    LOOP AT lt_pse INTO DATA(ls_pse).
      check_cert_pse( ls_pse ).
    ENDLOOP.
  ENDMETHOD.

  METHOD check_cert_pse.
    DATA lt_ptab TYPE abap_func_parmbind_tab.
    DATA lt_etab TYPE abap_func_excpbind_tab.
    DATA lv_own TYPE d.
    DATA lv_min TYPE d.
    DATA lv_count TYPE i.
    FIELD-SYMBOLS <ls_id> TYPE any.
    FIELD-SYMBOLS <lv_comp> TYPE any.
    FIELD-SYMBOLS <lt_list> TYPE ANY TABLE.
    FIELD-SYMBOLS <lv_line> TYPE any.

    DATA(lv_check) = |Sertifika bitişi: { is_pse-label }|.
    DATA(lv_hint) = `Okunamazsa Sunucular ekranı "—" gösterir; yedek: bitiş tarihi ZDH_SERVER'a elle girilir (B6).`.

    DATA(lr_id) = param_ref( iv_func = `SSFR_GET_OWNCERTIFICATE` iv_param = `IS_STRUST_IDENTITY` iv_default = `` ).
    IF lr_id IS INITIAL.
      add( iv_status = `SKIP` iv_item = `B6` iv_check = lv_check iv_detail = `SSFR_* arayüzü bulunamadı` iv_hint = lv_hint ).
      RETURN.
    ENDIF.
    ASSIGN lr_id->* TO <ls_id>.
    ASSIGN COMPONENT 'PSE_CONTEXT' OF STRUCTURE <ls_id> TO <lv_comp>.
    IF sy-subrc <> 0.
      add( iv_status = `SKIP` iv_item = `B6` iv_check = lv_check iv_detail = `Kimlik yapısında PSE_CONTEXT yok` iv_hint = lv_hint ).
      RETURN.
    ENDIF.
    <lv_comp> = is_pse-context.
    ASSIGN COMPONENT 'PSE_APPLIC' OF STRUCTURE <ls_id> TO <lv_comp>.
    IF sy-subrc = 0.
      <lv_comp> = is_pse-applic.
    ENDIF.

    lt_etab = VALUE #( ( name = 'OTHERS' value = 1 ) ).
    TRY.
        " Kendi sertifikası (SSL server / SSF için asıl bitiş).
        DATA(lr_own) = param_ref( iv_func = `SSFR_GET_OWNCERTIFICATE` iv_param = `EV_CERTIFICATE` iv_default = `XSTRING` ).
        lt_ptab = VALUE #( ( name = 'IS_STRUST_IDENTITY' kind = gc_exporting value = lr_id )
                           ( name = 'EV_CERTIFICATE'     kind = gc_importing value = lr_own ) ).
        CALL FUNCTION 'SSFR_GET_OWNCERTIFICATE' PARAMETER-TABLE lt_ptab EXCEPTION-TABLE lt_etab.
        IF sy-subrc <> 0.
          add( iv_status = `SKIP` iv_item = `B6` iv_check = lv_check
               iv_detail = |PSE yok ya da okunamadı ({ is_pse-context }/{ is_pse-applic })|
               iv_hint   = COND #( WHEN is_pse-context = 'SSFA' THEN `ZDHOO yalnız OnlyOffice kuruluysa gerekir (kurulum 13.4).`
                                   ELSE lv_hint ) ).
          RETURN.
        ENDIF.
        lv_own = parse_validto( lr_own ).

        " Güvenilen sertifikalar (SSL client için karşı sunucunun zinciri).
        DATA(lr_list) = param_ref( iv_func = `SSFR_GET_CERTIFICATELIST` iv_param = `ET_CERTIFICATELIST` iv_default = `` ).
        IF lr_list IS NOT INITIAL.
          lt_ptab = VALUE #( ( name = 'IS_STRUST_IDENTITY' kind = gc_exporting value = lr_id )
                             ( name = 'ET_CERTIFICATELIST' kind = gc_importing value = lr_list ) ).
          CALL FUNCTION 'SSFR_GET_CERTIFICATELIST' PARAMETER-TABLE lt_ptab EXCEPTION-TABLE lt_etab.
          IF sy-subrc = 0.
            ASSIGN lr_list->* TO <lt_list>.
            LOOP AT <lt_list> ASSIGNING <lv_line>.
              DATA(lv_to) = parse_validto( REF #( <lv_line> ) ).
              IF lv_to IS NOT INITIAL.
                lv_count = lv_count + 1.
                IF lv_min IS INITIAL OR lv_to < lv_min.
                  lv_min = lv_to.
                ENDIF.
              ENDIF.
            ENDLOOP.
          ENDIF.
        ENDIF.
      CATCH cx_sy_dyn_call_error INTO DATA(lx_call).
        add( iv_status = `SKIP` iv_item = `B6` iv_check = lv_check iv_detail = lx_call->get_text( ) iv_hint = lv_hint ).
        RETURN.
    ENDTRY.

    IF lv_own IS INITIAL.
      add( iv_status = `FAIL` iv_item = `B6` iv_check = lv_check iv_detail = `Bitiş tarihi okunamadı` iv_hint = lv_hint ).
      RETURN.
    ENDIF.
    DATA(lv_detail) = |Kendi: { lv_own DATE = ISO }|.
    IF lv_count > 0.
      lv_detail = |{ lv_detail }; güvenilen { lv_count } sertifika, en erken { lv_min DATE = ISO }|.
    ENDIF.
    IF lv_own - sy-datlo < p_days.
      add( iv_status = `FAIL` iv_item = `B6` iv_check = lv_check iv_detail = lv_detail
           iv_hint   = |Kendi sertifikanın bitişine { p_days } günden az kaldı: STRUST'ta yenileyin.| ).
    ELSE.
      add( iv_status = `PASS` iv_item = `B6` iv_check = lv_check iv_detail = lv_detail ).
    ENDIF.
  ENDMETHOD.

  METHOD param_ref.
    " FUPARAREF: işlev modülü parametresinin tipi. Bulunamazsa varsayılan tip (boşsa referans boş kalır).
    DATA lv_type TYPE string.
    DATA(lv_where) = |FUNCNAME = { quote( iv_func ) } AND PARAMETER = { quote( iv_param ) } AND R3STATE = 'A'|.
    TRY.
        SELECT SINGLE structure FROM ('FUPARAREF') WHERE (lv_where) INTO @lv_type.
      CATCH cx_sy_dynamic_osql_error.
        CLEAR lv_type.
    ENDTRY.
    IF lv_type IS INITIAL.
      lv_type = iv_default.
    ENDIF.
    IF lv_type IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        CREATE DATA rr_ref TYPE (lv_type).
      CATCH cx_sy_create_data_error.
        CLEAR rr_ref.
    ENDTRY.
  ENDMETHOD.

  METHOD parse_validto.
    " Sertifika ikiliği → SSFC_PARSE_CERTIFICATE VALIDTO (YYYYMMDDhhmmss…; biçim farkına karşı yalnız rakamlar).
    DATA lt_ptab TYPE abap_func_parmbind_tab.
    DATA lt_etab TYPE abap_func_excpbind_tab.
    DATA lv_cert TYPE xstring.
    FIELD-SYMBOLS <lv_any> TYPE any.
    FIELD-SYMBOLS <lv_to> TYPE any.

    IF ir_cert IS INITIAL.
      RETURN.
    ENDIF.
    ASSIGN ir_cert->* TO <lv_any>.
    DATA lv_kind TYPE c LENGTH 1.
    DATA lv_ckind TYPE c LENGTH 1.
    DESCRIBE FIELD <lv_any> TYPE lv_kind.
    CASE lv_kind.
      WHEN 'y' OR 'X'.
        lv_cert = <lv_any>.
      WHEN 'u' OR 'v'.
        " Satır yapısıysa ilk xstring bileşeni.
        DO.
          ASSIGN COMPONENT sy-index OF STRUCTURE <lv_any> TO FIELD-SYMBOL(<lv_comp>).
          IF sy-subrc <> 0.
            EXIT.
          ENDIF.
          DESCRIBE FIELD <lv_comp> TYPE lv_ckind.
          IF lv_ckind = 'y'.
            lv_cert = <lv_comp>.
            EXIT.
          ENDIF.
        ENDDO.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    IF lv_cert IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lr_cert) = param_ref( iv_func = `SSFC_PARSE_CERTIFICATE` iv_param = `CERTIFICATE` iv_default = `XSTRING` ).
    DATA(lr_to) = param_ref( iv_func = `SSFC_PARSE_CERTIFICATE` iv_param = `VALIDTO` iv_default = `STRING` ).
    IF lr_cert IS INITIAL OR lr_to IS INITIAL.
      RETURN.
    ENDIF.
    ASSIGN lr_cert->* TO <lv_any>.
    <lv_any> = lv_cert.
    lt_ptab = VALUE #( ( name = 'CERTIFICATE' kind = gc_exporting value = lr_cert )
                       ( name = 'VALIDTO'     kind = gc_importing value = lr_to ) ).
    lt_etab = VALUE #( ( name = 'OTHERS' value = 1 ) ).
    TRY.
        CALL FUNCTION 'SSFC_PARSE_CERTIFICATE' PARAMETER-TABLE lt_ptab EXCEPTION-TABLE lt_etab.
      CATCH cx_sy_dyn_call_error.
        RETURN.
    ENDTRY.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    ASSIGN lr_to->* TO <lv_to>.
    DATA(lv_digits) = replace( val = CONV string( <lv_to> ) regex = `[^0-9]` with = `` occ = 0 ).
    IF strlen( lv_digits ) >= 8.
      rv_date = lv_digits(8).
    ENDIF.
  ENDMETHOD.

  METHOD check_failed_logon.
    " B6: SM20 başarısız giriş. Güvenlik denetim günlüğü veritabanında ise (RSAU_BUF_DATA) AU2 olayları sayılır.
    " SLGDATTIM: YYYYMMDDHHMMSS. Tarih farkı tamsayıdır; önce tarihe çevrilir.
    DATA(lv_date) = CONV d( sy-datlo - 30 ).
    DATA(lv_from) = |{ lv_date }000000|.
    TRY.
        DATA(lv_cnt) = count_rows( iv_from  = `RSAU_BUF_DATA`
                                   iv_where = |AREA = 'AU' AND SUBID = '2' AND SLGDATTIM >= { quote( lv_from ) }| ).
        add( iv_status = `PASS` iv_item = `B6` iv_check = `SM20 başarısız giriş (son 30 gün)` iv_detail = |{ lv_cnt } olay| ).
      CATCH cx_sy_dynamic_osql_error INTO DATA(lx_sal).
        add( iv_status = `SKIP` iv_item = `B6` iv_check = `SM20 başarısız giriş (son 30 gün)` iv_detail = lx_sal->get_text( )
             iv_hint   = `Denetim günlüğü veritabanında değil ya da alan adları farklı: RSAU_CONFIG'te DB kaydını açın; açılmazsa ekran "—" gösterir (B6).` ).
    ENDTRY.
    " Yedek kaynak: USR02-LOCNT (kullanıcı başına ardışık başarısız giriş sayacı).
    TRY.
        DATA(lv_users) = count_rows( iv_from = `USR02` iv_where = `LOCNT > 0` ).
        add( iv_status = `PASS` iv_item = `B6` iv_check = `Yedek kaynak USR02-LOCNT` iv_detail = |{ lv_users } kullanıcıda başarısız giriş sayacı > 0| ).
      CATCH cx_sy_dynamic_osql_error INTO DATA(lx_usr).
        add( iv_status = `FAIL` iv_item = `B6` iv_check = `Yedek kaynak USR02-LOCNT` iv_detail = lx_usr->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_cs_reach.
    " B6/kurulum 8: Content Server deposundan var olan bir sürüm okunur (yazma yok). Disk doluluğunun
    " standart okuma arayüzü yok: CSADMIN'den bakılır, ekranda "—" görünür.
    IF p_cs = abap_false.
      add( iv_status = `SKIP` iv_item = `B6` iv_check = `Content Server erişimi` iv_detail = `Seçim ekranında kapalı` ).
      RETURN.
    ENDIF.
    SELECT repo_id FROM zdh_repo WHERE storage_kind <> 'DB' AND active = @abap_true INTO TABLE @DATA(lt_repo).
    IF lt_repo IS INITIAL.
      add( iv_status = `SKIP` iv_item = `B6` iv_check = `Content Server erişimi` iv_detail = `Etkin Content Server deposu yok`
           iv_hint   = `Bilgiler gelince kurulum 8; şimdilik veritabanı deposu kullanılır.` ).
    ENDIF.
    LOOP AT lt_repo INTO DATA(ls_repo).
      DATA(lv_check) = |Content Server erişimi: { ls_repo-repo_id }|.
      DATA lv_storage_id TYPE c LENGTH 40.
      CLEAR lv_storage_id.
      DATA(lv_where) = |REPO_ID = { quote( ls_repo-repo_id ) } AND STORAGE_ID <> ' '|.
      TRY.
          SELECT SINGLE storage_id FROM ('ZDH_DOC_VER') WHERE (lv_where) INTO @lv_storage_id.
        CATCH cx_sy_dynamic_osql_error.
          CLEAR lv_storage_id.
      ENDTRY.
      IF lv_storage_id IS INITIAL.
        add( iv_status = `SKIP` iv_item = `B6` iv_check = lv_check iv_detail = `Bu depoda henüz sürüm yok`
             iv_hint   = `OAC0 > depo > CS Admin ile bağlantıyı test edin; bir dosya yükledikten sonra yeniden çalıştırın.` ).
        CONTINUE.
      ENDIF.
      TRY.
          DATA(lv_len) = xstrlen( zcl_dh_storage_factory=>get( ls_repo-repo_id )->read( condense( CONV string( lv_storage_id ) ) ) ).
          add( iv_status = `PASS` iv_item = `B6` iv_check = lv_check iv_detail = |Örnek sürüm okundu ({ lv_len } bayt)|
               iv_hint   = `Disk doluluğu CSADMIN'den okunur; ekranda "—" görünür (B6 kabul).` ).
        CATCH zcx_dh INTO DATA(lx_cs).
          add( iv_status = `FAIL` iv_item = `B6` iv_check = lv_check iv_detail = lx_cs->get_text( )
               iv_hint   = `OAC0 depo kimliği, SM59/HTTP bağlantısı ve STRUST sertifikasını denetleyin (kurulum 8).` ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_auth_views.
    " B7: M7a yetki görünümleri ($session.system_date, ZI_DH_OrgAll eşitlik birleşimi) etkin ve okunuyor mu.
    DATA(lv_user) = |UNAME = { quote( sy-uname ) }|.
    DATA lt_views TYPE string_table.
    lt_views = VALUE #( ( `ZI_DH_ORGALL` ) ( `ZI_DH_ROLECOVER` ) ( `ZI_DH_USERSCOPE` ) ).
    LOOP AT lt_views INTO DATA(lv_view).
      TRY.
          DATA(lv_cnt) = count_rows( iv_from = lv_view iv_where = COND #( WHEN lv_view <> `ZI_DH_ORGALL` THEN lv_user ) ).
          add( iv_status = `PASS` iv_item = `B7` iv_check = |{ lv_view } okunuyor|
               iv_detail = COND #( WHEN lv_view = `ZI_DH_ORGALL` THEN |{ lv_cnt } satır| ELSE |{ sy-uname } için { lv_cnt } satır| )
               iv_hint   = COND #( WHEN lv_cnt = 0 AND lv_view <> `ZI_DH_ORGALL`
                                   THEN `0 satır: bu kullanıcıya geçerli rol ataması yok; atanmış bir kullanıcıyla yeniden çalıştırın.` ) ).
        CATCH cx_sy_dynamic_osql_error INTO DATA(lx).
          add( iv_status = `FAIL` iv_item = `B7` iv_check = |{ lv_view } okunuyor| iv_detail = lx->get_text( )
               iv_hint   = `Görünüm etkin değil: SE80'de etkinleştirme hatasını not edip bildirin (B7).` ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_session_assoc.
    " B3: CanEdit / CanDecide ($session.user ilişki koşulunda) etkin mi.
    DATA lt_views TYPE string_table.
    lt_views = VALUE #( ( `ZC_DH_QDOC~CANEDIT` ) ( `ZC_DH_QCR~CANDECIDE` ) ).
    LOOP AT lt_views INTO DATA(lv_spec).
      SPLIT lv_spec AT `~` INTO DATA(lv_view) DATA(lv_field).
      TRY.
          DATA(lv_cnt) = count_rows( iv_from = lv_view iv_where = |{ lv_field } = 'X'| ).
          add( iv_status = `PASS` iv_item = `B3` iv_check = |{ lv_view }-{ lv_field } okunuyor|
               iv_detail = |{ sy-uname } için { lv_cnt } satır X| ).
        CATCH cx_sy_dynamic_osql_error INTO DATA(lx).
          add( iv_status = `FAIL` iv_item = `B3` iv_check = |{ lv_view }-{ lv_field } okunuyor| iv_detail = lx->get_text( )
               iv_hint   = `Etkinleştirme reddettiyse docs/yedek/B3-session-user.md (yol süzgeci). Hata etkinleştirmeyle ilgili değilse ADT veri önizlemesiyle bakın.` ).
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_qwho.
    " B4: ZI_DH_QWho (bintohex, UNION) etkin mi ve rol/birim adları çözülüyor mu.
    " Bir rolün ABAP'taki onaltılık yazımı (ZDH_QDIST-WHO biçimi) görünümde birebir bulunmalı.
    SELECT SINGLE role_id FROM zdh_role INTO @DATA(lv_role_id).
    DATA(lv_hex) = CONV string( lv_role_id ).
    TRY.
        DATA(lv_total) = count_rows( iv_from = `ZI_DH_QWHO` ).
        IF lv_role_id IS INITIAL.
          add( iv_status = `SKIP` iv_item = `B4` iv_check = `ZI_DH_QWho (bintohex)`
               iv_detail = |Görünüm etkin, { lv_total } satır; karşılaştıracak rol yok| ).
        ELSEIF count_rows( iv_from = `ZI_DH_QWHO` iv_where = |KIND = 'R' AND WHO = { quote( lv_hex ) }| ) > 0.
          add( iv_status = `PASS` iv_item = `B4` iv_check = `ZI_DH_QWho (bintohex)`
               iv_detail = |{ lv_total } satır; rol kimliği biçimi ZDH_QDIST ile aynı| ).
        ELSE.
          add( iv_status = `FAIL` iv_item = `B4` iv_check = `ZI_DH_QWho (bintohex)`
               iv_detail = |Rol { lv_hex } görünümde bu yazımla yok (büyük harf 32 hane beklenir)|
               iv_hint   = `Adlar boş kalır: docs/yedek/B4-bintohex.md (ABAP tarafında ad çözümü).` ).
        ENDIF.
      CATCH cx_sy_dynamic_osql_error INTO DATA(lx).
        add( iv_status = `FAIL` iv_item = `B4` iv_check = `ZI_DH_QWho (bintohex)` iv_detail = lx->get_text( )
             iv_hint   = `Etkinleştirme reddettiyse docs/yedek/B4-bintohex.md. Yedek uygulandıysa beklenir: adları 15.7 adım 2'de denetleyin.` ).
        RETURN.
    ENDTRY.
    " Dağıtım satırında adı boş kalan rol/birim (kişi satırı kilitli kullanıcıda boş kalabilir).
    TRY.
        DATA(lv_blank) = count_rows( iv_from  = `ZC_DH_QDIST`
                                     iv_where = `( KIND = 'R' OR KIND = 'U' ) AND ( WHOTEXT IS NULL OR WHOTEXT = ' ' )` ).
        IF lv_blank = 0.
          add( iv_status = `PASS` iv_item = `B4` iv_check = `ZC_DH_QDist-WhoText dolu` iv_detail = `Boş ad yok (görünen satırlar)` ).
        ELSE.
          add( iv_status = `FAIL` iv_item = `B4` iv_check = `ZC_DH_QDist-WhoText dolu` iv_detail = |{ lv_blank } satırda ad boş|
               iv_hint   = `docs/yedek/B4-bintohex.md uygulanmalı.` ).
        ENDIF.
      CATCH cx_sy_dynamic_osql_error INTO DATA(lx_dist).
        add( iv_status = `FAIL` iv_item = `B4` iv_check = `ZC_DH_QDist-WhoText dolu` iv_detail = lx_dist->get_text( )
             iv_hint   = `ZC_DH_QDist etkin mi (15.1)?` ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_action_save.
    " B2: yalnız eylem içeren isteklerde save_modified çağrılıyor mu. Eylemler satırı yalnız ek kayıtta
    " yazar; kayıttan ayrı (sonraki) bir istekte yazılmış iz varsa ek kaydetme çalışıyor demektir.
    check_action_pairs( iv_from   = `ZDH_REG_LOG AS L INNER JOIN ZDH_REG AS R ON R~REG_ID = L~REG_ID`
                        iv_fields = `L~TS AS TS, R~CREATED_AT AS CREATED_AT`
                        iv_where  = `L~TS > R~CREATED_AT`
                        iv_check  = `M5 evrak eylemi (havale/kayıt) ek kayıtta yazılıyor`
                        iv_manual = `Elle: kurulum 14.7 madde 1 ve 8 (havaleden sonra numara ve durum).` ).
    check_action_pairs( iv_from   = `ZDH_QREV AS V INNER JOIN ZDH_QDOC AS Q ON Q~QDOC_ID = V~QDOC_ID`
                        iv_fields = `V~REL_AT AS TS, Q~CREATED_AT AS CREATED_AT`
                        iv_where  = `V~REL_AT > Q~CREATED_AT`
                        iv_check  = `M6 yürürlüğe alma ek kayıtta yazılıyor`
                        iv_manual = `Elle: kurulum 15.7 madde 2, 3, 6 (durum değişiyor mu).` ).
  ENDMETHOD.

  METHOD check_action_pairs.
    DATA lt_pair TYPE tt_pair.
    TRY.
        SELECT (iv_fields) FROM (iv_from) WHERE (iv_where)
          INTO CORRESPONDING FIELDS OF TABLE @lt_pair UP TO 500 ROWS.
      CATCH cx_sy_dynamic_osql_error INTO DATA(lx).
        add( iv_status = `SKIP` iv_item = `B2` iv_check = iv_check iv_detail = lx->get_text( ) iv_hint = iv_manual ).
        RETURN.
    ENDTRY.
    LOOP AT lt_pair INTO DATA(ls_pair).
      " Oluşturmadan en az 5 sn sonra yazılmış iz → ayrı, yalnız eylem içeren istek.
      IF cl_abap_tstmp=>subtract( tstmp1 = ls_pair-ts tstmp2 = ls_pair-created_at ) > 5.
        add( iv_status = `PASS` iv_item = `B2` iv_check = iv_check iv_detail = `Ayrı istekte yazılmış eylem izi bulundu` ).
        RETURN.
      ENDIF.
    ENDLOOP.
    add( iv_status = `SKIP` iv_item = `B2` iv_check = iv_check iv_detail = `Henüz kanıt yok (eylem yapılmamış)`
         iv_hint   = |{ iv_manual } Olumsuzsa her eyleme ChangedAt güncellemesi eklenir (kararlar M5).| ).
  ENDMETHOD.

ENDCLASS.


START-OF-SELECTION.
  AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'.
  IF sy-subrc <> 0.
    MESSAGE e040(zdh).
  ENDIF.

  DATA(gt_result) = NEW lcl_verify( )->run( ).
  DATA(gv_fail) = 0.
  WRITE / |DocHub sistem doğrulama — { sy-sysid }/{ sy-mandt } — { sy-uname } — { sy-datlo DATE = ISO }|.
  ULINE.
  LOOP AT gt_result INTO DATA(gs_result).
    CASE gs_result-status.
      WHEN 'PASS'.
        FORMAT COLOR COL_POSITIVE.
      WHEN 'FAIL'.
        FORMAT COLOR COL_NEGATIVE.
        gv_fail = gv_fail + 1.
      WHEN OTHERS.
        FORMAT COLOR COL_TOTAL.
    ENDCASE.
    WRITE / gs_result-status.
    FORMAT COLOR OFF.
    WRITE: gs_result-item, gs_result-check, '|', gs_result-detail.
    IF gs_result-hint IS NOT INITIAL.
      WRITE / |      İpucu: { gs_result-hint }|.
    ENDIF.
  ENDLOOP.
  ULINE.
  WRITE / |{ lines( gt_result ) } denetim, { gv_fail } FAIL. Yedekler: docs/yedek/, kurulum "Sistem doğrulama paketi".|.
