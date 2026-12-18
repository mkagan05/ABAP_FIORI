"! <p class="shorttext synchronized">DocHub flow expression environment</p>
"! İfade dilinin (ZCL_DH_WF_EXPR) değer kaynağı: akış değişkenleri, belge ve indeks alanları.
INTERFACE zif_dh_wf_expr_env PUBLIC.
  "! İfade değeri. kind: S metin, N sayı, D tarih (s = YYYYMMDD), B mantıksal.
  TYPES: BEGIN OF ty_val,
           kind TYPE c LENGTH 1,
           s    TYPE string,
           n    TYPE decfloat34,
           b    TYPE abap_bool,
         END OF ty_val.

  "! Akış değişkeni; tanımsızsa ZCX_DH 179.
  METHODS get_var
    IMPORTING iv_name     TYPE csequence
    RETURNING VALUE(rs)   TYPE ty_val
    RAISING   zcx_dh.
  "! Belge alanı: DOCTYPE SECTOR UNIT DECISION TITLE BOTYPE BOKEY.
  METHODS doc
    IMPORTING iv_field  TYPE csequence
    RETURNING VALUE(rs) TYPE ty_val.
  "! İndeks alanı (IDX.<alan>); yoksa boş metin.
  METHODS idx
    IMPORTING iv_field  TYPE csequence
    RETURNING VALUE(rs) TYPE ty_val.
ENDINTERFACE.
