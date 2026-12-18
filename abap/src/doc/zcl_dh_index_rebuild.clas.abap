"! <p class="shorttext synchronized">DocHub index search value rebuild</p>
"! İndeks arama değerlerini yeniden hesaplar (plan M7c Ruling 5): VALUE_S = normalize_for_search( VALUE_C ).
"! Gece işi ZDH_INDEX_JOB çağırır (SM36 01:00); normalleştirme kuralı değişince eski satırları düzeltir.
CLASS zcl_dh_index_rebuild DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! @parameter iv_doctype | boşsa tüm türler
    "! @parameter iv_package | bir seferde okunan satır sayısı (tablo tek seferde belleğe alınmaz)
    "! @parameter iv_commit | her paketten sonra DB_COMMIT (gece işi; imleç WITH HOLD açık kalır)
    "! @parameter rv_count | değişen satır sayısı
    CLASS-METHODS run
      IMPORTING iv_doctype      TYPE zdh_doctype OPTIONAL
                iv_package      TYPE i DEFAULT 5000
                iv_commit       TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rv_count) TYPE i.
ENDCLASS.

CLASS zcl_dh_index_rebuild IMPLEMENTATION.
  METHOD run.
    TYPES: BEGIN OF ty_row,
             doc_id    TYPE zdh_index-doc_id,
             fieldname TYPE zdh_index-fieldname,
             value_c   TYPE zdh_index-value_c,
             value_s   TYPE zdh_index-value_s,
           END OF ty_row.
    DATA lt_types TYPE RANGE OF zdh_doctype.
    DATA lt_rows TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.
    DATA lv_cursor TYPE cursor.
    IF iv_doctype IS NOT INITIAL.
      lt_types = VALUE #( ( sign = 'I' option = 'EQ' low = iv_doctype ) ).
    ENDIF.
    OPEN CURSOR WITH HOLD @lv_cursor FOR
      SELECT i~doc_id, i~fieldname, i~value_c, i~value_s
        FROM zdh_index AS i INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
        WHERE d~doctype IN @lt_types.
    DO.
      FETCH NEXT CURSOR @lv_cursor INTO TABLE @lt_rows PACKAGE SIZE @iv_package.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
      LOOP AT lt_rows INTO DATA(ls_row).
        DATA(lv_new) = CONV zdh_index-value_s( zcl_dh_index_validator=>normalize_for_search(
                                                   condense( CONV string( ls_row-value_c ) ) ) ).
        IF lv_new = ls_row-value_s.
          CONTINUE.
        ENDIF.
        UPDATE zdh_index SET value_s = @lv_new WHERE doc_id = @ls_row-doc_id AND fieldname = @ls_row-fieldname.
        rv_count = rv_count + 1.
      ENDLOOP.
      IF iv_commit = abap_true.
        CALL FUNCTION 'DB_COMMIT'.
      ENDIF.
    ENDDO.
    CLOSE CURSOR @lv_cursor.
  ENDMETHOD.
ENDCLASS.
