"! <p class="shorttext synchronized">DocHub retention due notification</p>
"! Saklama süresi uyarısı (plan M7c Ruling 2): türünde NOTIF_RET90 işaretli etkin belgelerin saklama bitişine
"! tam 90 gün kala yöneticilere RET_DUE bildirimi. Bitiş = oluşturma günü + RETENTION_MONTHS (ZCL_DH_REPORT
"! saklama hesabıyla aynı taban). Günlük iş ZDH_TRASH_JOB çağırır; tam gün kuralı tekrarı önler.
CLASS zcl_dh_retention DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS gc_days_before TYPE i VALUE 90.
    "! @parameter rv_count | bildirilen belge sayısı
    CLASS-METHODS notify_due
      IMPORTING iv_today        TYPE d DEFAULT sy-datum
      RETURNING VALUE(rv_count) TYPE i.
    "! Oluşturma zamanına ay ekler; ay sonunu aşan gün ayın son gününe çekilir (31.01 + 1 ay = 28/29.02).
    CLASS-METHODS end_date
      IMPORTING iv_created TYPE timestampl
                iv_months  TYPE i
      RETURNING VALUE(rv)  TYPE d.
ENDCLASS.

CLASS zcl_dh_retention IMPLEMENTATION.
  METHOD notify_due.
    SELECT d~doc_id, d~title, d~created_at, t~retention_months
      FROM zdh_doc AS d INNER JOIN zdh_dtype AS t ON t~doctype = d~doctype
      WHERE d~status = 'A' AND d~hold = @abap_false AND t~notif_ret90 = @abap_true AND t~retention_months > 0
      INTO TABLE @DATA(lt_docs).
    IF lt_docs IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_admins) = zcl_dh_trash=>admins( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      IF end_date( iv_created = ls_doc-created_at iv_months = ls_doc-retention_months ) - iv_today <> gc_days_before.
        CONTINUE.
      ENDIF.
      rv_count = rv_count + 1.
      LOOP AT lt_admins INTO DATA(lv_admin).
        zcl_dh_notif=>add( iv_user   = lv_admin
                           iv_kind   = 'RET_DUE'
                           it_params = VALUE #( ( condense( CONV string( ls_doc-title ) ) ) )
                           iv_link   = |doc/{ ls_doc-doc_id }| ).
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD end_date.
    DATA lv_date TYPE d.
    DATA lv_last TYPE d.
    DATA lv_day TYPE i.
    DATA lv_index TYPE i.
    DATA lv_year TYPE i.
    DATA lv_month TYPE i.
    " Zaman damgası YYYYMMDDhhmmss,fffffff: gün kısmı (UTC; rapordaki saklama hesabıyla aynı).
    lv_day = iv_created DIV 1000000.
    lv_date = |{ lv_day }|.
    lv_index = lv_date(4) * 12 + lv_date+4(2) - 1 + iv_months.
    lv_year = lv_index DIV 12.
    lv_month = lv_index MOD 12 + 1.
    " Hedef ayın son günü: bir sonraki ayın ilk gününden bir gün önce.
    IF lv_month = 12.
      lv_last = |{ lv_year + 1 WIDTH = 4 ALIGN = RIGHT PAD = '0' }0101|.
    ELSE.
      lv_last = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = '0' }{ lv_month + 1 WIDTH = 2 ALIGN = RIGHT PAD = '0' }01|.
    ENDIF.
    lv_last = lv_last - 1.
    rv = |{ lv_year WIDTH = 4 ALIGN = RIGHT PAD = '0' }{ lv_month WIDTH = 2 ALIGN = RIGHT PAD = '0' }{ lv_date+6(2) }|.
    IF lv_date+6(2) > lv_last+6(2).
      rv = lv_last.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
