"! <p class="shorttext synchronized">DocHub system statistics</p>
"! Plan M7b Ruling 5: Depolar ekranı (depo istatistiği, sunucu başına aylık büyüme) ve gösterge
"! panelinin sunucu yanıt süresi kartı. Yalnız yöneticiye (sorgu sınıfı ZCL_DH_Q_SYS denetler).
"! Günler ve aylar UTC'dir. Bayt, depodaki tüm sürümlerin boyutu (içerik sunucusunda kaplanan yer).
CLASS zcl_dh_sys_stat DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_repo_stat,
             repo_id       TYPE zdh_repo_id,
             descr         TYPE zdh_repo-descr,
             server_id     TYPE zdh_repo-server_id,
             sec_mode      TYPE zdh_repo-sec_mode,
             server_status TYPE zdh_server-status,
             docs          TYPE i,
             bytes         TYPE int8,
             growth        TYPE p LENGTH 8 DECIMALS 2,
             doctypes      TYPE i,
           END OF ty_repo_stat,
           tt_repo_stat TYPE STANDARD TABLE OF ty_repo_stat WITH NON-UNIQUE KEY repo_id.
    TYPES: BEGIN OF ty_month,
             server_id TYPE zdh_server-server_id,
             month     TYPE c LENGTH 6,
             bytes     TYPE int8,
           END OF ty_month,
           tt_month TYPE STANDARD TABLE OF ty_month WITH NON-UNIQUE KEY server_id month.
    TYPES: BEGIN OF ty_ms,
             day       TYPE d,
             server_id TYPE zdh_server-server_id,
             avg_ms    TYPE i,
             calls     TYPE i,
           END OF ty_ms,
           tt_ms TYPE STANDARD TABLE OF ty_ms WITH NON-UNIQUE KEY day server_id.
    "! Büyüme: son 30 günde yüklenen bayt / öncesindeki bayt × 100 (iki ondalık; öncesi yoksa 0).
    CLASS-METHODS repo_stats
      IMPORTING iv_today  TYPE d DEFAULT sy-datum
      RETURNING VALUE(rt) TYPE tt_repo_stat.
    "! Son 12 ay (bu ay dahil), sunucu başına o ay yüklenen bayt.
    CLASS-METHODS repo_months
      IMPORTING iv_today  TYPE d DEFAULT sy-datum
      RETURNING VALUE(rt) TYPE tt_month.
    "! Son 30 gün, sunucu başına içerik sunucusu çağrılarının (CS) ortalama süresi.
    CLASS-METHODS server_ms
      IMPORTING iv_today  TYPE d DEFAULT sy-datum
      RETURNING VALUE(rt) TYPE tt_ms.
  PRIVATE SECTION.
    CLASS-METHODS ts
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rv) TYPE timestampl.
ENDCLASS.

CLASS zcl_dh_sys_stat IMPLEMENTATION.
  METHOD ts.
    CONVERT DATE iv_date TIME '000000' INTO TIME STAMP DATA(lv_ts) TIME ZONE 'UTC'.
    rv = lv_ts.
  ENDMETHOD.

  METHOD repo_stats.
    DATA(lv_from) = ts( CONV d( iv_today - 30 ) ).
    SELECT r~repo_id, r~descr, r~server_id, r~sec_mode, s~status
      FROM zdh_repo AS r LEFT OUTER JOIN zdh_server AS s ON s~server_id = r~server_id
      ORDER BY r~repo_id
      INTO TABLE @DATA(lt_repo).
    SELECT repo_id, COUNT( DISTINCT doc_id ) AS docs, SUM( file_size ) AS bytes,
           SUM( CASE WHEN uploaded_at >= @lv_from THEN file_size ELSE 0 END ) AS added
      FROM zdh_doc_ver
      GROUP BY repo_id
      INTO TABLE @DATA(lt_use).
    SELECT repo_id, COUNT(*) AS types FROM zdh_dtype GROUP BY repo_id INTO TABLE @DATA(lt_types).

    LOOP AT lt_repo INTO DATA(ls_repo).
      DATA(ls_row) = VALUE ty_repo_stat( repo_id = ls_repo-repo_id descr = ls_repo-descr
                                         server_id = ls_repo-server_id sec_mode = ls_repo-sec_mode
                                         server_status = ls_repo-status ).
      READ TABLE lt_use INTO DATA(ls_use) WITH KEY repo_id = ls_repo-repo_id.
      IF sy-subrc = 0.
        ls_row-docs = ls_use-docs.
        ls_row-bytes = ls_use-bytes.
        DATA(lv_before) = ls_use-bytes - ls_use-added.
        IF lv_before > 0.
          ls_row-growth = round( val = nmin( val1 = CONV decfloat34( ls_use-added ) * 100 / lv_before
                                             val2 = CONV decfloat34( '999999.99' ) )
                                 dec = 2 ).
        ENDIF.
      ENDIF.
      READ TABLE lt_types INTO DATA(ls_types) WITH KEY repo_id = ls_repo-repo_id.
      IF sy-subrc = 0.
        ls_row-doctypes = ls_types-types.
      ENDIF.
      APPEND ls_row TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD repo_months.
    " Ay başına bir sorgu: 12 sınır zaman damgası; sürüm tablosu yükleme zamanına göre süzülür.
    DATA lv_start TYPE d.
    lv_start = |{ iv_today(6) }01|.
    DO 11 TIMES.
      lv_start = lv_start - 1.
      lv_start+6(2) = '01'.
    ENDDO.
    DO 12 TIMES.
      DATA(lv_next) = CONV d( lv_start + 31 ).
      lv_next+6(2) = '01'.
      DATA(lv_from) = ts( lv_start ).
      DATA(lv_to) = ts( lv_next ).
      SELECT r~server_id, SUM( v~file_size ) AS bytes
        FROM zdh_doc_ver AS v INNER JOIN zdh_repo AS r ON r~repo_id = v~repo_id
        WHERE v~uploaded_at >= @lv_from AND v~uploaded_at < @lv_to
        GROUP BY r~server_id
        INTO TABLE @DATA(lt_rows).
      LOOP AT lt_rows INTO DATA(ls_row).
        APPEND VALUE #( server_id = ls_row-server_id month = lv_start(6) bytes = ls_row-bytes ) TO rt.
      ENDLOOP.
      lv_start = lv_next.
    ENDDO.
  ENDMETHOD.

  METHOD server_ms.
    DATA(lv_day) = CONV d( iv_today - 29 ).
    WHILE lv_day <= iv_today.
      DATA(lv_from) = ts( lv_day ).
      DATA(lv_to) = ts( CONV d( lv_day + 1 ) ).
      SELECT server_id, SUM( ms ) AS total, COUNT(*) AS calls
        FROM zdh_int_log
        WHERE code = 'CS' AND ts >= @lv_from AND ts < @lv_to
        GROUP BY server_id
        INTO TABLE @DATA(lt_rows).
      LOOP AT lt_rows INTO DATA(ls_row) WHERE calls > 0.
        APPEND VALUE #( day = lv_day server_id = ls_row-server_id calls = ls_row-calls
                        avg_ms = round( val = CONV decfloat34( ls_row-total ) / ls_row-calls dec = 0 ) ) TO rt.
      ENDLOOP.
      lv_day = lv_day + 1.
    ENDWHILE.
  ENDMETHOD.
ENDCLASS.
