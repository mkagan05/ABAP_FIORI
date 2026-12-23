"! <p class="shorttext synchronized">DocHub flow code step context</p>
"! Kod adımına (ZIF_DH_WF_ACTION) verilen bağlam: parametre değerleri, belge, indeks ve günlük.
"! Değer tipi ZCL_DH_WF_EXPR=>TY_VAL ile aynıdır (o da ZIF_DH_WF_EXPR_ENV=>TY_VAL'in eşidir);
"! indeks tipi ZCL_DH_WF_COND=>TT_INDEX ile aynı yapıdadır (arayüz sınıf tipine başvuramaz).
INTERFACE zif_dh_wf_ctx PUBLIC.
  TYPES: BEGIN OF ty_index,
           fieldname TYPE c LENGTH 30,
           value     TYPE string,
         END OF ty_index,
         tt_index TYPE SORTED TABLE OF ty_index WITH UNIQUE KEY fieldname.

  "! Sınıf parametresinin değeri (girdi ifadeden hesaplanmış, çıktı set ile yazılmış).
  METHODS get
    IMPORTING iv_name   TYPE csequence
    RETURNING VALUE(rs) TYPE zif_dh_wf_expr_env=>ty_val
    RAISING   zcx_dh.
  "! Yalnız O yönlü parametreye yazılır.
  METHODS set
    IMPORTING iv_name TYPE csequence
              is_val  TYPE zif_dh_wf_expr_env=>ty_val
    RAISING   zcx_dh.
  "! Akışın belgesi.
  METHODS doc
    RETURNING VALUE(rs) TYPE zdh_doc.
  "! Belgenin indeks alanları.
  METHODS index
    RETURNING VALUE(rt) TYPE tt_index.
  "! ZDH_WF_LOG DETAIL; 220 karakterde kesilir. Gizli bilgi yazılmaz.
  METHODS log
    IMPORTING iv_text TYPE csequence.
ENDINTERFACE.
