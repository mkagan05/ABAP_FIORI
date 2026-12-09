"! Gizli anahtar deposu (plan M4 Ruling 3). Uygulama ZCL_DH_SECRET (SSF zarfı, ZDH_SECRET);
"! birim testlerinde dublör. Değer yoksa ya da açılamazsa 127.
INTERFACE zif_dh_secret PUBLIC.
  METHODS get
    IMPORTING iv_key    TYPE zdh_secret-secret_key
    RETURNING VALUE(rv) TYPE xstring
    RAISING   zcx_dh.
ENDINTERFACE.
