"! <p class="shorttext synchronized">DocHub settings access</p>
"! Ortam bilgileri koda yazılmaz: ZDH_CONFIG (anahtar-değer) ve ZDH_REPO'dan okunur.
CLASS zcl_dh_config DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF gc_key,
        max_file_mb        TYPE zdh_config-conf_key VALUE 'MAX_FILE_MB',
        allowed_extensions TYPE zdh_config-conf_key VALUE 'ALLOWED_EXTENSIONS',
        trash_days         TYPE zdh_config-conf_key VALUE 'TRASH_DAYS',
        share_default_days TYPE zdh_config-conf_key VALUE 'SHARE_DEFAULT_DAYS',
        default_lang       TYPE zdh_config-conf_key VALUE 'DEFAULT_LANG',
      END OF gc_key.
    CONSTANTS gc_default_max_file_mb TYPE i VALUE 100.
    CONSTANTS gc_default_trash_days TYPE i VALUE 30.
    CONSTANTS gc_default_share_days TYPE i VALUE 7.
    CONSTANTS gc_max_share_days TYPE i VALUE 365.
    CONSTANTS gc_default_extensions TYPE string VALUE `pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg`.

    CLASS-METHODS get_instance RETURNING VALUE(ro) TYPE REF TO zcl_dh_config.
    METHODS get_max_file_mb RETURNING VALUE(rv) TYPE i.
    METHODS get_allowed_extensions RETURNING VALUE(rt) TYPE string_table.
    METHODS get_trash_days RETURNING VALUE(rv) TYPE i.
    "! Paylaşım penceresinin varsayılan süresi (gün, 1–365; dışındaysa 7)
    METHODS get_share_days RETURNING VALUE(rv) TYPE i.
    "! Tercihi olmayan kişinin DocHub dili (tr, en, ru, uz); tanımsız ya da geçersizse boş
    METHODS get_default_lang RETURNING VALUE(rv) TYPE zdh_lang.
    "! iv_inactive_ok: etkin olmayan depo da döner (var olan içeriği okumak ve silmek için);
    "! yeni belge için depo seçilirken verilmez.
    METHODS get_repo
      IMPORTING iv_repo_id     TYPE zdh_repo_id
                iv_inactive_ok TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)      TYPE zdh_repo
      RAISING   zcx_dh.
    "! Üretim istemcisi mi (T000-CCCATEGORY = 'P')
    METHODS is_production RETURNING VALUE(rv) TYPE abap_bool.
    METHODS get_value
      IMPORTING iv_key       TYPE zdh_config-conf_key
      RETURNING VALUE(rv)    TYPE string.

  PRIVATE SECTION.
    METHODS get_int
      IMPORTING iv_key       TYPE zdh_config-conf_key
                iv_default   TYPE i
      RETURNING VALUE(rv)    TYPE i.
ENDCLASS.


CLASS zcl_dh_config IMPLEMENTATION.

  METHOD get_instance.
    ro = NEW #( ).
  ENDMETHOD.

  METHOD get_value.
    SELECT SINGLE conf_value FROM zdh_config WHERE conf_key = @iv_key INTO @DATA(lv_value).
    IF sy-subrc = 0.
      rv = condense( lv_value ).
    ENDIF.
  ENDMETHOD.

  METHOD get_int.
    DATA(lv_value) = get_value( iv_key ).
    " 9 haneden uzun sayı i türüne sığmaz (taşma dökümü yerine varsayılan).
    IF lv_value IS INITIAL OR lv_value CN '0123456789' OR strlen( lv_value ) > 9.
      rv = iv_default.
    ELSE.
      rv = lv_value.
    ENDIF.
  ENDMETHOD.

  METHOD get_share_days.
    rv = get_int( iv_key = gc_key-share_default_days iv_default = gc_default_share_days ).
    IF rv < 1 OR rv > gc_max_share_days.
      rv = gc_default_share_days.
    ENDIF.
  ENDMETHOD.

  METHOD get_default_lang.
    DATA(lv_lang) = to_lower( get_value( gc_key-default_lang ) ).
    IF lv_lang = `tr` OR lv_lang = `en` OR lv_lang = `ru` OR lv_lang = `uz`.
      rv = lv_lang.
    ENDIF.
  ENDMETHOD.

  METHOD get_max_file_mb.
    rv = get_int( iv_key = gc_key-max_file_mb iv_default = gc_default_max_file_mb ).
  ENDMETHOD.

  METHOD get_trash_days.
    rv = get_int( iv_key = gc_key-trash_days iv_default = gc_default_trash_days ).
  ENDMETHOD.

  METHOD get_allowed_extensions.
    DATA(lv_list) = get_value( gc_key-allowed_extensions ).
    IF lv_list IS INITIAL.
      lv_list = gc_default_extensions.
    ENDIF.
    SPLIT lv_list AT ',' INTO TABLE DATA(lt_parts).
    LOOP AT lt_parts INTO DATA(lv_part).
      DATA(lv_ext) = to_lower( condense( lv_part ) ).
      IF lv_ext IS NOT INITIAL.
        APPEND lv_ext TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_repo.
    SELECT SINGLE * FROM zdh_repo WHERE repo_id = @iv_repo_id INTO @rs.
    IF sy-subrc <> 0 OR ( rs-active = abap_false AND iv_inactive_ok = abap_false ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '020' iv_v1 = iv_repo_id ).
    ENDIF.
  ENDMETHOD.

  METHOD is_production.
    SELECT SINGLE cccategory FROM t000 WHERE mandt = @sy-mandt INTO @DATA(lv_category).
    rv = xsdbool( lv_category = 'P' ).
  ENDMETHOD.

ENDCLASS.
