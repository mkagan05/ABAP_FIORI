"! <p class="shorttext synchronized">DocHub initial setup</p>
"! İlk kurulum değerleri. Yalnız eksik olanı yazar, var olan değere dokunmaz; iki kez çalıştırmak
"! aynı sonucu verir. Veritabanı saklama deposu (ZD) yalnız üretim dışı istemcide açılır.
"! COMMIT çağıranındır (rapor ZDH_SETUP).
CLASS zcl_dh_setup DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_dev_repo TYPE zdh_repo_id VALUE 'ZD'.

    "! @parameter rt_log | Yazılan her kayıt için bir satır; hiçbir şey yazılmadıysa boş
    CLASS-METHODS seed RETURNING VALUE(rt_log) TYPE string_table.
    "! Evrak (plan M5 Ruling 5, 7): ZEV_IN/ZEV_OUT belge türleri, WF05/WF06 taslak akışları ve
    "! kök klasör “Gelen-giden evrak” (REG_FOLDER). Var olana dokunmaz. Depo: REG_REPO, boşsa ZD.
    CLASS-METHODS seed_registry
      IMPORTING iv_ts  TYPE timestampl
      CHANGING  ct_log TYPE string_table.

  PRIVATE SECTION.
    CLASS-METHODS seed_config
      IMPORTING iv_key   TYPE zdh_config-conf_key
                iv_value TYPE string
                iv_ts    TYPE timestampl
      CHANGING  ct_log   TYPE string_table.
    CLASS-METHODS seed_dev_repo
      IMPORTING iv_ts  TYPE timestampl
      CHANGING  ct_log TYPE string_table.
    "! Plan M7b Ruling 1, 7: dokuz entegrasyon satırı ve Ayarlar ekranının varsayılanları.
    CLASS-METHODS seed_system
      IMPORTING iv_ts  TYPE timestampl
      CHANGING  ct_log TYPE string_table.
    TYPES: BEGIN OF ty_field,
             name     TYPE zdh_dtfld-fieldname,
             ftype    TYPE zdh_dtfld-ftype,
             flen     TYPE i,
             text_tr  TYPE string,
             text_en  TYPE string,
           END OF ty_field,
           tt_field TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY.
    CLASS-METHODS seed_doctype
      IMPORTING iv_type   TYPE zdh_doctype
                iv_repo   TYPE zdh_repo_id
                iv_flow   TYPE zdh_wf_id
                it_texts  TYPE string_table
                it_fields TYPE tt_field
                iv_ts     TYPE timestampl
      CHANGING  ct_log    TYPE string_table.
    CLASS-METHODS seed_flow
      IMPORTING iv_flow    TYPE zdh_wf_id
                iv_doctype TYPE zdh_doctype
                iv_task    TYPE string
                iv_sla     TYPE i
                it_names   TYPE string_table
      CHANGING  ct_log     TYPE string_table.
    CLASS-METHODS seed_reg_folder
      IMPORTING iv_ts  TYPE timestampl
      CHANGING  ct_log TYPE string_table.
ENDCLASS.


