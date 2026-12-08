"! <p class="shorttext synchronized">DocHub initial setup</p>
"! İlk kurulum değerleri. Yalnız eksik olanı yazar, var olan değere dokunmaz; iki kez çalıştırmak
"! aynı sonucu verir. Veritabanı saklama deposu (ZD) yalnız üretim dışı istemcide açılır.
"! COMMIT çağıranındır (rapor ZDH_SETUP).
CLASS zcl_dh_setup DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_dev_repo TYPE zdh_repo_id VALUE 'ZD'.

    "! @parameter rt_log | Yazılan her kayıt için bir satır; hiçbir şey yazılmadıysa boş
    CLASS-METHODS seed RETURNING VALUE(rt_log) TYPE string_table.

  PRIVATE SECTION.
    CLASS-METHODS seed_config
      IMPORTING iv_key   TYPE zdh_config-conf_key
                iv_value TYPE string
                iv_ts    TYPE timestampl
      CHANGING  ct_log   TYPE string_table.
    CLASS-METHODS seed_dev_repo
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
