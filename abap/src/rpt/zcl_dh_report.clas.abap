"! <p class="shorttext synchronized">DocHub report calculations</p>
"! Gösterge paneli ve Raporlar ekranının verisi. Belge raporları yalnız kullanıcının görebildiği
"! (ZI_DH_DocVisible) etkin belgelerden; erişim etkinliği ve güvenlik raporları yalnız yöneticiye.
"! Aylar kullanıcının saat dilimine göre (iv_tzone) hesaplanır.
CLASS zcl_dh_report DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES ty_month TYPE c LENGTH 6.
    TYPES ty_year TYPE n LENGTH 4.
    TYPES: BEGIN OF ty_filter,
             from_month TYPE ty_month,
             to_month   TYPE ty_month,
             sector_id  TYPE zdh_uuid,
             repo_id    TYPE zdh_repo_id,
             doctype    TYPE zdh_doctype,
           END OF ty_filter.
    TYPES: BEGIN OF ty_volume,
             month     TYPE ty_month,
             repo_id   TYPE zdh_repo_id,
             doctype   TYPE zdh_doctype,
             doc_count TYPE i,
           END OF ty_volume,
           tt_volume TYPE STANDARD TABLE OF ty_volume WITH NON-UNIQUE KEY month repo_id doctype.
    TYPES: BEGIN OF ty_repo,
             repo_id    TYPE zdh_repo_id,
             doc_count  TYPE i,
             bytes      TYPE int8,
             growth_pct TYPE p LENGTH 5 DECIMALS 1,
           END OF ty_repo,
           tt_repo TYPE STANDARD TABLE OF ty_repo WITH NON-UNIQUE KEY repo_id.
    TYPES: BEGIN OF ty_sector,
             sector_id TYPE zdh_uuid,
             doctype   TYPE zdh_doctype,
             doc_count TYPE i,
           END OF ty_sector,
           tt_sector TYPE STANDARD TABLE OF ty_sector WITH NON-UNIQUE KEY sector_id doctype.
    TYPES: BEGIN OF ty_unit,
             sector_id   TYPE zdh_uuid,
             org_id      TYPE zdh_uuid,
             doc_count   TYPE i,
             month_count TYPE i,
           END OF ty_unit,
           tt_unit TYPE STANDARD TABLE OF ty_unit WITH NON-UNIQUE KEY sector_id org_id.
    TYPES: BEGIN OF ty_activity,
             weekday   TYPE i,
             hour      TYPE i,
             views     TYPE i,
             downloads TYPE i,
           END OF ty_activity,
           tt_activity TYPE STANDARD TABLE OF ty_activity WITH NON-UNIQUE KEY weekday hour.
    TYPES: BEGIN OF ty_activity_user,
             uname     TYPE syuname,
             views     TYPE i,
             downloads TYPE i,
             uploads   TYPE i,
           END OF ty_activity_user,
           tt_activity_user TYPE STANDARD TABLE OF ty_activity_user WITH NON-UNIQUE KEY uname.
    TYPES: BEGIN OF ty_quality,
             doctype   TYPE zdh_doctype,
             doc_count TYPE i,
             missing   TYPE i,
             ratio     TYPE p LENGTH 7 DECIMALS 2,
           END OF ty_quality,
           tt_quality TYPE STANDARD TABLE OF ty_quality WITH NON-UNIQUE KEY doctype.
    TYPES: BEGIN OF ty_retention,
             year    TYPE n LENGTH 4,
             doctype TYPE zdh_doctype,
             destroy TYPE i,
             review  TYPE i,
           END OF ty_retention,
           tt_retention TYPE STANDARD TABLE OF ty_retention WITH NON-UNIQUE KEY year doctype.
    TYPES: BEGIN OF ty_security,
             month  TYPE ty_month,
             denied TYPE i,
           END OF ty_security,
           tt_security TYPE STANDARD TABLE OF ty_security WITH NON-UNIQUE KEY month.
    TYPES: BEGIN OF ty_sla,
             step_name TYPE zdh_text,
             avg_hours TYPE p LENGTH 6 DECIMALS 1,
             sla_hours TYPE i,
             late_pct  TYPE p LENGTH 4 DECIMALS 1,
             done      TYPE i,
           END OF ty_sla,
           tt_sla TYPE STANDARD TABLE OF ty_sla WITH NON-UNIQUE KEY step_name.

    "! @parameter iv_admin | abap_undefined: ZCL_DH_AUTH ile belirlenir (test için doğrudan verilebilir)
    METHODS constructor
      IMPORTING iv_uname TYPE syuname DEFAULT sy-uname
                iv_tzone TYPE tznzone DEFAULT sy-zonlo
                iv_admin TYPE abap_bool DEFAULT abap_undefined.
    "! Ay × depo × tür belge girişi (dönem içi).
    METHODS volume IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_volume.
    "! Depo başına belge, bayt (tüm zamanlar) ve son ayın büyümesi (%).
    METHODS repo_usage IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_repo.
    "! Dönem büyümesi %; önceki boyut 0 ise boş; alan sınırında (99.999.999,9) kesilir.
    CLASS-METHODS growth
      IMPORTING iv_added      TYPE decfloat34
                iv_before     TYPE decfloat34
      RETURNING VALUE(rv_pct) TYPE ty_repo-growth_pct.
    "! Sektör × tür (dönem içi).
    METHODS sector IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_sector.
    "! Sektör > birim: dönem içi ve son ay.
    METHODS unit IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_unit.
    "! Haftanın günü (1 = Pazartesi) × saat erişim yoğunluğu. Yalnız yönetici.
    METHODS activity IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_activity.
    "! Kişi başına görüntüleme, indirme, yükleme. Yalnız yönetici.
    METHODS activity_users IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_activity_user.
    "! Tür başına zorunlu indeksi eksik etkin belge (bugünkü durum).
    METHODS quality IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_quality.
    "! Saklama süresi dolacak belgeler: iv_year_from'dan beş yıl, imha (R) / gözden geçirme (K, M).
    METHODS retention
      IMPORTING is_filter    TYPE ty_filter
                iv_year_from TYPE ty_year OPTIONAL
      RETURNING VALUE(rt)    TYPE tt_retention.
    "! Ay başına erişim reddi (ZDH_AUDIT DENY). Yalnız yönetici.
    METHODS security IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_security.
    "! Akış performansı: dönemde biten görevler (devredilen sayılmaz) adım adına göre; görünür belgelerden.
    "! Ortalama açılıştan karara saat, adımın SLA'sı (en büyüğü), son tarihten sonra karar verilenlerin oranı.
    METHODS sla IMPORTING is_filter TYPE ty_filter RETURNING VALUE(rt) TYPE tt_sla.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_daily,
             day       TYPE d,
             repo_id   TYPE zdh_repo_id,
             doctype   TYPE zdh_doctype,
             org_id    TYPE zdh_uuid,
             doc_count TYPE i,
           END OF ty_daily,
           tt_daily TYPE STANDARD TABLE OF ty_daily WITH EMPTY KEY.
    TYPES tt_org_range TYPE RANGE OF zdh_uuid.
    TYPES tt_type_range TYPE RANGE OF zdh_doctype.
    TYPES tt_repo_range TYPE RANGE OF zdh_repo_id.
    TYPES: BEGIN OF ty_sector_map,
             org_id    TYPE zdh_uuid,
             sector_id TYPE zdh_uuid,
           END OF ty_sector_map,
           tt_sector_map TYPE HASHED TABLE OF ty_sector_map WITH UNIQUE KEY org_id.

    DATA mv_uname TYPE syuname.
    DATA mv_tzone TYPE tznzone.
    DATA mv_admin TYPE abap_bool.
    " daily( ) CTE süzgeçleri (abaplint CTE içindeki yerel değişkenleri görmüyor).
    DATA mt_org TYPE tt_org_range.
    DATA mt_type TYPE tt_type_range.
    DATA mt_repo TYPE tt_repo_range.
    "! Saklama raporunda hukuki kilitli belgeler sayılmaz (imha işi de atlar); diğer raporlarda boş.
    DATA mt_hold TYPE RANGE OF abap_bool.

    METHODS period
      IMPORTING is_filter TYPE ty_filter
      EXPORTING ev_from   TYPE timestampl
                ev_to     TYPE timestampl
                ev_last   TYPE ty_month.
    METHODS month_start
      IMPORTING iv_month  TYPE ty_month
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS next_month
      IMPORTING iv_month  TYPE ty_month
      RETURNING VALUE(rv) TYPE ty_month.
    "! Görünür etkin belgeler, gün × depo × tür × birim; iv_all_time = abap_true ise dönem süzgeci yok.
    "! rv_empty: sektör süzgeci hiçbir birime denk gelmiyor.
    METHODS daily
      IMPORTING is_filter   TYPE ty_filter
                iv_all_time TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rt)   TYPE tt_daily.
    METHODS ranges
      IMPORTING is_filter TYPE ty_filter
      EXPORTING et_org    TYPE tt_org_range
                et_type   TYPE tt_type_range
                et_repo   TYPE tt_repo_range
                ev_none   TYPE abap_bool.
    METHODS sector_map RETURNING VALUE(rt) TYPE tt_sector_map.
    CLASS-METHODS weekday
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rv) TYPE i.
ENDCLASS.

