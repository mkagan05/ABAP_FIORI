"! <p class="shorttext synchronized">DocHub flow code step action</p>
"! Kod adımı: ABAP geliştiricisinin yazdığı sınıf bu arayüzü uygular ve ZDH_WF_ACTION izin listesine eklenir.
"! Motor sınıfı arka plan kuyruğunda (ZDH_WF_RUN) oluşturur, params( ) ile eşlemeyi doğrular, execute( ) çağırır.
"! execute içinde COMMIT yazılmaz; LUW'u ZCL_DH_WF_RUNNER yönetir.
INTERFACE zif_dh_wf_action PUBLIC.
  "! direction: I girdi, O çıktı. vtype: S metin, N sayı, D tarih, B mantıksal.
  TYPES: BEGIN OF ty_param,
           name      TYPE zdh_wf_vname,
           direction TYPE c LENGTH 1,
           vtype     TYPE zdh_wf_vtype,
           mandatory TYPE abap_bool,
           descr     TYPE string,
         END OF ty_param,
         tt_param TYPE STANDARD TABLE OF ty_param WITH EMPTY KEY.

  "! Sınıfın parametreleri (tasarımcıda eşleme listesi).
  METHODS params
    RETURNING VALUE(rt) TYPE tt_param.
  "! Adımı çalıştırır: girdileri io_ctx->get, çıktıları io_ctx->set ile.
  METHODS execute
    IMPORTING io_ctx TYPE REF TO zif_dh_wf_ctx
    RAISING   zcx_dh.
ENDINTERFACE.
