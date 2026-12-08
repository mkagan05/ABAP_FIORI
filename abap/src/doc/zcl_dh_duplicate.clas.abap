"! Mükerrer kontrolü: aynı içerik (SHA-256) ve belge türünün anahtar indeksleri (ZDH_DUPKEY).
"! Tüm belgelerde arar (çöp kutusu dahil). Kullanıcının göremediği isabetlerde
"! belge kimliği ve başlık verilmez (spec §15.4).
CLASS zcl_dh_duplicate DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! @parameter io_visibility | verilmezse tüm isabetler görünmez sayılır
    CLASS-METHODS find
      IMPORTING iv_doctype    TYPE zdh_doctype
                iv_sha256     TYPE zdh_sha256
                it_values     TYPE zif_dh_types=>tt_index_values
                io_visibility TYPE REF TO zif_dh_visibility OPTIONAL
      RETURNING VALUE(rt)     TYPE zif_dh_types=>tt_dup_hits.
  PRIVATE SECTION.
    TYPES tt_ids TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    CLASS-METHODS find_by_key
      IMPORTING iv_doctype TYPE zdh_doctype
                it_values  TYPE zif_dh_types=>tt_index_values
      RETURNING VALUE(rt)  TYPE tt_ids.
    CLASS-METHODS add_hits
      IMPORTING iv_kind       TYPE c
                it_ids        TYPE tt_ids
                io_visibility TYPE REF TO zif_dh_visibility
      CHANGING  ct_hits       TYPE zif_dh_types=>tt_dup_hits.
ENDCLASS.

CLASS zcl_dh_duplicate IMPLEMENTATION.
  METHOD find.
    DATA lt_ids TYPE tt_ids.
    DATA lv_hash TYPE zdh_sha256.

    lv_hash = to_lower( iv_sha256 ).
    IF lv_hash IS NOT INITIAL.
      SELECT DISTINCT doc_id FROM zdh_doc_ver WHERE sha256 = @lv_hash INTO TABLE @lt_ids.
      add_hits( EXPORTING iv_kind = 'H' it_ids = lt_ids io_visibility = io_visibility
                CHANGING  ct_hits = rt ).
    ENDIF.

    lt_ids = find_by_key( iv_doctype = iv_doctype it_values = it_values ).
    add_hits( EXPORTING iv_kind = 'K' it_ids = lt_ids io_visibility = io_visibility
              CHANGING  ct_hits = rt ).
  ENDMETHOD.

  METHOD find_by_key.
    DATA lt_matches TYPE tt_ids.
    DATA lv_value_s TYPE zdh_index-value_s.
    DATA lv_first TYPE abap_bool VALUE abap_true.

    SELECT fieldname FROM zdh_dupkey WHERE doctype = @iv_doctype INTO TABLE @DATA(lt_keys).
    IF lt_keys IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_keys INTO DATA(ls_key).
      READ TABLE it_values INTO DATA(ls_value) WITH KEY field = ls_key-fieldname.
      IF sy-subrc <> 0.
        CLEAR rt.
        RETURN.     " anahtar eksik: indeks anahtarı kontrolü yapılamaz
      ENDIF.
      lv_value_s = zcl_dh_index_validator=>normalize_for_search( ls_value-value ).
      IF lv_value_s IS INITIAL.
        CLEAR rt.
        RETURN.
      ENDIF.

      SELECT DISTINCT i~doc_id FROM zdh_index AS i
        INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
        WHERE i~fieldname = @ls_key-fieldname AND i~value_s = @lv_value_s
          AND d~doctype = @iv_doctype
        INTO TABLE @lt_matches.

      IF lv_first = abap_true.
        rt = lt_matches.
        lv_first = abap_false.
      ELSE.
        " Kesişim: tüm anahtar alanlarında eşleşen belgeler kalır.
        LOOP AT rt INTO DATA(lv_id).
          IF NOT line_exists( lt_matches[ table_line = lv_id ] ).
            DELETE rt.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF rt IS INITIAL.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_hits.
    DATA ls_hit TYPE zif_dh_types=>ty_dup_hit.
    LOOP AT it_ids INTO DATA(lv_id).
      CLEAR ls_hit.
      ls_hit-kind = iv_kind.
      IF io_visibility IS BOUND AND io_visibility->can_read( lv_id ) = abap_true.
        ls_hit-visible = abap_true.
        ls_hit-doc_id = lv_id.
        SELECT SINGLE title FROM zdh_doc WHERE doc_id = @lv_id INTO @DATA(lv_title).
        ls_hit-title = lv_title.
      ENDIF.
      APPEND ls_hit TO ct_hits.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
