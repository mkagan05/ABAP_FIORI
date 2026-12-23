"! <p class="shorttext synchronized">DocHub fill index from SAP</p>
"! "SAP'den doldur" (plan M7d Ruling 13): belge türünün SAP_SRC = TABLO-ALAN tanımlı indeks alanlarını, girilen
"! nesne anahtarıyla SAP tablosundan okur. Anahtar boşlukla bölünür ve tablonun anahtar alanlarına (MANDT/CLIENT
"! hariç, DD03L sırasıyla) eşlenir; eksik parça kısmi anahtardır (ilk satır). Okunamayan alan boş kalır. Okuma
"! S_TABU_NAM (03) ile korunur: yetkisi olmayan tablo atlanır. Belge türünün SAP nesnesi bir tabloysa (iv_base),
"! parçalar önce onun anahtar alanlarına, sonra her kaynak tabloya alan adıyla eşlenir: anahtarı farklı tablo
"! (örn. BKPF anahtarıyla LFA1) atlanır, yanlış satır okunmaz.
CLASS zcl_dh_sap_fill DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_value,
             fieldname TYPE zdh_techname,
             value_c   TYPE c LENGTH 255,
           END OF ty_value,
           tt_value TYPE STANDARD TABLE OF ty_value WITH EMPTY KEY.

    "! @parameter iv_table | SAP tablosu
    "! @parameter iv_key | nesne anahtarı (parçalar boşlukla ayrılır)
    "! @parameter iv_base | belge türünün SAP nesnesi (tabloysa ad eşlemesi; boşsa sırayla)
    "! @raising zcx_dh | 011: bilinmeyen tablo, boş anahtar, anahtar alanından çok parça ya da ad eşleşmesi yok
    CLASS-METHODS key_where
      IMPORTING iv_table        TYPE csequence
                iv_key          TYPE csequence
                iv_base         TYPE csequence DEFAULT space
      RETURNING VALUE(rv_where) TYPE string
      RAISING   zcx_dh.

    CLASS-METHODS fill
      IMPORTING iv_doctype TYPE csequence
                iv_key     TYPE csequence
      RETURNING VALUE(rt)  TYPE tt_value.
  PRIVATE SECTION.
    CLASS-METHODS key_fields
      IMPORTING iv_table      TYPE string
      RETURNING VALUE(rt)     TYPE string_table.
    CLASS-METHODS read_value
      IMPORTING iv_table        TYPE string
                iv_field        TYPE string
                iv_where        TYPE string
      RETURNING VALUE(rv_value) TYPE string.
ENDCLASS.

