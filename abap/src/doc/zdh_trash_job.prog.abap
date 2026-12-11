*&---------------------------------------------------------------------*
*& DocHub çöp kutusu işi (plan M7b Ruling 8). SM36: her gün 03:00 (docs/kurulum.md §19).
*& Süresi dolan çöp belgeleri için yöneticilere TRASH_DUE bildirimi; kendiliğinden silmez.
*&---------------------------------------------------------------------*
REPORT zdh_trash_job.

PARAMETERS p_date TYPE d DEFAULT sy-datum.

START-OF-SELECTION.
  DATA(gv_count) = zcl_dh_trash=>notify_due( p_date ).
  COMMIT WORK.
  WRITE: / 'TRASH_DUE', gv_count.
