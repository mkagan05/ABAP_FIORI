"! <p class="shorttext synchronized">DocHub HTTP probe</p>
"! Plan M7b Ruling 4: içerik sunucusu ve HTTP entegrasyonlarının bağlantı yoklaması. Birim testinde dublör.
INTERFACE zif_dh_http_probe PUBLIC.
  TYPES: BEGIN OF ty_resp,
           code  TYPE i,
           body  TYPE string,
           ms    TYPE i,
           error TYPE string,
         END OF ty_resp.
  "! @parameter iv_dest | SM59 HTTP hedefi; doluysa iv_url yalnız yol ve sorgudur
  "! @parameter iv_url  | hedef yoksa tam adres
  METHODS get
    IMPORTING iv_dest     TYPE csequence
              iv_url      TYPE csequence
    RETURNING VALUE(rs)   TYPE ty_resp.
ENDINTERFACE.
