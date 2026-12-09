*&---------------------------------------------------------------------*
*& DocHub gece KPI görüntüsü. SM36: her gün 02:00 (docs/kurulum.md).
*&---------------------------------------------------------------------*
REPORT zdh_kpi_job.

PARAMETERS p_date TYPE d DEFAULT sy-datum.

START-OF-SELECTION.
  DATA(gt_kpi) = zcl_dh_kpi=>snapshot( p_date ).
  COMMIT WORK.
  LOOP AT gt_kpi INTO DATA(gs_kpi).
    WRITE: / gs_kpi-kpi, gs_kpi-value.
  ENDLOOP.