CLASS zcl_dh_report IMPLEMENTATION.
  METHOD constructor.
    mv_uname = iv_uname.
    mv_tzone = iv_tzone.
    IF iv_admin = abap_undefined.
      mv_admin = zcl_dh_auth=>get( )->is_admin( ).
    ELSE.
      mv_admin = iv_admin.
    ENDIF.
  ENDMETHOD.

  METHOD month_start.
    DATA lv_date TYPE d.
    DATA lv_ts TYPE timestamp.
    lv_date = iv_month && '01'.
    CONVERT DATE lv_date TIME '000000' INTO TIME STAMP lv_ts TIME ZONE mv_tzone.
    rv = lv_ts.
  ENDMETHOD.

  METHOD next_month.
    DATA lv_date TYPE d.
    lv_date = iv_month && '01'.
    lv_date = lv_date + 31.
    rv = lv_date(6).
  ENDMETHOD.

  METHOD period.
    " Varsayılan: kullanıcının bugününe göre son 12 ay (bu ay dahil).
    DATA lv_today TYPE d.
    DATA lv_dummy TYPE t.
    DATA lv_now TYPE timestamp.
    DATA lv_from TYPE ty_month.
    DATA lv_first TYPE d.
    ev_last = is_filter-to_month.
    IF ev_last IS INITIAL.
      GET TIME STAMP FIELD lv_now.
      CONVERT TIME STAMP lv_now TIME ZONE mv_tzone INTO DATE lv_today TIME lv_dummy.
      ev_last = lv_today(6).
    ENDIF.
    lv_from = is_filter-from_month.
    IF lv_from IS INITIAL.
      lv_first = ev_last && '01'.
      lv_first(4) = lv_first(4) - 1.
      lv_from = lv_first(6).
      lv_from = next_month( lv_from ).
    ENDIF.
    ev_from = month_start( lv_from ).
    ev_to = month_start( next_month( ev_last ) ).
  ENDMETHOD.

  METHOD ranges.
    CLEAR: et_org, et_type, et_repo, ev_none.
    IF is_filter-doctype IS NOT INITIAL.
      et_type = VALUE #( ( sign = 'I' option = 'EQ' low = is_filter-doctype ) ).
    ENDIF.
    IF is_filter-repo_id IS NOT INITIAL.
      et_repo = VALUE #( ( sign = 'I' option = 'EQ' low = is_filter-repo_id ) ).
    ENDIF.
    IF is_filter-sector_id IS NOT INITIAL.
      SELECT 'I' AS sign, 'EQ' AS option, org_id AS low FROM zdh_org_flat
        WHERE ancestor_id = @is_filter-sector_id
        INTO CORRESPONDING FIELDS OF TABLE @et_org.
      ev_none = xsdbool( et_org IS INITIAL ).
    ENDIF.
  ENDMETHOD.

  METHOD daily.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.
    DATA lv_last TYPE ty_month.
    DATA lv_none TYPE abap_bool.
    ranges( EXPORTING is_filter = is_filter
            IMPORTING et_org = mt_org et_type = mt_type et_repo = mt_repo ev_none = lv_none ).
    IF lv_none = abap_true.
      RETURN.
    ENDIF.
    CLEAR mt_hold.
    IF iv_all_time = abap_true.
      lv_to = '99991231235959'.
      mt_hold = VALUE #( ( sign = 'I' option = 'EQ' low = abap_false ) ).
    ELSE.
      period( EXPORTING is_filter = is_filter IMPORTING ev_from = lv_from ev_to = lv_to ev_last = lv_last ).
    ENDIF.

    WITH +docs AS (
      SELECT FROM zdh_doc AS d
        INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
        INNER JOIN zdh_doc_ver AS r ON r~doc_id = d~doc_id AND r~ver_no = d~cur_ver
        FIELDS r~repo_id, d~doctype, d~org_id,
               tstmp_to_dats( tstmp    = CAST( floor( d~created_at ) AS DEC( 15, 0 ) ),
                              tzone    = @mv_tzone,
                              client   = @sy-mandt,
                              on_error = @sql_tstmp_to_dats=>set_to_null ) AS day
        WHERE v~uname = @mv_uname AND d~status = 'A'
          AND d~created_at >= @lv_from AND d~created_at < @lv_to
          AND d~doctype IN @mt_type AND r~repo_id IN @mt_repo AND d~org_id IN @mt_org
          AND d~hold IN @mt_hold )
      SELECT FROM +docs
        FIELDS day, repo_id, doctype, org_id, COUNT(*) AS doc_count
        GROUP BY day, repo_id, doctype, org_id
        INTO CORRESPONDING FIELDS OF TABLE @rt.
  ENDMETHOD.

  METHOD volume.
    LOOP AT daily( is_filter ) INTO DATA(ls_day).
      COLLECT VALUE ty_volume( month     = ls_day-day(6)
                               repo_id   = ls_day-repo_id
                               doctype   = ls_day-doctype
                               doc_count = ls_day-doc_count ) INTO rt.
    ENDLOOP.
    SORT rt BY month repo_id doctype.
  ENDMETHOD.

  METHOD growth.
    CHECK iv_before > 0.
    rv_pct = round( val = nmin( val1 = iv_added * 100 / iv_before val2 = CONV decfloat34( '99999999.9' ) )
                    dec = 1 ).
  ENDMETHOD.

  METHOD repo_usage.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.
    DATA lv_last TYPE ty_month.
    ranges( EXPORTING is_filter = is_filter
            IMPORTING et_org = DATA(lt_org) et_type = DATA(lt_type) et_repo = DATA(lt_repo) ev_none = DATA(lv_none) ).
    IF lv_none = abap_true.
      RETURN.
    ENDIF.
    period( EXPORTING is_filter = is_filter IMPORTING ev_last = lv_last ).
    lv_from = month_start( lv_last ).
    lv_to = month_start( next_month( lv_last ) ).

    SELECT FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      INNER JOIN zdh_doc_ver AS r ON r~doc_id = d~doc_id AND r~ver_no = d~cur_ver
      FIELDS r~repo_id,
             COUNT(*) AS doc_count,
             SUM( r~file_size ) AS bytes,
             SUM( CASE WHEN d~created_at >= @lv_from AND d~created_at < @lv_to THEN r~file_size ELSE 0 END ) AS added
      WHERE v~uname = @mv_uname AND d~status = 'A'
        AND d~doctype IN @lt_type AND r~repo_id IN @lt_repo AND d~org_id IN @lt_org
      GROUP BY r~repo_id
      INTO TABLE @DATA(lt_rows).

    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_before) = ls_row-bytes - ls_row-added.
      APPEND VALUE #( repo_id    = ls_row-repo_id
                      doc_count  = ls_row-doc_count
                      bytes      = ls_row-bytes
                      growth_pct = growth( iv_added = CONV #( ls_row-added ) iv_before = CONV #( lv_before ) ) ) TO rt.
    ENDLOOP.
    SORT rt BY repo_id.
  ENDMETHOD.

  METHOD sector_map.
    SELECT f~org_id, f~ancestor_id AS sector_id FROM zdh_org_flat AS f
      INNER JOIN zdh_org AS o ON o~org_id = f~ancestor_id
      WHERE o~kind = 'S'
      INTO TABLE @DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      INSERT VALUE #( org_id = ls_row-org_id sector_id = ls_row-sector_id ) INTO TABLE rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD sector.
    DATA(lt_map) = sector_map( ).
    LOOP AT daily( is_filter ) INTO DATA(ls_day).
      READ TABLE lt_map INTO DATA(ls_map) WITH TABLE KEY org_id = ls_day-org_id.
      IF sy-subrc <> 0.
        CLEAR ls_map.
      ENDIF.
      COLLECT VALUE ty_sector( sector_id = ls_map-sector_id doctype = ls_day-doctype doc_count = ls_day-doc_count )
        INTO rt.
    ENDLOOP.
    SORT rt BY sector_id doctype.
  ENDMETHOD.

  METHOD unit.
    DATA lv_last TYPE ty_month.
    period( EXPORTING is_filter = is_filter IMPORTING ev_last = lv_last ).
    DATA(lt_map) = sector_map( ).
    LOOP AT daily( is_filter ) INTO DATA(ls_day).
      READ TABLE lt_map INTO DATA(ls_map) WITH TABLE KEY org_id = ls_day-org_id.
      IF sy-subrc <> 0.
        CLEAR ls_map.
      ENDIF.
      COLLECT VALUE ty_unit( sector_id   = ls_map-sector_id
                             org_id      = ls_day-org_id
                             doc_count   = ls_day-doc_count
                             month_count = COND #( WHEN ls_day-day(6) = lv_last THEN ls_day-doc_count ) ) INTO rt.
    ENDLOOP.
    SORT rt BY sector_id org_id.
  ENDMETHOD.

  METHOD weekday.
    " 01.01.2024 Pazartesi; MOD her zaman negatif olmayan sonuç verir.
    DATA lv_base TYPE d VALUE '20240101'.
    rv = ( iv_date - lv_base ) MOD 7 + 1.
  ENDMETHOD.

  METHOD activity.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.
    DATA lv_last TYPE ty_month.
    IF mv_admin = abap_false.
      RETURN.
    ENDIF.
    period( EXPORTING is_filter = is_filter IMPORTING ev_from = lv_from ev_to = lv_to ev_last = lv_last ).

    WITH +log AS (
      SELECT FROM zdh_access_log
        FIELDS action,
               tstmp_to_dats( tstmp    = CAST( floor( ts ) AS DEC( 15, 0 ) ),
                              tzone    = @mv_tzone,
                              client   = @sy-mandt,
                              on_error = @sql_tstmp_to_dats=>set_to_null ) AS day,
               tstmp_to_tims( tstmp    = CAST( floor( ts ) AS DEC( 15, 0 ) ),
                              tzone    = @mv_tzone,
                              client   = @sy-mandt,
                              on_error = @sql_tstmp_to_tims=>set_to_null ) AS tim
        WHERE ts >= @lv_from AND ts < @lv_to )
      SELECT FROM +log
        FIELDS day, substring( tim, 1, 2 ) AS hh, action, COUNT(*) AS cnt
        GROUP BY day, substring( tim, 1, 2 ), action
        INTO TABLE @DATA(lt_rows).

    LOOP AT lt_rows INTO DATA(ls_row).
      COLLECT VALUE ty_activity( weekday   = weekday( ls_row-day )
                                 hour      = CONV i( ls_row-hh )
                                 views     = COND #( WHEN ls_row-action = 'VIEW' OR ls_row-action = 'PREV' THEN ls_row-cnt )
                                 downloads = COND #( WHEN ls_row-action = 'DOWN' OR ls_row-action = 'MPDF' THEN ls_row-cnt ) ) INTO rt.
    ENDLOOP.
    SORT rt BY weekday hour.
  ENDMETHOD.

  METHOD activity_users.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.
    DATA lv_last TYPE ty_month.
    IF mv_admin = abap_false.
      RETURN.
    ENDIF.
    period( EXPORTING is_filter = is_filter IMPORTING ev_from = lv_from ev_to = lv_to ev_last = lv_last ).

    SELECT uname, action, COUNT(*) AS cnt FROM zdh_access_log
      WHERE ts >= @lv_from AND ts < @lv_to
      GROUP BY uname, action
      INTO TABLE @DATA(lt_log).
    LOOP AT lt_log INTO DATA(ls_log).
      COLLECT VALUE ty_activity_user( uname     = ls_log-uname
                                      views     = COND #( WHEN ls_log-action = 'VIEW' OR ls_log-action = 'PREV' THEN ls_log-cnt )
                                      downloads = COND #( WHEN ls_log-action = 'DOWN' OR ls_log-action = 'MPDF' THEN ls_log-cnt ) ) INTO rt.
    ENDLOOP.

    SELECT uploaded_by, COUNT(*) AS cnt FROM zdh_doc_ver
      WHERE uploaded_at >= @lv_from AND uploaded_at < @lv_to
      GROUP BY uploaded_by
      INTO TABLE @DATA(lt_up).
    LOOP AT lt_up INTO DATA(ls_up).
      COLLECT VALUE ty_activity_user( uname = ls_up-uploaded_by uploads = ls_up-cnt ) INTO rt.
    ENDLOOP.
    SORT rt BY views DESCENDING uname.
  ENDMETHOD.

  METHOD quality.
    ranges( EXPORTING is_filter = is_filter
            IMPORTING et_org = DATA(lt_org) et_type = DATA(lt_type) et_repo = DATA(lt_repo) ev_none = DATA(lv_none) ).
    IF lv_none = abap_true.
      RETURN.
    ENDIF.

    SELECT d~doctype, COUNT(*) AS cnt FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      INNER JOIN zdh_dtype AS t ON t~doctype = d~doctype
      WHERE v~uname = @mv_uname AND d~status = 'A'
        AND d~doctype IN @lt_type AND t~repo_id IN @lt_repo AND d~org_id IN @lt_org
      GROUP BY d~doctype
      INTO TABLE @DATA(lt_count).

    SELECT d~doctype, COUNT( DISTINCT d~doc_id ) AS cnt FROM zdh_doc AS d
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      INNER JOIN zdh_dtype AS t ON t~doctype = d~doctype
      INNER JOIN zdh_dtfld AS f ON f~doctype = d~doctype
      LEFT OUTER JOIN zdh_index AS i ON i~doc_id = d~doc_id AND i~fieldname = f~fieldname
      WHERE v~uname = @mv_uname AND d~status = 'A' AND f~required = @abap_true AND i~doc_id IS NULL
        AND d~doctype IN @lt_type AND t~repo_id IN @lt_repo AND d~org_id IN @lt_org
      GROUP BY d~doctype
      INTO TABLE @DATA(lt_missing).

    LOOP AT lt_count INTO DATA(ls_count).
      READ TABLE lt_missing INTO DATA(ls_missing) WITH KEY doctype = ls_count-doctype.
      IF sy-subrc <> 0.
        CLEAR ls_missing.
      ENDIF.
      APPEND VALUE #( doctype   = ls_count-doctype
                      doc_count = ls_count-cnt
                      missing   = ls_missing-cnt
                      ratio     = COND #( WHEN ls_count-cnt > 0 THEN CONV decfloat34( ls_missing-cnt ) * 100 / ls_count-cnt ) ) TO rt.
    ENDLOOP.
    SORT rt BY doctype.
  ENDMETHOD.

  METHOD retention.
    DATA lv_year_from TYPE ty_year.
    DATA lv_year TYPE i.
    lv_year_from = iv_year_from.
    IF lv_year_from IS INITIAL.
      lv_year_from = sy-datum(4) + 1.
    ENDIF.

    SELECT doctype, retention_months, ret_action FROM zdh_dtype INTO TABLE @DATA(lt_types).
    LOOP AT daily( is_filter = is_filter iv_all_time = abap_true ) INTO DATA(ls_day).
      READ TABLE lt_types INTO DATA(ls_type) WITH KEY doctype = ls_day-doctype.
      IF sy-subrc <> 0 OR ls_type-retention_months <= 0.
        CONTINUE.
      ENDIF.
      " Bitiş yılı = belge tarihi + saklama süresi (ay).
      lv_year = ( ls_day-day(4) * 12 + ls_day-day+4(2) - 1 + ls_type-retention_months ) DIV 12.
      IF lv_year < lv_year_from OR lv_year > lv_year_from + 4.
        CONTINUE.
      ENDIF.
      COLLECT VALUE ty_retention( year    = lv_year
                                  doctype = ls_day-doctype
                                  destroy = COND #( WHEN ls_type-ret_action = 'R' OR ls_type-ret_action IS INITIAL
                                                    THEN ls_day-doc_count )
                                  review  = COND #( WHEN ls_type-ret_action = 'K' OR ls_type-ret_action = 'M'
                                                    THEN ls_day-doc_count ) ) INTO rt.
    ENDLOOP.
    SORT rt BY year doctype.
  ENDMETHOD.

  METHOD security.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.
    DATA lv_last TYPE ty_month.
    IF mv_admin = abap_false.
      RETURN.
    ENDIF.
    period( EXPORTING is_filter = is_filter IMPORTING ev_from = lv_from ev_to = lv_to ev_last = lv_last ).

    WITH +deny AS (
      SELECT FROM zdh_audit
        FIELDS tstmp_to_dats( tstmp    = CAST( floor( ts ) AS DEC( 15, 0 ) ),
                              tzone    = @mv_tzone,
                              client   = @sy-mandt,
                              on_error = @sql_tstmp_to_dats=>set_to_null ) AS day
        WHERE action = 'DENY' AND ts >= @lv_from AND ts < @lv_to )
      SELECT FROM +deny
        FIELDS substring( day, 1, 6 ) AS month, COUNT(*) AS denied
        GROUP BY substring( day, 1, 6 )
        INTO CORRESPONDING FIELDS OF TABLE @rt.
    SORT rt BY month.
  ENDMETHOD.

  METHOD sla.
    TYPES: BEGIN OF ty_acc,
             step_name TYPE zdh_text,
             hours     TYPE decfloat34,
             done      TYPE i,
             late      TYPE i,
             sla_hours TYPE i,
           END OF ty_acc.
    DATA lt_acc TYPE SORTED TABLE OF ty_acc WITH UNIQUE KEY step_name.
    ranges( EXPORTING is_filter = is_filter
            IMPORTING et_org = DATA(lt_org) et_type = DATA(lt_type) et_repo = DATA(lt_repo) ev_none = DATA(lv_none) ).
    IF lv_none = abap_true.
      RETURN.
    ENDIF.
    period( EXPORTING is_filter = is_filter IMPORTING ev_from = DATA(lv_from) ev_to = DATA(lv_to) ).

    SELECT s~name, s~sla_h, t~opened_at, t~due_at, t~decided_at
      FROM zdh_wf_task AS t
      INNER JOIN zdh_wf_inst AS i ON i~inst_id = t~inst_id
      INNER JOIN zdh_wf_step AS s ON s~flow_id = i~flow_id AND s~ver = i~ver AND s~step_id = t~step_id
      INNER JOIN zdh_doc AS d ON d~doc_id = i~doc_id
      INNER JOIN zi_dh_docvisible AS v ON v~docid = d~doc_id
      INNER JOIN zdh_dtype AS dt ON dt~doctype = d~doctype
      WHERE v~uname = @mv_uname AND t~status = 'D' AND t~decision <> 'F'
        AND t~decided_at >= @lv_from AND t~decided_at < @lv_to
        AND d~doctype IN @lt_type AND dt~repo_id IN @lt_repo AND d~org_id IN @lt_org
      INTO TABLE @DATA(lt_task).

    LOOP AT lt_task INTO DATA(ls_task).
      READ TABLE lt_acc ASSIGNING FIELD-SYMBOL(<ls_acc>) WITH TABLE KEY step_name = ls_task-name.
      IF sy-subrc <> 0.
        INSERT VALUE #( step_name = ls_task-name ) INTO TABLE lt_acc ASSIGNING <ls_acc>.
      ENDIF.
      <ls_acc>-hours = <ls_acc>-hours + cl_abap_tstmp=>subtract( tstmp1 = ls_task-decided_at tstmp2 = ls_task-opened_at ) / 3600.
      <ls_acc>-done = <ls_acc>-done + 1.
      IF ls_task-due_at IS NOT INITIAL AND ls_task-decided_at > ls_task-due_at.
        <ls_acc>-late = <ls_acc>-late + 1.
      ENDIF.
      IF ls_task-sla_h > <ls_acc>-sla_hours.
        <ls_acc>-sla_hours = ls_task-sla_h.
      ENDIF.
    ENDLOOP.

    rt = VALUE #( FOR a IN lt_acc ( step_name = a-step_name
                                    avg_hours = round( val = a-hours / a-done dec = 1 )
                                    sla_hours = a-sla_hours
                                    late_pct  = round( val = CONV decfloat34( a-late * 100 ) / a-done dec = 1 )
                                    done      = a-done ) ).
  ENDMETHOD.
ENDCLASS.
