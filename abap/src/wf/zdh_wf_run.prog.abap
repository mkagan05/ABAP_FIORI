*&---------------------------------------------------------------------*
*& DocHub akış sistem adımı kuyruğu. SM36: dakikada bir, kullanıcı ZDH_WF_BATCH
*& (docs/kurulum.md). ZDH_WF_QUEUE'daki vadesi gelen SAP/kod adımlarını
*& ZCL_DH_WF_RUNNER ile her biri kendi LUW'unda çalıştırır.
*& P_MAX: bir çalıştırmada en çok satır. P_TEST: çalıştırılır, her satırdan
*& sonra geri alınır (COMMIT yok).
*&---------------------------------------------------------------------*
REPORT zdh_wf_run.

PARAMETERS p_max TYPE i DEFAULT 50.
PARAMETERS p_test TYPE abap_bool AS CHECKBOX DEFAULT abap_false.

START-OF-SELECTION.
  DATA(gv_count) = zcl_dh_wf_runner=>run( iv_max = p_max iv_test = p_test ).
  WRITE: / gv_count.
