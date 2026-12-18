"! OnlyOffice Document Server'a giden çağrılar (SM59 ZDH_ONLYOFFICE; plan M4 Ruling 6).
"! Uygulama ZCL_DH_OO_FETCH; birim testlerinde dublör.
INTERFACE zif_dh_oo_fetch PUBLIC.
  "! Geri çağırmadaki kaydedilmiş dosyayı indirir (adres önceden OO_URL ile denetlenir).
  METHODS get
    IMPORTING iv_url    TYPE string
    RETURNING VALUE(rv) TYPE xstring
    RAISING   zcx_dh.
  "! Komut servisi (CommandService.ashx): gövde imzalı JSON, yanıt JSON.
  METHODS command
    IMPORTING iv_body   TYPE string
              iv_auth   TYPE string
    RETURNING VALUE(rv) TYPE string
    RAISING   zcx_dh.
  "! Dönüştürme servisi (ConvertService.ashx, eşzamanlı): gövde imzalı JSON, yanıt JSON
  "! (Accept: application/json; plan M4 Ruling 10).
  METHODS convert
    IMPORTING iv_body   TYPE string
              iv_auth   TYPE string
    RETURNING VALUE(rv) TYPE string
    RAISING   zcx_dh.
ENDINTERFACE.
