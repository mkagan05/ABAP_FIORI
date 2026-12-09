"! <p class="shorttext synchronized">DocHub nightly KPI snapshot</p>
"! Gösterge paneli rakamları: her gece ZDH_KPI_JOB ile ZDH_KPI_SNAP'e yazılır.
"! Yalnız toplamlar tutulur (belge bilgisi yok). PEND açık görev sayısı, SLA son 30 günde biten görevlerin
"! zamanında oranı (ZCL_DH_WF_STAT); biten görev yoksa SLA satırı yazılmaz.
CLASS zcl_dh_kpi DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_kpi,
             kpi   TYPE zdh_kpi,
             value TYPE zdh_kpi_snap-value,
           END OF ty_kpi,
           tt_kpi TYPE STANDARD TABLE OF ty_kpi WITH EMPTY KEY.
    CONSTANTS: BEGIN OF gc_kpi,
                 docs  TYPE zdh_kpi VALUE 'DOCS',
                 bytes TYPE zdh_kpi VALUE 'BYTES',
                 uplm  TYPE zdh_kpi VALUE 'UPLM',
                 miss  TYPE zdh_kpi VALUE 'MISS',
                 pend  TYPE zdh_kpi VALUE 'PEND',
                 sla   TYPE zdh_kpi VALUE 'SLA',
               END OF gc_kpi.

    "! KPI değerlerini iv_date gününe göre hesaplar (UPLM: iv_date'in ayı, sistem saat dilimi).
    CLASS-METHODS compute
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rt) TYPE tt_kpi.
    "! Hesaplar ve ZDH_KPI_SNAP'e yazar; aynı gün yeniden çalışırsa üzerine yazar. COMMIT yapmaz.
    CLASS-METHODS snapshot
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rt) TYPE tt_kpi.
ENDCLASS.

CLASS zcl_dh_kpi IMPLEMENTATION.
  METHOD compute.
    DATA lv_first TYPE d.
    DATA lv_next TYPE d.
    DATA lv_from_s TYPE timestamp.
    DATA lv_to_s TYPE timestamp.
    DATA lv_from TYPE timestampl.
    DATA lv_to TYPE timestampl.

    SELECT COUNT(*) FROM zdh_doc WHERE status = 'A' INTO @DATA(lv_docs).

    SELECT SUM( v~file_size ) FROM zdh_doc AS d
      INNER JOIN zdh_doc_ver AS v ON v~doc_id = d~doc_id AND v~ver_no = d~cur_ver
      WHERE d~status = 'A'
      INTO @DATA(lv_bytes).

    " Ay aralığı [ayın 1'i 00:00, sonraki ayın 1'i 00:00) sistem saat diliminde.
    lv_first = iv_date.
    lv_first+6(2) = '01'.
    lv_next = lv_first + 31.
    lv_next+6(2) = '01'.
    CONVERT DATE lv_first TIME '000000' INTO TIME STAMP lv_from_s TIME ZONE sy-zonlo.
    CONVERT DATE lv_next TIME '000000' INTO TIME STAMP lv_to_s TIME ZONE sy-zonlo.
    lv_from = lv_from_s.
    lv_to = lv_to_s.
    SELECT COUNT(*) FROM zdh_doc_ver
      WHERE ver_no = 1 AND uploaded_at >= @lv_from AND uploaded_at < @lv_to
      INTO @DATA(lv_uplm).

    " Zorunlu alanlarından en az biri için indeks satırı olmayan etkin belge.
    SELECT COUNT( DISTINCT d~doc_id ) FROM zdh_doc AS d
      INNER JOIN zdh_dtfld AS f ON f~doctype = d~doctype
      LEFT OUTER JOIN zdh_index AS i ON i~doc_id = d~doc_id AND i~fieldname = f~fieldname
      WHERE d~status = 'A' AND f~required = @abap_true AND i~doc_id IS NULL
      INTO @DATA(lv_miss).

    SELECT COUNT(*) FROM zdh_wf_task WHERE status = 'O' INTO @DATA(lv_pend).

    " SLA: iv_date gününün sonuna kadar son 30 gün.
    DATA lv_end_s TYPE timestamp.
    DATA lv_end TYPE timestampl.
    CONVERT DATE iv_date TIME '235959' INTO TIME STAMP lv_end_s TIME ZONE sy-zonlo.
    lv_end = lv_end_s.
    SELECT SINGLE @abap_true FROM zdh_wf_task
      WHERE status = 'D' AND decision <> 'F'
        AND decided_at >= @( cl_abap_tstmp=>subtractsecs( tstmp = lv_end secs = zcl_dh_wf_stat=>gc_window_days * 86400 ) )
      INTO @DATA(lv_any_done).

    rt = VALUE #( ( kpi = gc_kpi-docs value = lv_docs )
                  ( kpi = gc_kpi-bytes value = lv_bytes )
                  ( kpi = gc_kpi-uplm value = lv_uplm )
                  ( kpi = gc_kpi-miss value = lv_miss )
                  ( kpi = gc_kpi-pend value = lv_pend ) ).
    IF lv_any_done = abap_true.
      APPEND VALUE #( kpi = gc_kpi-sla value = NEW zcl_dh_wf_stat( iv_now = lv_end )->kpi( )-sla_pct ) TO rt.
    ENDIF.
  ENDMETHOD.

  METHOD snapshot.
    DATA lt_rows TYPE STANDARD TABLE OF zdh_kpi_snap WITH EMPTY KEY.
    rt = compute( iv_date ).
    lt_rows = VALUE #( FOR ls_kpi IN rt ( snap_date = iv_date kpi = ls_kpi-kpi value = ls_kpi-value ) ).
    MODIFY zdh_kpi_snap FROM TABLE @lt_rows.
  ENDMETHOD.
ENDCLASS.
