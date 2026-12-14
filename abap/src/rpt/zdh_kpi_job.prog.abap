*&---------------------------------------------------------------------*
*& DocHub gece KPI görüntüsü. SM36: her gün 02:00 (docs/kurulum.md).
*&---------------------------------------------------------------------*
REPORT zdh_kpi_job.

" Boş bırakılırsa çalıştığı günün tarihi. Varsayılan değer verilmez: iş değişkeni (variant) kaydedildiği günün
" tarihini saklar ve iş her gece aynı günün görüntüsünü yazardı.
PARAMETERS p_date TYPE d.

START-OF-SELECTION.
  DATA(gv_date) = COND d( WHEN p_date IS INITIAL THEN sy-datum ELSE p_date ).
  DATA(gt_kpi) = zcl_dh_kpi=>snapshot( gv_date ).
  COMMIT WORK.
  LOOP AT gt_kpi INTO DATA(gs_kpi).
    WRITE: / gs_kpi-kpi, gs_kpi-value.
  ENDLOOP.
