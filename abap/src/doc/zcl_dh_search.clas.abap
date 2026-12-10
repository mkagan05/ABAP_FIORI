"! <p class="shorttext synchronized">DocHub search condition builder</p>
"! Belge araması ve faset sayıları için ortak koşul. Görünürlük her zaman
"! ZI_DH_DocVisible ile (uname = kullanıcı). Kullanıcı girdisi SQL metnine hiç
"! eklenmez: dinamik WHERE yalnız sabit parçalardan oluşur, değerler bu sınıfın
"! özniteliklerinde host değişkeni (@...) olarak durur.
CLASS zcl_dh_search DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_index_filter,
             field TYPE zdh_techname,
             op    TYPE string,
             low   TYPE string,
             high  TYPE string,
           END OF ty_index_filter,
           tt_index_filters TYPE STANDARD TABLE OF ty_index_filter WITH EMPTY KEY,
           BEGIN OF ty_request,
             doctype       TYPE zdh_doctype,
             folder_id     TYPE zdh_uuid,
             status        TYPE zdh_doc_status,   " boşsa A (etkin)
             search        TYPE string,
             index_filters TYPE tt_index_filters,
           END OF ty_request,
           BEGIN OF ty_result,
             doc_id       TYPE zdh_uuid,
             doctype      TYPE zdh_doctype,
             doctype_text TYPE zdh_text,
             title        TYPE zdh_doc-title,
             org_id       TYPE zdh_uuid,
             org_text     TYPE zdh_text,
             cur_ver      TYPE i,
             changed_at   TYPE timestampl,
             status       TYPE zdh_doc_status,
           END OF ty_result,
           tt_results TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY,
           BEGIN OF ty_facet,
             field      TYPE zdh_techname,
             value      TYPE string,
             value_text TYPE string,
             cnt        TYPE i,
           END OF ty_facet,
           tt_facets TYPE STANDARD TABLE OF ty_facet WITH EMPTY KEY.

    CONSTANTS c_facet_top TYPE i VALUE 20.

    METHODS constructor
      IMPORTING is_request TYPE ty_request
                iv_uname   TYPE syuname DEFAULT sy-uname.
    "! Dinamik WHERE (takma adlar: d = ZDH_DOC, v = ZI_DH_DocVisible).
    METHODS build RETURNING VALUE(rv_where) TYPE string.
    METHODS find
      IMPORTING iv_top    TYPE i DEFAULT 100
                iv_skip   TYPE i DEFAULT 0 ##NEEDED
      RETURNING VALUE(rt) TYPE tt_results.
    METHODS count RETURNING VALUE(rv) TYPE i.
    "! DOCTYPE, ORG ve facet = X indeks alanları; her alan için en çok 20 değer, sayıya göre azalan.
    METHODS facets RETURNING VALUE(rt) TYPE tt_facets.
    "! [{"field":"X","op":"EQ|CP|BT|GE|LE","low":"..","high":".."}]; geçersiz JSON → boş.
    CLASS-METHODS parse_index_filter
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE tt_index_filters.
    "! OData sorgu isteğinden: DocType, FolderId, Status, IndexFilter (JSON) filtreleri ve $search.
    CLASS-METHODS from_query
      IMPORTING io_request TYPE REF TO if_rap_query_request
      RETURNING VALUE(rs)  TYPE ty_request
      RAISING   cx_rap_query_provider.
  PRIVATE SECTION.
    TYPES tt_ids TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA ms_request TYPE ty_request.
    DATA mv_uname TYPE syuname.
    DATA mv_status TYPE zdh_doc_status.
    DATA mt_doctype_range TYPE RANGE OF zdh_doctype.
    DATA mt_folder_range TYPE RANGE OF zdh_uuid.
    DATA mt_doc_range TYPE RANGE OF zdh_uuid.
    DATA mv_pattern_norm TYPE string.
    "! İndeks filtreleri hiçbir belgeyle eşleşmedi: sorgu yapılmadan boş sonuç.
    DATA mv_empty TYPE abap_bool.
    METHODS collect_subfolders.
    METHODS resolve_index_filters.
    METHODS find_by_filter
      IMPORTING is_filter TYPE ty_index_filter
      RETURNING VALUE(rt) TYPE tt_ids.
    CLASS-METHODS like_pattern
      IMPORTING iv_text   TYPE string
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.


