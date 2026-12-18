"! Belge türünün indeks alanı tanımlarına (ZDH_DTFLD) göre indeks değerlerini doğrular.
CLASS zcl_dh_index_validator DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Sıra: zorunlu (010), tip (011), uzunluk (012), seçim listesi (013).
    "! Tanımı olmayan alanlar yok sayılır.
    CLASS-METHODS validate
      IMPORTING iv_doctype TYPE zdh_doctype
                it_values  TYPE zif_dh_types=>tt_index_values
      RAISING   zcx_dh.
    "! Türkçe uyumlu büyük harf + boşluk kırpma (arama sütunu için).
    CLASS-METHODS normalize_for_search
      IMPORTING iv_value     TYPE string
      RETURNING VALUE(rv)    TYPE string.
  PRIVATE SECTION.
    CLASS-METHODS is_number IMPORTING iv_value TYPE string RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS is_date IMPORTING iv_value TYPE string RETURNING VALUE(rv_ok) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_index_validator IMPLEMENTATION.
  METHOD validate.
    DATA lv_value TYPE string.

    SELECT fieldname, ftype, flen, required, vlist FROM zdh_dtfld
      WHERE doctype = @iv_doctype
      ORDER BY seq
      INTO TABLE @DATA(lt_fields).

    LOOP AT lt_fields INTO DATA(ls_field).
      CLEAR lv_value.
      READ TABLE it_values INTO DATA(ls_value) WITH KEY field = ls_field-fieldname.
      IF sy-subrc = 0.
        lv_value = condense( ls_value-value ).
      ENDIF.

      IF lv_value IS INITIAL.
        IF ls_field-required = abap_true.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '010' iv_v1 = ls_field-fieldname ).
        ENDIF.
        CONTINUE.
      ENDIF.

      IF ( ls_field-ftype = 'N' AND is_number( lv_value ) = abap_false )
          OR ( ls_field-ftype = 'D' AND is_date( lv_value ) = abap_false ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '011' iv_v1 = ls_field-fieldname iv_v2 = lv_value ).
      ENDIF.

      IF ls_field-flen > 0 AND strlen( lv_value ) > ls_field-flen.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '012' iv_v1 = ls_field-fieldname iv_v2 = ls_field-flen ).
      ENDIF.

      IF ls_field-vlist IS NOT INITIAL.
        SELECT SINGLE @abap_true FROM zdh_vlistv
          WHERE vlist = @ls_field-vlist AND val_code = @lv_value
          INTO @DATA(lv_found).
        IF sy-subrc <> 0 OR lv_found = abap_false.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '013' iv_v1 = lv_value ).
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD normalize_for_search.
    rv = condense( iv_value ).
    " Türkçe: noktalı küçük i → İ, noktasız ı → I; to_upper bunları yanlış eşler.
    REPLACE ALL OCCURRENCES OF `i` IN rv WITH `İ`.
    REPLACE ALL OCCURRENCES OF `ı` IN rv WITH `I`.
    rv = to_upper( rv ).
  ENDMETHOD.

  METHOD is_number.
    FIND REGEX '^-?[0-9]+([.,][0-9]+)?$' IN iv_value.
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD is_date.
    DATA lv_date TYPE d.
    DATA lv_days TYPE i.
    FIND REGEX '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' IN iv_value.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    lv_date = iv_value(4) && iv_value+5(2) && iv_value+8(2).
    " Geçersiz tarih (ör. 31.02) sayıya çevrilince 0 olur.
    lv_days = lv_date.
    rv_ok = xsdbool( lv_days > 0 ).
  ENDMETHOD.
ENDCLASS.