CLASS zcl_dh_setup IMPLEMENTATION.

  METHOD seed.
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.
    seed_config( EXPORTING iv_key   = zcl_dh_config=>gc_key-max_file_mb
                           iv_value = |{ zcl_dh_config=>gc_default_max_file_mb }|
                           iv_ts    = lv_ts
                 CHANGING  ct_log   = rt_log ).
    seed_config( EXPORTING iv_key   = zcl_dh_config=>gc_key-allowed_extensions
                           iv_value = zcl_dh_config=>gc_default_extensions
                           iv_ts    = lv_ts
                 CHANGING  ct_log   = rt_log ).
    seed_config( EXPORTING iv_key   = zcl_dh_config=>gc_key-trash_days
                           iv_value = |{ zcl_dh_config=>gc_default_trash_days }|
                           iv_ts    = lv_ts
                 CHANGING  ct_log   = rt_log ).
    seed_dev_repo( EXPORTING iv_ts  = lv_ts
                   CHANGING  ct_log = rt_log ).
    seed_system( EXPORTING iv_ts  = lv_ts
                 CHANGING  ct_log = rt_log ).
    seed_registry( EXPORTING iv_ts  = lv_ts
                   CHANGING  ct_log = rt_log ).
  ENDMETHOD.

  METHOD seed_registry.
    DATA(lv_repo) = CONV zdh_repo_id( zcl_dh_config=>get_instance( )->get_value( 'REG_REPO' ) ).
    IF lv_repo IS INITIAL.
      lv_repo = gc_dev_repo.
    ENDIF.
    " İndeks alanları envanterdeki gibi; zorunluluğu evrak formu taşır (numara dosya yüklenirken henüz yok).
    seed_doctype( EXPORTING iv_type   = 'ZEV_IN'
                            iv_repo   = lv_repo
                            iv_flow   = 'WF05'
                            it_texts  = VALUE #( ( `Gelen evrak` ) ( `Incoming correspondence` )
                                                 ( `Входящая корреспонденция` ) ( `Kiruvchi hujjat` ) )
                            it_fields = VALUE #( ( name = 'REGNO'  ftype = 'C' flen = 20
                                                   text_tr = `Evrak no` text_en = `Registry no.` )
                                                 ( name = 'SENDER' ftype = 'C' flen = 80
                                                   text_tr = `Gönderen` text_en = `Sender` )
                                                 ( name = 'EXTNO'  ftype = 'C' flen = 40
                                                   text_tr = `Gönderen sayısı` text_en = `Sender reference` )
                                                 ( name = 'SUBJ'   ftype = 'C' flen = 120
                                                   text_tr = `Konu` text_en = `Subject` )
                                                 ( name = 'RTYPE'  ftype = 'C' flen = 2
                                                   text_tr = `Evrak türü` text_en = `Letter type` )
                                                 ( name = 'DUE'    ftype = 'D' flen = 8
                                                   text_tr = `Cevap son tarihi` text_en = `Reply due` ) )
                            iv_ts     = iv_ts
                  CHANGING  ct_log    = ct_log ).
    seed_doctype( EXPORTING iv_type   = 'ZEV_OUT'
                            iv_repo   = lv_repo
                            iv_flow   = 'WF06'
                            it_texts  = VALUE #( ( `Giden evrak` ) ( `Outgoing correspondence` )
                                                 ( `Исходящая корреспонденция` ) ( `Chiquvchi hujjat` ) )
                            it_fields = VALUE #( ( name = 'REGNO' ftype = 'C' flen = 20
                                                   text_tr = `Evrak no` text_en = `Registry no.` )
                                                 ( name = 'RCPT'  ftype = 'C' flen = 80
                                                   text_tr = `Alıcı` text_en = `Recipient` )
                                                 ( name = 'SUBJ'  ftype = 'C' flen = 120
                                                   text_tr = `Konu` text_en = `Subject` )
                                                 ( name = 'REFNO' ftype = 'C' flen = 20
                                                   text_tr = `İlgi evrak` text_en = `Reference` ) )
                            iv_ts     = iv_ts
                  CHANGING  ct_log    = ct_log ).
    seed_flow( EXPORTING iv_flow    = 'WF05'
                         iv_doctype = 'ZEV_IN'
                         iv_task    = `Birim yöneticisi havalesi`
                         iv_sla     = 8
                         it_names   = VALUE #( ( `Gelen evrak havale` ) ( `Incoming routing` )
                                               ( `Направление входящих` ) ( `Kiruvchi hujjatni yo'naltirish` ) )
               CHANGING  ct_log     = ct_log ).
    seed_flow( EXPORTING iv_flow    = 'WF06'
                         iv_doctype = 'ZEV_OUT'
                         iv_task    = `Birim yöneticisi onayı`
                         iv_sla     = 24
                         it_names   = VALUE #( ( `Giden evrak onayı` ) ( `Outgoing approval` )
                                               ( `Утверждение исходящих` ) ( `Chiquvchi hujjatni tasdiqlash` ) )
               CHANGING  ct_log     = ct_log ).
    seed_reg_folder( EXPORTING iv_ts  = iv_ts
                     CHANGING  ct_log = ct_log ).
  ENDMETHOD.

  METHOD seed_doctype.
    DATA lt_langs TYPE string_table.
    SELECT SINGLE @abap_true FROM zdh_dtype WHERE doctype = @iv_type INTO @DATA(lv_exists).
    IF lv_exists = abap_true.
      RETURN.
    ENDIF.
    lt_langs = VALUE #( ( `tr` ) ( `en` ) ( `ru` ) ( `uz` ) ).
    INSERT zdh_dtype FROM @( VALUE #( doctype            = iv_type
                                      repo_id            = iv_repo
                                      retention_months   = 120
                                      conf_default       = '1'
                                      version_mode       = 'A'
                                      active             = abap_true
                                      ret_action         = 'K'
                                      wf_id              = iv_flow
                                      wf_start           = 'M'
                                      local_last_changed = iv_ts
                                      last_changed       = iv_ts ) ).
    LOOP AT it_texts INTO DATA(lv_text).
      INSERT zdh_dtypet FROM @( VALUE #( doctype = iv_type lang = lt_langs[ sy-tabix ] text = lv_text ) ).
    ENDLOOP.
    LOOP AT it_fields INTO DATA(ls_field).
      INSERT zdh_dtfld FROM @( VALUE #( doctype    = iv_type
                                        fieldname  = ls_field-name
                                        ftype      = ls_field-ftype
                                        flen       = ls_field-flen
                                        searchable = abap_true
                                        seq        = sy-tabix * 10 ) ).
      INSERT zdh_dtfldt FROM @( VALUE #( doctype = iv_type fieldname = ls_field-name lang = 'tr'
                                         text = ls_field-text_tr ) ).
      INSERT zdh_dtfldt FROM @( VALUE #( doctype = iv_type fieldname = ls_field-name lang = 'en'
                                         text = ls_field-text_en ) ).
    ENDLOOP.
    APPEND |ZDH_DTYPE { iv_type } ({ iv_repo }, { iv_flow })| TO ct_log.
  ENDMETHOD.

  METHOD seed_flow.
    DATA lt_langs TYPE string_table.
    IF zcl_dh_wf_design=>latest( iv_flow ) IS NOT INITIAL.
      RETURN.
    ENDIF.
    TRY.
        " Taslak: yöneticiler gözden geçirip yayınlar (Ruling 7).
        zcl_dh_wf_design=>create( iv_flow = iv_flow iv_name = it_names[ 1 ] iv_doctypes = iv_doctype ).
        zcl_dh_wf_design=>save_graph(
          iv_flow = iv_flow
          iv_json = |\{"steps":[\{"id":"n1","kind":"start","x":80,"y":200\},| &&
                    |\{"id":"n2","kind":"task","name":"{ iv_task }","assign":"unitmgr","sla":{ iv_sla },| &&
                    |"decisions":"A,R,B","x":280,"y":200\},\{"id":"n3","kind":"end","x":480,"y":200\}],| &&
                    |"edges":[\{"src":"n1","tgt":"n2"\},\{"src":"n2","tgt":"n3"\}]\}| ).
      CATCH zcx_dh INTO DATA(lx_error).
        APPEND |ZDH_WF { iv_flow }: { lx_error->get_text( ) }| TO ct_log.
        RETURN.
    ENDTRY.
    lt_langs = VALUE #( ( `tr` ) ( `en` ) ( `ru` ) ( `uz` ) ).
    LOOP AT it_names INTO DATA(lv_name).
      MODIFY zdh_wft FROM @( VALUE #( flow_id = iv_flow lang = lt_langs[ sy-tabix ] name = lv_name ) ).
    ENDLOOP.
    APPEND |ZDH_WF { iv_flow } v1 (D)| TO ct_log.
  ENDMETHOD.

  METHOD seed_reg_folder.
    DATA lt_langs TYPE string_table.
    DATA lt_texts TYPE string_table.
    IF zcl_dh_config=>get_instance( )->get_value( 'REG_FOLDER' ) IS NOT INITIAL.
      RETURN.
    ENDIF.
    TRY.
        DATA(lv_folder) = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    INSERT zdh_folder FROM @( VALUE #( folder_id = lv_folder code = 'REGISTRY' ) ).
    lt_langs = VALUE #( ( `tr` ) ( `en` ) ( `ru` ) ( `uz` ) ).
    lt_texts = VALUE #( ( `Gelen-giden evrak` ) ( `Correspondence` ) ( `Корреспонденция` )
                        ( `Kiruvchi-chiquvchi hujjatlar` ) ).
    LOOP AT lt_texts INTO DATA(lv_text).
      INSERT zdh_foldert FROM @( VALUE #( folder_id = lv_folder lang = lt_langs[ sy-tabix ] text = lv_text ) ).
    ENDLOOP.
    seed_config( EXPORTING iv_key   = 'REG_FOLDER'
                           iv_value = |{ lv_folder }|
                           iv_ts    = iv_ts
                 CHANGING  ct_log   = ct_log ).
    APPEND |ZDH_FOLDER REGISTRY { lv_folder }| TO ct_log.
  ENDMETHOD.

  METHOD seed_config.
    SELECT SINGLE @abap_true FROM zdh_config WHERE conf_key = @iv_key INTO @DATA(lv_exists).
    IF lv_exists = abap_true.
      RETURN.
    ENDIF.
    INSERT zdh_config FROM @( VALUE #( conf_key           = iv_key
                                       conf_value         = iv_value
                                       local_last_changed = iv_ts
                                       last_changed       = iv_ts ) ).
    APPEND |ZDH_CONFIG { iv_key } = { iv_value }| TO ct_log.
  ENDMETHOD.

  METHOD seed_system.
    DATA lt_codes TYPE string_table.
    lt_codes = VALUE #( ( `ALINK` ) ( `CS` ) ( `HR` ) ( `SSO` ) ( `MAIL` ) ( `ESIGN` ) ( `OCR` ) ( `API` ) ( `SCAN` ) ).
    LOOP AT lt_codes INTO DATA(lv_code).
      DATA(lv_sort) = sy-tabix.
      SELECT SINGLE @abap_true FROM zdh_int_cfg WHERE code = @lv_code INTO @DATA(lv_exists).
      IF lv_exists = abap_true.
        CLEAR lv_exists.
        CONTINUE.
      ENDIF.
      DATA(lv_status) = COND char1( WHEN lv_code = `ESIGN` OR lv_code = `OCR` THEN 'P' ELSE 'C' ).
      INSERT zdh_int_cfg FROM @( VALUE #( code = lv_code status = lv_status sort = lv_sort ) ).
      APPEND |ZDH_INT_CFG { lv_code } ({ lv_status })| TO ct_log.
    ENDLOOP.
    " DEFAULT_LANG bilerek yok: tohumlansa tercihi olmayan herkesin dili değişirdi; yönetici Ayarlar'dan seçer.
    DATA(lt_defaults) = VALUE string_table(
      ( `TIMEZONE=Asia/Tashkent` ) ( `DATE_FORMAT=GG.AA.YYYY` ) ( `CURRENCY=UZS` )
      ( `VIRUS_SCAN=X` ) ( `PDFA=` ) ( `SHARE_DEFAULT_DAYS=7` ) ( `SESSION_MIN=30` ) ( `WATERMARK=X` )
      ( `BULK_APPROVAL=X` ) ( `DOC_NO_FORMAT=DOC-{YYYY}-{NNNNNN}` ) ( `RETENTION_YEARS=10` )
      ( `DESTROY_APPROVAL=X` ) ).
    LOOP AT lt_defaults INTO DATA(lv_pair).
      SPLIT lv_pair AT `=` INTO DATA(lv_key) DATA(lv_value).
      seed_config( EXPORTING iv_key   = CONV #( lv_key )
                             iv_value = lv_value
                             iv_ts    = iv_ts
                   CHANGING  ct_log   = ct_log ).
    ENDLOOP.
  ENDMETHOD.

  METHOD seed_dev_repo.
    " Üretim istemcisinde veritabanı saklama açılmaz (depo doğrulaması 022 ile aynı kural).
    IF zcl_dh_config=>get_instance( )->is_production( ) = abap_true.
      RETURN.
    ENDIF.
    SELECT SINGLE @abap_true FROM zdh_repo WHERE repo_id = @gc_dev_repo INTO @DATA(lv_exists).
    IF lv_exists = abap_true.
      RETURN.
    ENDIF.
    INSERT zdh_repo FROM @( VALUE #( repo_id            = gc_dev_repo
                                     descr              = 'Development: database storage'
                                     storage_kind       = 'DB'
                                     active             = abap_true
                                     local_last_changed = iv_ts
                                     last_changed       = iv_ts ) ).
    APPEND |ZDH_REPO { gc_dev_repo } (DB)| TO ct_log.
  ENDMETHOD.

ENDCLASS.
