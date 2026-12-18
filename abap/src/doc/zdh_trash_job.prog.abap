*&---------------------------------------------------------------------*
*& DocHub çöp kutusu işi (plan M7b Ruling 8). SM36: her gün 03:00 (docs/kurulum.md §19).
*& Süresi dolan çöp belgeleri için yöneticilere TRASH_DUE bildirimi; kendiliğinden silmez.
*& M7c: saklama süresine 90 gün kalan belgeler için RET_DUE (ZCL_DH_RETENTION).
*&---------------------------------------------------------------------*
REPORT zdh_trash_job.

" Boş bırakılırsa çalıştığı günün tarihi. Varsayılan değer verilmez: iş değişkeni (variant) kaydedildiği günün
" tarihini saklar ve iş her gece aynı günü işlerdi.
PARAMETERS p_date TYPE d.

START-OF-SELECTION.
  DATA(gv_date) = COND d( WHEN p_date IS INITIAL THEN sy-datum ELSE p_date ).
  DATA(gv_count) = zcl_dh_trash=>notify_due( gv_date ).
  DATA(gv_ret) = zcl_dh_retention=>notify_due( gv_date ).
  COMMIT WORK.
  WRITE: / 'TRASH_DUE', gv_count, / 'RET_DUE', gv_ret.