CLASS zcl_dh_search IMPLEMENTATION.

  METHOD constructor.
    ms_request = is_request.
    mv_uname = iv_uname.
    mv_status = COND #( WHEN is_request-status IS INITIAL THEN 'A' ELSE is_request-status ).
    IF is_request-doctype IS NOT INITIAL.
      mt_doctype_range = VALUE #( ( sign = 'I' option = 'EQ' low = is_request-doctype ) ).
    ENDIF.
    IF is_request-folder_id IS NOT INITIAL.
      collect_subfolders( ).
    ENDIF.
    DATA(lv_search) = condense( is_request-search ).
    IF lv_search IS NOT INITIAL.
      mv_pattern_norm  = like_pattern( zcl_dh_index_validator=>normalize_for_search( lv_search ) ).
    ENDIF.
    IF is_request-index_filters IS NOT INITIAL.
      resolve_index_filters( ).
    ENDIF.
  ENDMETHOD.

  METHOD build.
    rv_where = `v~uname = @mv_uname AND d~status = @mv_status`.
    IF mt_doctype_range IS NOT INITIAL.
      rv_where = rv_where && ` AND d~doctype IN @mt_doctype_range`.
    ENDIF.
    IF mt_folder_range IS NOT INITIAL.
      rv_where = rv_where && ` AND d~doc_id IN ( SELECT doc_id FROM zdh_folder_doc WHERE folder_id IN @mt_folder_range )`.
    ENDIF.
    IF mv_pattern_norm IS NOT INITIAL.
      rv_where = rv_where
        && ` AND ( d~title_s LIKE @mv_pattern_norm ESCAPE '#'`
        && ` OR d~doc_id IN ( SELECT si~doc_id FROM zdh_index AS si`
        && ` INNER JOIN zdh_doc AS sd ON sd~doc_id = si~doc_id`
        && ` INNER JOIN zdh_dtfld AS sf ON sf~doctype = sd~doctype AND sf~fieldname = si~fieldname`
        && ` WHERE sf~searchable = 'X' AND si~value_s LIKE @mv_pattern_norm ESCAPE '#'`
        && ` AND NOT EXISTS ( SELECT fieldname FROM zi_dh_usermaskedfield AS sm`
        && ` WHERE sm~uname = @mv_uname AND sm~doctype = sd~doctype AND sm~fieldname = si~fieldname ) ) )`.
    ENDIF.
    IF ms_request-index_filters IS NOT INITIAL.
      rv_where = rv_where && ` AND d~doc_id IN @mt_doc_range`.
    ENDIF.
  ENDMETHOD.

  METHOD find.
    IF mv_empty = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_where) = build( ).
    DATA(lv_top) = COND i( WHEN iv_top > 0 THEN iv_top ELSE 0 ).
    SELECT d~doc_id, d~doctype, t~text AS doctype_text, d~title, d~org_id, o~text AS org_text,
           d~cur_ver, d~changed_at, d~status
      FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      LEFT OUTER JOIN zi_dh_doctypetext AS t ON t~doctype = d~doctype
      LEFT OUTER JOIN zi_dh_orgtext AS o ON o~orgid = d~org_id
      WHERE (lv_where)
      ORDER BY d~changed_at DESCENDING, d~doc_id
      INTO CORRESPONDING FIELDS OF TABLE @rt
      UP TO @lv_top ROWS OFFSET @iv_skip.
  ENDMETHOD.

  METHOD count.
    IF mv_empty = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_where) = build( ).
    SELECT COUNT(*) FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      WHERE (lv_where)
      INTO @rv.
  ENDMETHOD.

  METHOD facets.
    IF mv_empty = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_where) = build( ).

    SELECT d~doctype AS value, MAX( t~text ) AS value_text, COUNT(*) AS cnt
      FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      LEFT OUTER JOIN zi_dh_doctypetext AS t ON t~doctype = d~doctype
      WHERE (lv_where)
      GROUP BY d~doctype
      ORDER BY cnt DESCENDING
      INTO TABLE @DATA(lt_types)
      UP TO @c_facet_top ROWS.
    LOOP AT lt_types INTO DATA(ls_type).
      APPEND VALUE #( field = 'DOCTYPE' value = ls_type-value value_text = ls_type-value_text
                      cnt = ls_type-cnt ) TO rt.
    ENDLOOP.

    SELECT d~org_id AS value, MAX( o~text ) AS value_text, COUNT(*) AS cnt
      FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      LEFT OUTER JOIN zi_dh_orgtext AS o ON o~orgid = d~org_id
      WHERE (lv_where)
      GROUP BY d~org_id
      ORDER BY cnt DESCENDING
      INTO TABLE @DATA(lt_orgs)
      UP TO @c_facet_top ROWS.
    LOOP AT lt_orgs INTO DATA(ls_org) WHERE value IS NOT INITIAL.
      APPEND VALUE #( field = 'ORG' value = ls_org-value value_text = ls_org-value_text
                      cnt = ls_org-cnt ) TO rt.
    ENDLOOP.

    " Maskeli ya da gizli alanın değerleri facet'te gösterilmez.
    DATA(lv_where_index) = `f~facet = 'X' AND ` && lv_where
      && ` AND NOT EXISTS ( SELECT fieldname FROM zi_dh_usermaskedfield AS m`
      && ` WHERE m~uname = @mv_uname AND m~doctype = d~doctype AND m~fieldname = i~fieldname )`.
    SELECT i~fieldname, i~value_s, COUNT( DISTINCT i~doc_id ) AS cnt
      FROM zdh_index AS i
      INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      INNER JOIN zdh_dtfld AS f ON f~doctype = d~doctype AND f~fieldname = i~fieldname
      WHERE (lv_where_index)
      GROUP BY i~fieldname, i~value_s
      ORDER BY i~fieldname, cnt DESCENDING
      INTO TABLE @DATA(lt_values).
    DATA lv_in_field TYPE i.
    LOOP AT lt_values INTO DATA(ls_value) WHERE value_s IS NOT INITIAL.
      AT NEW fieldname.
        lv_in_field = 0.
      ENDAT.
      lv_in_field = lv_in_field + 1.
      IF lv_in_field <= c_facet_top.
        APPEND VALUE #( field = ls_value-fieldname value = ls_value-value_s value_text = ls_value-value_s
                        cnt = ls_value-cnt ) TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD collect_subfolders.
    DATA lt_seen TYPE tt_ids.
    DATA lt_level TYPE RANGE OF zdh_uuid.

    lt_level = VALUE #( ( sign = 'I' option = 'EQ' low = ms_request-folder_id ) ).
    WHILE lt_level IS NOT INITIAL.
      LOOP AT lt_level INTO DATA(ls_level).
        INSERT ls_level-low INTO TABLE lt_seen.
        IF sy-subrc = 0.
          APPEND ls_level TO mt_folder_range.
        ENDIF.
      ENDLOOP.
      SELECT folder_id FROM zdh_folder WHERE parent_id IN @lt_level INTO TABLE @DATA(lt_children).
      CLEAR lt_level.
      LOOP AT lt_children INTO DATA(lv_child).
        " Döngüye karşı: görülen klasör tekrar gezilmez.
        IF NOT line_exists( lt_seen[ table_line = lv_child ] ).
          APPEND VALUE #( sign = 'I' option = 'EQ' low = lv_child ) TO lt_level.
        ENDIF.
      ENDLOOP.
    ENDWHILE.
  ENDMETHOD.

  METHOD resolve_index_filters.
    DATA lt_ids TYPE tt_ids.
    DATA lv_first TYPE abap_bool VALUE abap_true.

    LOOP AT ms_request-index_filters INTO DATA(ls_filter).
      DATA(lt_found) = find_by_filter( ls_filter ).
      " Kişi için maskeli ya da gizli alanla süzme yapılamaz (değeri sorgulanamasın).
      IF lt_found IS NOT INITIAL.
        SELECT d~doc_id FROM zdh_doc AS d
          INNER JOIN zi_dh_usermaskedfield AS m ON m~doctype = d~doctype
          FOR ALL ENTRIES IN @lt_found
          WHERE d~doc_id = @lt_found-table_line
            AND m~uname = @mv_uname AND m~fieldname = @ls_filter-field
          INTO TABLE @DATA(lt_masked).
        LOOP AT lt_masked INTO DATA(ls_masked).
          DELETE lt_found WHERE table_line = ls_masked-doc_id.
        ENDLOOP.
      ENDIF.
      IF lv_first = abap_true.
        lt_ids = lt_found.
        lv_first = abap_false.
      ELSE.
        LOOP AT lt_ids INTO DATA(lv_id).
          IF NOT line_exists( lt_found[ table_line = lv_id ] ).
            DELETE lt_ids.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF lt_ids IS INITIAL.
        mv_empty = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
    mt_doc_range = VALUE #( FOR lv_doc IN lt_ids ( sign = 'I' option = 'EQ' low = lv_doc ) ).
  ENDMETHOD.

  METHOD find_by_filter.
    DATA lr_text TYPE RANGE OF zdh_index-value_s.
    DATA lr_num TYPE RANGE OF zdh_index-value_n.
    DATA lr_date TYPE RANGE OF zdh_index-value_d.
    DATA lv_low_n TYPE zdh_index-value_n.
    DATA lv_high_n TYPE zdh_index-value_n.

    DATA(lv_op) = to_upper( condense( is_filter-op ) ).
    IF lv_op <> `EQ` AND lv_op <> `CP` AND lv_op <> `BT` AND lv_op <> `GE` AND lv_op <> `LE`.
      RETURN.     " bilinmeyen işleç: eşleşme yok
    ENDIF.

    SELECT SINGLE ftype FROM zdh_dtfld
      WHERE fieldname = @is_filter-field AND doctype IN @mt_doctype_range
      INTO @DATA(lv_ftype).

    DATA(lv_low) = condense( is_filter-low ).
    DATA(lv_high) = condense( is_filter-high ).

    IF lv_ftype = 'N' AND lv_op <> `CP`.
      FIND REGEX '^-?[0-9]+([.,][0-9]+)?$' IN lv_low.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      REPLACE ALL OCCURRENCES OF `,` IN lv_low WITH `.`.
      lv_low_n = lv_low.
      IF lv_op = `BT`.
        FIND REGEX '^-?[0-9]+([.,][0-9]+)?$' IN lv_high.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        REPLACE ALL OCCURRENCES OF `,` IN lv_high WITH `.`.
        lv_high_n = lv_high.
      ENDIF.
      lr_num = VALUE #( ( sign = 'I' option = lv_op low = lv_low_n high = lv_high_n ) ).
      SELECT DISTINCT doc_id FROM zdh_index
        WHERE fieldname = @is_filter-field AND value_n IN @lr_num
        INTO TABLE @rt.
    ELSEIF lv_ftype = 'D' AND lv_op <> `CP`.
      FIND REGEX '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' IN lv_low.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      DATA(lv_low_d) = CONV d( lv_low(4) && lv_low+5(2) && lv_low+8(2) ).
      DATA(lv_high_d) = VALUE d( ).
      IF lv_op = `BT`.
        FIND REGEX '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' IN lv_high.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
        lv_high_d = lv_high(4) && lv_high+5(2) && lv_high+8(2).
      ENDIF.
      lr_date = VALUE #( ( sign = 'I' option = lv_op low = lv_low_d high = lv_high_d ) ).
      SELECT DISTINCT doc_id FROM zdh_index
        WHERE fieldname = @is_filter-field AND value_d IN @lr_date
        INTO TABLE @rt.
    ELSE.
      lr_text = VALUE #( ( sign   = 'I'
                           option = lv_op
                           low    = zcl_dh_index_validator=>normalize_for_search( lv_low )
                           high   = zcl_dh_index_validator=>normalize_for_search( lv_high ) ) ).
      SELECT DISTINCT doc_id FROM zdh_index
        WHERE fieldname = @is_filter-field AND value_s IN @lr_text
        INTO TABLE @rt.
    ENDIF.
  ENDMETHOD.

  METHOD like_pattern.
    " Kullanıcının yazdığı % _ # karakterleri joker değil, veri olarak aranır.
    rv = iv_text.
    REPLACE ALL OCCURRENCES OF `#` IN rv WITH `##`.
    REPLACE ALL OCCURRENCES OF `%` IN rv WITH `#%`.
    REPLACE ALL OCCURRENCES OF `_` IN rv WITH `#_`.
    rv = `%` && rv && `%`.
  ENDMETHOD.

  METHOD parse_index_filter.
    IF iv_json IS INITIAL OR iv_json(1) <> `[`.
      RETURN.
    ENDIF.
    TRY.
        /ui2/cl_json=>deserialize( EXPORTING json = iv_json
                                   CHANGING  data = rt ).
      CATCH cx_root.
        CLEAR rt.
    ENDTRY.
  ENDMETHOD.

  METHOD from_query.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    LOOP AT lt_ranges INTO DATA(ls_pair) WHERE range IS NOT INITIAL.
      DATA(lv_low) = ls_pair-range[ 1 ]-low.
      CASE ls_pair-name.
        WHEN 'DOCTYPE'.
          rs-doctype = lv_low.
        WHEN 'FOLDERID'.
          rs-folder_id = lv_low.
        WHEN 'STATUS'.
          rs-status = lv_low.
        WHEN 'INDEXFILTER'.
          rs-index_filters = parse_index_filter( CONV #( lv_low ) ).
      ENDCASE.
    ENDLOOP.

    rs-search = io_request->get_search_expression( ).
    REPLACE ALL OCCURRENCES OF `"` IN rs-search WITH ``.

  ENDMETHOD.

ENDCLASS.
