"! <p class="shorttext synchronized">DocHub flow SAP function interface reader</p>
"! ZCL_DH_WF_IFACE'in fonksiyon okuyucusu; birim testleri set_test_reader ile değiştirir.
"! Varsayılan: TFDIR ve FUPARAREF (yalnız okuma; kaynak yüklenmez).
INTERFACE zif_dh_wf_func_reader PUBLIC.
  "! Ham parametre. kind: I girdi, E çıktı, C değişen, T tablo.
  "! typename: FUPARAREF-STRUCTURE (TYPE ya da LIKE başvurusu, ör. BAPIACHE09 ya da BAPIACHE09-COMP_CODE).
  TYPES: BEGIN OF ty_raw,
           name     TYPE string,
           kind     TYPE c LENGTH 1,
           typename TYPE string,
           optional TYPE abap_bool,
         END OF ty_raw,
         tt_raw TYPE STANDARD TABLE OF ty_raw WITH EMPTY KEY.

  "! Fonksiyon sistemde var mı (büyük harfli ad).
  METHODS exists
    IMPORTING iv_func   TYPE rs38l_fnam
    RETURNING VALUE(rv) TYPE abap_bool.
  "! Parametreler; fonksiyon yoksa ZCX_DH 193.
  METHODS read
    IMPORTING iv_func   TYPE rs38l_fnam
    RETURNING VALUE(rt) TYPE tt_raw
    RAISING   zcx_dh.
ENDINTERFACE.
