"! Yürütme dikişi: sap adımında ZCL_DH_WF_FCALL, kod adımında ZIF_DH_WF_ACTION sınıfı (lcl_exec);
"! birim testleri sahte yürütücü verir. COMMIT/ROLLBACK yok; ileti parametre ya da değişken değeri içermez.
INTERFACE lif_exec.
  METHODS execute
    IMPORTING is_row    TYPE zdh_wf_queue
              is_env    TYPE zcl_dh_wf_engine=>ty_sys_env
    RETURNING VALUE(rs) TYPE zcl_dh_wf_fcall=>ty_result.
ENDINTERFACE.

"! BAPI_TRANSACTION_COMMIT (WAIT) dikişi: RETURN E/A ise iletisi (güncelleme görevi hatası), değilse boş.
INTERFACE lif_commit.
  METHODS commit
    RETURNING VALUE(rv_error) TYPE string.
ENDINTERFACE.
