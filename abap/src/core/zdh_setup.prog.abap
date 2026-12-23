*&---------------------------------------------------------------------*
*& ZDH_SETUP — DocHub ilk kurulum
*& Eksik varsayılan ayarları (ZDH_CONFIG) ve geliştirme istemcisinde
*& veritabanı saklama deposunu (ZD) yazar. Tekrar çalıştırmak güvenlidir.
*& Content Server deposu burada açılmaz: bilgileri gelince Yönetim >
*& Depolar ekranından tanımlanır (docs/kurulum.md).
*&---------------------------------------------------------------------*
REPORT zdh_setup.

PARAMETERS p_test AS CHECKBOX DEFAULT abap_true.

START-OF-SELECTION.
  AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'.
  IF sy-subrc <> 0.
    MESSAGE e040(zdh).
  ENDIF.

  DATA(gt_log) = zcl_dh_setup=>seed( ).
  IF p_test = abap_true.
    ROLLBACK WORK.
    WRITE / 'Test run: nothing saved.'.
  ELSE.
    COMMIT WORK.
  ENDIF.
  IF gt_log IS INITIAL.
    WRITE / 'Nothing to do: all defaults already present.'.
  ENDIF.
  LOOP AT gt_log INTO DATA(gv_line).
    WRITE / gv_line.
  ENDLOOP.
