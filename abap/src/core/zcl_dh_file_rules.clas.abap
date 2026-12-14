"! <p class="shorttext synchronized">DocHub file rules and hashing</p>
CLASS zcl_dh_file_rules DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Boş dosya (001), izinsiz/eksik uzantı (002) ve boyut sınırı (003) kontrolü.
    "! Belge türü verilirse türün biçim listesi (FORMATS) ve en büyük boyutu (MAX_MB) doluysa genel ayarın yerine geçer.
    CLASS-METHODS check
      IMPORTING iv_file_name TYPE string
                iv_size      TYPE int8
                iv_doctype   TYPE zdh_doctype OPTIONAL
      RAISING   zcx_dh.
    "! İçeriğin SHA-256 özeti, küçük harf onaltılık.
    CLASS-METHODS sha256
      IMPORTING iv_content TYPE xstring
      RETURNING VALUE(rv)  TYPE zdh_sha256.
    "! Son noktadan sonraki kısım, küçük harf; nokta yoksa boş.
    CLASS-METHODS extension
      IMPORTING iv_file_name TYPE string
      RETURNING VALUE(rv)    TYPE string.
    "! İçeriğin sunulacağı MIME türü, yalnız uzantıdan (istemcinin bildirdiği tür kullanılmaz: XSS).
    "! Bilinmeyen uzantı application/octet-stream olur; tarayıcı onu çalıştırmaz, indirir.
    CLASS-METHODS mime_for
      IMPORTING iv_file_name TYPE string
      RETURNING VALUE(rv)    TYPE string.
ENDCLASS.


CLASS zcl_dh_file_rules IMPLEMENTATION.

  METHOD check.
    IF iv_size <= 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '001' ).
    ENDIF.

    DATA lt_type_ext TYPE string_table.
    DATA(lo_config) = zcl_dh_config=>get_instance( ).
    IF iv_doctype IS NOT INITIAL.
      SELECT SINGLE formats, max_mb FROM zdh_dtype WHERE doctype = @iv_doctype INTO @DATA(ls_type).
    ENDIF.

    DATA(lv_ext) = extension( iv_file_name ).
    DATA(lt_allowed) = lo_config->get_allowed_extensions( ).
    IF ls_type-formats IS NOT INITIAL.
      SPLIT to_lower( condense( val = CONV string( ls_type-formats ) from = ` ` to = `` ) ) AT `,` INTO TABLE lt_type_ext.
      DELETE lt_type_ext WHERE table_line IS INITIAL.
      lt_allowed = lt_type_ext.
    ENDIF.
    IF lv_ext IS INITIAL OR NOT line_exists( lt_allowed[ table_line = lv_ext ] ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '002' iv_v1 = iv_file_name ).
    ENDIF.

    DATA(lv_max_mb) = COND i( WHEN ls_type-max_mb > 0 THEN ls_type-max_mb ELSE lo_config->get_max_file_mb( ) ).
    DATA(lv_limit) = CONV int8( lv_max_mb ) * 1024 * 1024.
    IF iv_size > lv_limit.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '003' iv_v1 = lv_max_mb ).
    ENDIF.
  ENDMETHOD.

  METHOD sha256.
    DATA lv_hash TYPE string.
    TRY.
        cl_abap_message_digest=>calculate_hash_for_raw(
          EXPORTING if_algorithm  = 'SHA256'
                    if_data       = iv_content
          IMPORTING ef_hashstring = lv_hash ).
      CATCH cx_abap_message_digest.
        CLEAR lv_hash.
    ENDTRY.
    rv = to_lower( lv_hash ).
  ENDMETHOD.

  METHOD extension.
    DATA(lv_pos) = find( val = iv_file_name sub = `.` occ = -1 ).
    IF lv_pos < 0 OR lv_pos = strlen( iv_file_name ) - 1.
      RETURN.
    ENDIF.
    rv = to_lower( substring( val = iv_file_name off = lv_pos + 1 ) ).
  ENDMETHOD.


  METHOD mime_for.
    rv = SWITCH #( extension( iv_file_name )
                   WHEN `pdf`  THEN `application/pdf`
                   WHEN `tif` OR `tiff` THEN `image/tiff`
                   WHEN `jpg` OR `jpeg` THEN `image/jpeg`
                   WHEN `png`  THEN `image/png`
                   WHEN `docx` THEN `application/vnd.openxmlformats-officedocument.wordprocessingml.document`
                   WHEN `xlsx` THEN `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`
                   WHEN `dwg`  THEN `image/vnd.dwg`
                   ELSE `application/octet-stream` ).
  ENDMETHOD.

ENDCLASS.
