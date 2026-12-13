"! <p class="shorttext synchronized">DocHub index search value rebuild</p>
"! İndeks arama değerlerini yeniden hesaplar (plan M7c Ruling 5): VALUE_S = normalize_for_search( VALUE_C ).
"! Gece işi ZDH_INDEX_JOB çağırır (SM36 01:00); normalleştirme kuralı değişince eski satırları düzeltir.
CLASS zcl_dh_index_rebuild DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! @parameter iv_doctype | boşsa tüm türler
    "! @parameter rv_count | değişen satır sayısı
    CLASS-METHODS run
      IMPORTING iv_doctype      TYPE zdh_doctype OPTIONAL
      RETURNING VALUE(rv_count) TYPE i.
ENDCLASS.

CLASS zcl_dh_index_rebuild IMPLEMENTATION.
  METHOD run.
    DATA lt_types TYPE RANGE OF zdh_doctype.
    IF iv_doctype IS NOT INITIAL.
      lt_types = VALUE #( ( sign = 'I' option = 'EQ' low = iv_doctype ) ).
    ENDIF.
    SELECT i~doc_id, i~fieldname, i~value_c, i~value_s
      FROM zdh_index AS i INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
      WHERE d~doctype IN @lt_types
      INTO TABLE @DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_new) = CONV zdh_index-value_s( zcl_dh_index_validator=>normalize_for_search(
                                                 condense( CONV string( ls_row-value_c ) ) ) ).
      IF lv_new = ls_row-value_s.
        CONTINUE.
      ENDIF.
      UPDATE zdh_index SET value_s = @lv_new WHERE doc_id = @ls_row-doc_id AND fieldname = @ls_row-fieldname.
      rv_count = rv_count + 1.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
