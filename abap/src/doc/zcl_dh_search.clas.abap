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
             status        TYPE zdh_doc_status,   " boşsa A ve D (etkin ve taslak)
             search        TYPE string,
             repo_id       TYPE zdh_repo_id,
             sector_id     TYPE zdh_uuid,
             "! Görüntü durumu (M7d Ruling 2): D taslak, F akışta, J reddedildi, A arşivlendi, S imzalı (eşleşmez).
             disp_status   TYPE c LENGTH 1,
             index_filters TYPE tt_index_filters,
             "! Sıralama: C oluşturma tarihi; boşsa son değişiklik. Yön: sort_asc ise eskiden yeniye, değilse yeniden eskiye.
             sort_by       TYPE c LENGTH 1,
             sort_asc      TYPE abap_bool,
             "! Çok değerli / hariç tutan süzgeçler (liste raporu); doluysa doctype ve status yerine geçer.
             doctypes      TYPE RANGE OF zdh_doctype,
             statuses      TYPE RANGE OF zdh_doc_status,
             "! Süzgeç aralığa çevrilemedi: tüm belgeler yerine boş sonuç.
             no_match      TYPE abap_bool,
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
             created_at   TYPE timestampl,
             repo_id      TYPE zdh_repo_id,
             sap_obj      TYPE zdh_doc_obj-bo_type,
             obj_key      TYPE zdh_doc_obj-bo_key,
             sector_id    TYPE zdh_uuid,
             org_path     TYPE string,
             file_format  TYPE string,
             file_size    TYPE int8,
             disp_status  TYPE c LENGTH 1,
             "! S: SAP nesnesine bağlı, H: yalnız DocHub.
             source       TYPE c LENGTH 1,
             folder_text  TYPE zdh_text,
             "! Hukuki kilit (M8).
             hold         TYPE abap_bool,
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
    "! [{"field":"X","op":"EQ|NE|GT|LT|GE|LE|CP|BT","low":"..","high":".."}]; geçersiz JSON → boş.
    "! Sayı noktalı ondalık, tarih YYYYMMDD (ya da YYYY-AA-GG).
    CLASS-METHODS parse_index_filter
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE tt_index_filters.
    "! OData sorgu isteğinden: DocType, FolderId, Status, RepoId, SectorId, DispStatus, IndexFilter (JSON) ve $search.
    CLASS-METHODS from_query
      IMPORTING io_request TYPE REF TO if_rap_query_request
      RETURNING VALUE(rs)  TYPE ty_request
      RAISING   cx_rap_query_provider.
  PRIVATE SECTION.
    TYPES tt_ids TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA ms_request TYPE ty_request.
    DATA mv_uname TYPE syuname.
    DATA mt_status_range TYPE RANGE OF zdh_doc_status.
    "! Otomatik bağlantıyla (SAP_MATCH, M7d Ruling 10) klasör süzgecine giren belgeler ve klasörleri.
    DATA mt_link_range TYPE RANGE OF zdh_uuid.
    DATA mt_link_folder TYPE HASHED TABLE OF zdh_folder_doc WITH UNIQUE KEY doc_id.
    DATA mt_doctype_range TYPE RANGE OF zdh_doctype.
    DATA mt_folder_range TYPE RANGE OF zdh_uuid.
    DATA mt_doc_range TYPE RANGE OF zdh_uuid.
    DATA mv_pattern_norm TYPE string.
    "! İndeks filtreleri hiçbir belgeyle eşleşmedi: sorgu yapılmadan boş sonuç.
    DATA mv_empty TYPE abap_bool.
    METHODS collect_subfolders.
    METHODS collect_auto_links.
    "! Sayfadaki satırlara sürüm, SAP nesnesi, sektör, görüntü durumu ve klasör adı.
    METHODS enrich CHANGING ct TYPE tt_results.
    CLASS-METHODS disp_where
      IMPORTING iv_disp   TYPE c
      RETURNING VALUE(rv) TYPE string.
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
    IF is_request-statuses IS NOT INITIAL.
      mt_status_range = is_request-statuses.
      IF NOT line_exists( mt_status_range[ sign = 'I' ] ).
        " Yalnız hariç tutma ("ne"): varsayılan küme (etkin ve taslak) içinden çıkarılır, çöp kutusu açılmaz.
        mt_status_range = VALUE #( BASE mt_status_range sign = 'I' option = 'EQ' ( low = 'A' ) ( low = 'D' ) ).
      ENDIF.
    ELSEIF is_request-status IS INITIAL.
      mt_status_range = VALUE #( sign = 'I' option = 'EQ' ( low = 'A' ) ( low = 'D' ) ).
    ELSE.
      mt_status_range = VALUE #( ( sign = 'I' option = 'EQ' low = is_request-status ) ).
    ENDIF.
    IF is_request-disp_status = 'S' OR is_request-no_match = abap_true.
      mv_empty = abap_true.     " e-imza planlı: imzalı belge yok; anlaşılmayan süzgeç: sonuç yok
    ENDIF.
    IF is_request-doctypes IS NOT INITIAL.
      mt_doctype_range = is_request-doctypes.
    ELSEIF is_request-doctype IS NOT INITIAL.
      mt_doctype_range = VALUE #( ( sign = 'I' option = 'EQ' low = is_request-doctype ) ).
    ENDIF.
    IF is_request-folder_id IS NOT INITIAL.
      collect_subfolders( ).
      collect_auto_links( ).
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
    rv_where = `v~uname = @mv_uname AND d~status IN @mt_status_range`.
    IF mt_doctype_range IS NOT INITIAL.
      rv_where = rv_where && ` AND d~doctype IN @mt_doctype_range`.
    ENDIF.
    IF mt_folder_range IS NOT INITIAL AND mt_link_range IS INITIAL.
      rv_where = rv_where && ` AND d~doc_id IN ( SELECT doc_id FROM zdh_folder_doc WHERE folder_id IN @mt_folder_range )`.
    ELSEIF mt_folder_range IS NOT INITIAL.
      rv_where = rv_where && ` AND ( d~doc_id IN ( SELECT doc_id FROM zdh_folder_doc WHERE folder_id IN @mt_folder_range )`
                          && ` OR d~doc_id IN @mt_link_range )`.
    ENDIF.
    IF ms_request-repo_id IS NOT INITIAL.
      rv_where = rv_where && ` AND EXISTS ( SELECT doc_id FROM zdh_doc_ver AS rv WHERE rv~doc_id = d~doc_id`
                          && ` AND rv~ver_no = d~cur_ver AND rv~repo_id = @ms_request-repo_id )`.
    ENDIF.
    IF ms_request-sector_id IS NOT INITIAL.
      rv_where = rv_where && ` AND d~org_id IN ( SELECT org_id FROM zdh_org_flat WHERE ancestor_id = @ms_request-sector_id )`.
    ENDIF.
    IF ms_request-disp_status IS NOT INITIAL.
      rv_where = rv_where && ` AND ` && disp_where( ms_request-disp_status ).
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
    " Sıralama sabit iki sütundan biridir (istekten metin alınmaz); doc_id sayfalamayı kararlı kılar.
    DATA(lv_order) = COND string( WHEN ms_request-sort_by = 'C' THEN `d~created_at` ELSE `d~changed_at` )
                  && COND string( WHEN ms_request-sort_asc = abap_true THEN ` ASCENDING` ELSE ` DESCENDING` )
                  && `, d~doc_id`.
    SELECT d~doc_id, d~doctype, t~text AS doctype_text, d~title, d~org_id, o~text AS org_text,
           d~cur_ver, d~changed_at, d~status, d~created_at, d~hold
      FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      LEFT OUTER JOIN zi_dh_doctypetext AS t ON t~doctype = d~doctype
      LEFT OUTER JOIN zi_dh_orgtext AS o ON o~orgid = d~org_id
      WHERE (lv_where)
      ORDER BY (lv_order)
      INTO CORRESPONDING FIELDS OF TABLE @rt
      UP TO @lv_top ROWS OFFSET @iv_skip.
    enrich( CHANGING ct = rt ).
  ENDMETHOD.

  METHOD disp_where.
    " Görüntü durumu SQL'de: F çalışan örnek; J son (en geç başlayan) örnek reddedildi; A ikisi de değil.
    DATA(lv_running) = `EXISTS ( SELECT inst_id FROM zdh_wf_inst AS wr WHERE wr~doc_id = d~doc_id AND wr~status = 'R' )`.
    DATA(lv_rejected) = `EXISTS ( SELECT inst_id FROM zdh_wf_inst AS wj WHERE wj~doc_id = d~doc_id AND wj~status = 'J'`
                    && ` AND NOT EXISTS ( SELECT inst_id FROM zdh_wf_inst AS wl WHERE wl~doc_id = wj~doc_id`
                    && ` AND wl~started_at > wj~started_at ) )`.
    CASE iv_disp.
      WHEN 'D'.
        rv = `d~status = 'D'`.
      WHEN 'F'.
        rv = `d~status = 'A' AND ` && lv_running.
      WHEN 'J'.
        rv = `d~status = 'A' AND NOT ` && lv_running && ` AND ` && lv_rejected.
      WHEN 'A'.
        rv = `d~status = 'A' AND NOT ` && lv_running && ` AND NOT ` && lv_rejected.
      WHEN OTHERS.
        rv = `d~status = '#'`.    " bilinmeyen değer: eşleşme yok
    ENDCASE.
  ENDMETHOD.

  METHOD enrich.
    DATA lt_sector_ids TYPE RANGE OF zdh_uuid.
    IF ct IS INITIAL.
      RETURN.
    ENDIF.
    SELECT doc_id, ver_no, repo_id, file_name, file_size FROM zdh_doc_ver
      FOR ALL ENTRIES IN @ct WHERE doc_id = @ct-doc_id AND ver_no = @ct-cur_ver
      INTO TABLE @DATA(lt_ver).
    SELECT doc_id, bo_type, bo_key FROM zdh_doc_obj
      FOR ALL ENTRIES IN @ct WHERE doc_id = @ct-doc_id
      INTO TABLE @DATA(lt_obj).
    SORT lt_obj BY doc_id bo_type bo_key.
    SELECT doc_id, status, started_at FROM zdh_wf_inst
      FOR ALL ENTRIES IN @ct WHERE doc_id = @ct-doc_id
      INTO TABLE @DATA(lt_inst).
    SORT lt_inst BY doc_id started_at DESCENDING.
    SELECT f~org_id, f~ancestor_id FROM zdh_org_flat AS f
      INNER JOIN zdh_org AS o ON o~org_id = f~ancestor_id
      FOR ALL ENTRIES IN @ct
      WHERE f~org_id = @ct-org_id AND o~kind = 'S'
      INTO TABLE @DATA(lt_sector).
    LOOP AT lt_sector INTO DATA(ls_sec).
      APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_sec-ancestor_id ) TO lt_sector_ids.
    ENDLOOP.
    IF lt_sector_ids IS NOT INITIAL.
      SORT lt_sector_ids BY low.
      DELETE ADJACENT DUPLICATES FROM lt_sector_ids COMPARING low.
      SELECT orgid, text FROM zi_dh_orgtext WHERE orgid IN @lt_sector_ids INTO TABLE @DATA(lt_sector_text).
    ENDIF.
    IF mt_folder_range IS NOT INITIAL.
      SELECT fd~doc_id, fd~folder_id FROM zdh_folder_doc AS fd
        FOR ALL ENTRIES IN @ct
        WHERE fd~doc_id = @ct-doc_id AND fd~folder_id IN @mt_folder_range
        INTO TABLE @DATA(lt_in_folder).
      SORT lt_in_folder BY doc_id folder_id.
    ENDIF.

    LOOP AT ct ASSIGNING FIELD-SYMBOL(<ls_row>).
      READ TABLE lt_ver INTO DATA(ls_ver) WITH KEY doc_id = <ls_row>-doc_id.
      IF sy-subrc = 0.
        <ls_row>-repo_id = ls_ver-repo_id.
        <ls_row>-file_size = ls_ver-file_size.
        DATA(lv_file) = condense( CONV string( ls_ver-file_name ) ).
        FIND REGEX `\.([^.]+)$` IN lv_file SUBMATCHES DATA(lv_ext).
        IF sy-subrc = 0.
          <ls_row>-file_format = to_upper( lv_ext ).
        ENDIF.
      ENDIF.
      READ TABLE lt_obj INTO DATA(ls_obj) WITH KEY doc_id = <ls_row>-doc_id BINARY SEARCH.
      IF sy-subrc = 0.
        <ls_row>-sap_obj = ls_obj-bo_type.
        <ls_row>-obj_key = ls_obj-bo_key.
        <ls_row>-source = 'S'.
      ELSE.
        <ls_row>-source = 'H'.
      ENDIF.
      READ TABLE lt_sector INTO ls_sec WITH KEY org_id = <ls_row>-org_id.
      IF sy-subrc = 0.
        <ls_row>-sector_id = ls_sec-ancestor_id.
        DATA(lv_sector_text) = VALUE #( lt_sector_text[ orgid = ls_sec-ancestor_id ]-text OPTIONAL ).
        <ls_row>-org_path = COND #( WHEN ls_sec-ancestor_id = <ls_row>-org_id OR lv_sector_text IS INITIAL
                                    THEN <ls_row>-org_text
                                    ELSE |{ lv_sector_text } / { <ls_row>-org_text }| ).
      ELSE.
        <ls_row>-org_path = <ls_row>-org_text.
      ENDIF.
      " Görüntü durumu: taslak > akışta > son örnek reddedildi > belgenin durumu.
      <ls_row>-disp_status = <ls_row>-status.
      IF <ls_row>-status = 'A'.
        IF line_exists( lt_inst[ doc_id = <ls_row>-doc_id status = 'R' ] ).
          <ls_row>-disp_status = 'F'.
        ELSE.
          READ TABLE lt_inst INTO DATA(ls_last) WITH KEY doc_id = <ls_row>-doc_id BINARY SEARCH.
          IF sy-subrc = 0 AND ls_last-status = 'J'.
            <ls_row>-disp_status = 'J'.
          ENDIF.
        ENDIF.
      ENDIF.
      IF mt_folder_range IS NOT INITIAL.
        READ TABLE lt_in_folder INTO DATA(ls_in) WITH KEY doc_id = <ls_row>-doc_id BINARY SEARCH.
        DATA(lv_folder) = COND zdh_uuid( WHEN sy-subrc = 0 THEN ls_in-folder_id
                                         ELSE VALUE #( mt_link_folder[ doc_id = <ls_row>-doc_id ]-folder_id OPTIONAL ) ).
        IF lv_folder IS NOT INITIAL.
          SELECT SINGLE Text FROM zi_dh_foldertext WHERE FolderId = @lv_folder INTO @<ls_row>-folder_text.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD collect_auto_links.
    " SAP_MATCH düzeyindeki klasör: düzey üst verisinin ilk alanı, adı (herhangi bir dilde metni ya da
    " teknik adı) eşleşen indeks alanında aynı değeri taşıyan belgeler (M7d Ruling 10).
    DATA lt_fields TYPE RANGE OF zdh_techname.
    IF mt_folder_range IS INITIAL.
      RETURN.
    ENDIF.
    SELECT f~folder_id, f~meta, l~meta AS lvl_meta FROM zdh_folder AS f
      INNER JOIN zdh_cab_lvl AS l ON l~tpl_id = f~tpl_id AND l~seq = f~lvl_seq
      WHERE f~folder_id IN @mt_folder_range AND l~sap_match = @abap_true
      INTO TABLE @DATA(lt_match).
    LOOP AT lt_match INTO DATA(ls_match).
      SPLIT ls_match-lvl_meta AT `;` INTO DATA(lv_first) DATA(lv_rest) ##NEEDED.
      lv_first = condense( lv_first ).
      DATA(lv_value) = condense( zcl_dh_cab_open=>meta_value( iv_meta = ls_match-meta iv_name = lv_first ) ).
      IF lv_first IS INITIAL OR lv_value IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_text) = CONV zdh_text( lv_first ).
      DATA(lv_tech) = CONV zdh_techname( to_upper( lv_first ) ).
      SELECT DISTINCT fieldname FROM zdh_dtfldt WHERE text = @lv_text INTO TABLE @DATA(lt_by_text).
      SELECT DISTINCT fieldname FROM zdh_dtfld WHERE fieldname = @lv_tech INTO TABLE @DATA(lt_by_name).
      lt_fields = VALUE #( FOR f1 IN lt_by_text ( sign = 'I' option = 'EQ' low = f1-fieldname ) ).
      lt_fields = VALUE #( BASE lt_fields FOR f2 IN lt_by_name ( sign = 'I' option = 'EQ' low = f2-fieldname ) ).
      IF lt_fields IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_norm) = CONV zdh_index-value_s( zcl_dh_index_validator=>normalize_for_search( lv_value ) ).
      SELECT DISTINCT doc_id FROM zdh_index
        WHERE fieldname IN @lt_fields AND value_s = @lv_norm
        INTO TABLE @DATA(lt_docs).
      LOOP AT lt_docs INTO DATA(ls_doc).
        INSERT VALUE #( doc_id = ls_doc-doc_id folder_id = ls_match-folder_id ) INTO TABLE mt_link_folder.
        IF sy-subrc = 0.
          APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_doc-doc_id ) TO mt_link_range.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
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

    " Kabinet görünürlüğü (V, engelli klasör): görünmeyen klasörle arama boş döner, alt ağaçta yalnız
    " görünen klasörler gezilir; klasör adı (FolderText) da yalnız bunlardan gelir (M7d son inceleme).
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( mv_uname ).
    IF NOT line_exists( lt_vis[ folder_id = ms_request-folder_id ] ).
      mv_empty = abap_true.
      RETURN.
    ENDIF.

    " Alt ağaç bellekte gezilir (görünür klasörler üstleriyle birlikte elde): düzey başına IN listeli okuma
    " çok alt klasörlü kabinette ifade sınırını aşardı.
    DATA lt_by_parent TYPE SORTED TABLE OF zcl_dh_cab_auth=>ty_visible WITH NON-UNIQUE KEY parent_id folder_id.
    DATA lt_todo TYPE STANDARD TABLE OF zdh_uuid WITH EMPTY KEY.
    DATA lt_next TYPE STANDARD TABLE OF zdh_uuid WITH EMPTY KEY.
    lt_by_parent = lt_vis.
    lt_todo = VALUE #( ( ms_request-folder_id ) ).
    WHILE lt_todo IS NOT INITIAL.
      CLEAR lt_next.
      LOOP AT lt_todo INTO DATA(lv_folder).
        " Döngüye karşı: görülen klasör tekrar gezilmez.
        INSERT lv_folder INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        APPEND VALUE #( sign = 'I' option = 'EQ' low = lv_folder ) TO mt_folder_range.
        LOOP AT lt_by_parent INTO DATA(ls_child) WHERE parent_id = lv_folder.
          APPEND ls_child-folder_id TO lt_next.
        ENDLOOP.
      ENDLOOP.
      lt_todo = lt_next.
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
    " Aralığa yalnız kişinin görebildiği belgeler girer: süzgeç tüm belgelerle eşleşse de IN listesi
    " kişinin görünür belge sayısını aşmaz (çok geniş liste ifade sınırına takılır).
    SELECT docid FROM zi_dh_docvisible
      FOR ALL ENTRIES IN @lt_ids
      WHERE docid = @lt_ids-table_line AND uname = @mv_uname
      INTO TABLE @DATA(lt_visible).
    IF lt_visible IS INITIAL.
      mv_empty = abap_true.
      RETURN.
    ENDIF.
    mt_doc_range = VALUE #( FOR ls_visible IN lt_visible ( sign = 'I' option = 'EQ' low = ls_visible-docid ) ).
  ENDMETHOD.

  METHOD find_by_filter.
    DATA lr_text TYPE RANGE OF zdh_index-value_s.
    DATA lr_num TYPE RANGE OF zdh_index-value_n.
    DATA lr_date TYPE RANGE OF zdh_index-value_d.
    DATA lv_low_n TYPE zdh_index-value_n.
    DATA lv_high_n TYPE zdh_index-value_n.

    DATA(lv_op) = to_upper( condense( is_filter-op ) ).
    IF NOT matches( val = lv_op regex = `EQ|NE|GT|LT|GE|LE|CP|BT` ).
      RETURN.     " bilinmeyen işleç: eşleşme yok
    ENDIF.

    SELECT SINGLE ftype FROM zdh_dtfld
      WHERE fieldname = @is_filter-field AND doctype IN @mt_doctype_range
      INTO @DATA(lv_ftype).

    DATA(lv_low) = condense( is_filter-low ).
    DATA(lv_high) = condense( is_filter-high ).

    IF lv_ftype = 'N' AND lv_op <> `CP`.
      FIND REGEX '^-?[0-9]{1,21}([.,][0-9]{1,10})?$' IN lv_low.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      REPLACE ALL OCCURRENCES OF `,` IN lv_low WITH `.`.
      lv_low_n = lv_low.
      IF lv_op = `BT`.
        FIND REGEX '^-?[0-9]{1,21}([.,][0-9]{1,10})?$' IN lv_high.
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
      " YYYYMMDD ya da YYYY-AA-GG.
      REPLACE ALL OCCURRENCES OF `-` IN lv_low WITH ``.
      REPLACE ALL OCCURRENCES OF `-` IN lv_high WITH ``.
      IF NOT matches( val = lv_low regex = `[0-9]{8}` ).
        RETURN.
      ENDIF.
      DATA(lv_low_d) = CONV d( lv_low ).
      DATA(lv_high_d) = VALUE d( ).
      IF lv_op = `BT`.
        IF NOT matches( val = lv_high regex = `[0-9]{8}` ).
          RETURN.
        ENDIF.
        lv_high_d = lv_high.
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
        " Aralığa çevrilemeyen süzgeç yok sayılırsa liste tüm belgeleri gösterir; boş sonuç döner.
        CLEAR lt_ranges.
        rs-no_match = abap_true.
    ENDTRY.
    LOOP AT lt_ranges INTO DATA(ls_pair) WHERE range IS NOT INITIAL.
      DATA(lv_low) = ls_pair-range[ 1 ]-low.
      CASE ls_pair-name.
        WHEN 'DOCTYPE'.
          " Birden çok tür ya da "ne" seçilebilir: bütün satırlar işaret ve seçenekleriyle alınır.
          rs-doctype = lv_low.
          rs-doctypes = VALUE #( FOR ls_dt IN ls_pair-range
                                 ( sign = ls_dt-sign option = ls_dt-option low = ls_dt-low high = ls_dt-high ) ).
        WHEN 'FOLDERID'.
          rs-folder_id = lv_low.
        WHEN 'STATUS'.
          rs-status = lv_low.
          rs-statuses = VALUE #( FOR ls_st IN ls_pair-range
                                 ( sign = ls_st-sign option = ls_st-option low = ls_st-low high = ls_st-high ) ).
        WHEN 'REPOID'.
          rs-repo_id = lv_low.
        WHEN 'SECTORID'.
          rs-sector_id = lv_low.
        WHEN 'DISPSTATUS'.
          rs-disp_status = lv_low.
        WHEN 'INDEXFILTER'.
          rs-index_filters = parse_index_filter( CONV #( lv_low ) ).
      ENDCASE.
    ENDLOOP.

    rs-search = io_request->get_search_expression( ).
    REPLACE ALL OCCURRENCES OF `"` IN rs-search WITH ``.

    " $orderby: yalnız ilk öğe, yalnız CreatedAt ya da ChangedAt; başka sütun varsayılan sırayı bırakır.
    LOOP AT io_request->get_sort_elements( ) INTO DATA(ls_sort).
      IF ls_sort-element_name = 'CREATEDAT' OR ls_sort-element_name = 'CHANGEDAT'.
        rs-sort_by = COND #( WHEN ls_sort-element_name = 'CREATEDAT' THEN 'C' ).
        rs-sort_asc = xsdbool( ls_sort-descending = abap_false ).
      ENDIF.
      EXIT.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
