*&---------------------------------------------------------------------*
*& DocHub — nihai sürüm işi (plan M4 Ruling 10)
*& Akışların nihai adımında bekleyen istekleri işler: PDF/A (OnlyOffice) ya da
*& kopya, kilitli v1.0, belge kilidi, akışın sürmesi. SM36'da 5 dakikada bir
*& çalışacak biçimde planlanır (kurulum: docs/kurulum.md). P_TEST: yalnız listeler.
*& Yetki: ZDH_APP ACTVT 02 (yönetim).
*&---------------------------------------------------------------------*
REPORT zdh_final_job.

PARAMETERS p_test AS CHECKBOX DEFAULT abap_false.

START-OF-SELECTION.
  AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'.
  IF sy-subrc <> 0.
    MESSAGE e040(zdh).
  ENDIF.
  DATA gv_now TYPE timestampl.
  GET TIME STAMP FIELD gv_now.
  DATA(gt_res) = zcl_dh_final=>run( iv_now = gv_now iv_test = p_test iv_commit = xsdbool( p_test = abap_false ) ).
  IF gt_res IS INITIAL.
    WRITE / 'No pending final version requests.'.
  ENDIF.
  LOOP AT gt_res INTO DATA(gs_res).
    WRITE: / gs_res-status, gs_res-doc_id, gs_res-inst_id, gs_res-ver_no, gs_res-msg.
  ENDLOOP.