CLASS zcl_dh_sap_fill IMPLEMENTATION.
  METHOD key_where.
    DATA(lv_tab) = to_upper( condense( CONV string( iv_table ) ) ).
    DATA(lt_keys) = key_fields( lv_tab ).
    SPLIT condense( CONV string( iv_key ) ) AT space INTO TABLE DATA(lt_parts).
    DELETE lt_parts WHERE table_line IS INITIAL.
    DATA(lv_base) = to_upper( condense( CONV string( iv_base ) ) ).
    DATA(lt_base) = COND string_table( WHEN lv_base IS NOT INITIAL AND lv_base <> lv_tab THEN key_fields( lv_base ) ).
    IF lt_base IS INITIAL.
      lt_base = lt_keys.
    ENDIF.
    IF lt_keys IS INITIAL OR lt_parts IS INITIAL OR lines( lt_parts ) > lines( lt_base ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '011' iv_v1 = lv_tab iv_v2 = iv_key ).
    ENDIF.
    " Tablonun anahtar alanları sırayla, nesne anahtarında adı ve değeri olduğu sürece.
    LOOP AT lt_keys INTO DATA(lv_field).
      DATA(lv_pos) = line_index( lt_base[ table_line = lv_field ] ).
      IF lv_pos = 0 OR lv_pos > lines( lt_parts ).
        EXIT.
      ENDIF.
      DATA(lv_cond) = |{ lv_field } = { cl_abap_dyn_prg=>quote( lt_parts[ lv_pos ] ) }|.
      rv_where = COND #( WHEN rv_where IS INITIAL THEN lv_cond ELSE |{ rv_where } AND { lv_cond }| ).
    ENDLOOP.
    IF rv_where IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '011' iv_v1 = lv_tab iv_v2 = iv_key ).
    ENDIF.
  ENDMETHOD.

  METHOD key_fields.
    SELECT fieldname, position FROM dd03l
      WHERE tabname = @iv_table AND as4local = 'A' AND keyflag = @abap_true AND fieldname NOT LIKE '.%'
      INTO TABLE @DATA(lt_dd).
    DELETE lt_dd WHERE fieldname = 'MANDT' OR fieldname = 'CLIENT'.
    SORT lt_dd BY position.
    rt = VALUE #( FOR d IN lt_dd ( CONV string( d-fieldname ) ) ).
  ENDMETHOD.

  METHOD fill.
    DATA(lv_type) = to_upper( condense( CONV string( iv_doctype ) ) ).
    SELECT SINGLE sap_obj FROM zdh_dtype WHERE doctype = @lv_type INTO @DATA(lv_obj).
    SELECT fieldname, ftype, sap_src FROM zdh_dtfld
      WHERE doctype = @lv_type AND sap_src <> @space
      INTO TABLE @DATA(lt_fields).
    LOOP AT lt_fields INTO DATA(ls_field).
      SPLIT to_upper( condense( CONV string( ls_field-sap_src ) ) ) AT '-' INTO DATA(lv_tab) DATA(lv_col).
      IF lv_tab IS INITIAL OR lv_col IS INITIAL.
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM dd03l
        WHERE tabname = @lv_tab AND as4local = 'A' AND fieldname = @lv_col
        INTO @DATA(lv_known).
      IF lv_known = abap_false.
        CONTINUE.
      ENDIF.
      CLEAR lv_known.
      DATA(lv_tabname) = CONV tabname( lv_tab ).
      AUTHORITY-CHECK OBJECT 'S_TABU_NAM' ID 'ACTVT' FIELD '03' ID 'TABLE' FIELD lv_tabname.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      TRY.
          DATA(lv_where) = key_where( iv_table = lv_tab iv_key = iv_key iv_base = lv_obj ).
        CATCH zcx_dh.
          CONTINUE.
      ENDTRY.
      DATA(lv_value) = read_value( iv_table = lv_tab iv_field = lv_col iv_where = lv_where ).
      IF lv_value IS INITIAL.
        CONTINUE.
      ENDIF.
      " Tarih alanı sunucu biçiminde (yyyy-MM-dd, ZCL_DH_INDEX_VALIDATOR).
      IF ls_field-ftype = 'D' AND strlen( lv_value ) = 8 AND lv_value CO '0123456789'.
        lv_value = |{ lv_value(4) }-{ lv_value+4(2) }-{ lv_value+6(2) }|.
      ENDIF.
      APPEND VALUE #( fieldname = ls_field-fieldname value_c = lv_value ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD read_value.
    DATA lr_value TYPE REF TO data.
    FIELD-SYMBOLS <lv_value> TYPE any.
    TRY.
        DATA(lv_type) = |{ iv_table }-{ iv_field }|.
        CREATE DATA lr_value TYPE (lv_type).
        ASSIGN lr_value->* TO <lv_value>.
        SELECT SINGLE (iv_field) FROM (iv_table) WHERE (iv_where) INTO @<lv_value>.
        IF sy-subrc = 0.
          rv_value = condense( CONV string( <lv_value> ) ).
        ENDIF.
      CATCH cx_sy_create_data_error cx_sy_dynamic_osql_error cx_sy_conversion_error.
        CLEAR rv_value.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
