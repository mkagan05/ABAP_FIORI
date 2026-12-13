*&---------------------------------------------------------------------*
*& DocHub çöp kutusu işi (plan M7b Ruling 8). SM36: her gün 03:00 (docs/kurulum.md §19).
*& Süresi dolan çöp belgeleri için yöneticilere TRASH_DUE bildirimi; kendiliğinden silmez.
*& M7c: saklama süresine 90 gün kalan belgeler için RET_DUE (ZCL_DH_RETENTION).
*&---------------------------------------------------------------------*
REPORT zdh_trash_job.

PARAMETERS p_date TYPE d DEFAULT sy-datum.

START-OF-SELECTION.
  DATA(gv_count) = zcl_dh_trash=>notify_due( p_date ).
  DATA(gv_ret) = zcl_dh_retention=>notify_due( p_date ).
  COMMIT WORK.
  WRITE: / 'TRASH_DUE', gv_count, / 'RET_DUE', gv_ret.
