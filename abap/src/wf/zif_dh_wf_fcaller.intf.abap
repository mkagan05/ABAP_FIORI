"! <p class="shorttext synchronized">DocHub flow SAP function caller</p>
"! ZCL_DH_WF_FCALL'ın çağrı dikişi: varsayılan CALL FUNCTION ... PARAMETER-TABLE yapar;
"! birim testleri set_test_caller ile değiştirip RETURN ve çıktıları kendisi doldurur.
INTERFACE zif_dh_wf_fcaller PUBLIC.
  "! Fonksiyonu çağırır. ct_ptab satırlarının VALUE başvuruları çıktılarla dolar.
  "! ev_exc: tetiklenen klasik istisnanın adı (OTHERS, ERROR_MESSAGE dahil); boşsa istisna yok.
  "! Sınıf tabanlı istisnalar yayılır (çağıran yakalar).
  METHODS call
    IMPORTING iv_func TYPE rs38l_fnam
    EXPORTING ev_exc  TYPE string
    CHANGING  ct_ptab TYPE abap_func_parmbind_tab.
ENDINTERFACE.
