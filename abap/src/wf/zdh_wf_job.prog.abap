*&---------------------------------------------------------------------*
*& DocHub akış SLA işi. SM36: her saat başı (docs/kurulum.md).
*& Süresi geçmiş açık görevlere adımın SLA işlemi bir kez uygulanır:
*& n yöneticiye bildirim, d yöneticiye devir, a otomatik onay.
*& P_TEST: işlem yapılır, listelenir, sonra geri alınır (e-posta gitmez).
*&---------------------------------------------------------------------*
REPORT zdh_wf_job.

PARAMETERS p_test TYPE abap_bool AS CHECKBOX DEFAULT abap_false.

START-OF-SELECTION.
  DATA(gv_count) = zcl_dh_wf_engine=>escalate( ).
  WRITE: / gv_count.
  IF p_test = abap_true.
    ROLLBACK WORK.
  ELSE.
    COMMIT WORK.
  ENDIF.
