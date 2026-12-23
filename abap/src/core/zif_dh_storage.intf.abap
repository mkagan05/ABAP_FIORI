"! <p class="shorttext synchronized">DocHub content storage</p>
"! Belge içeriğinin saklandığı yer. Uygulamalar: ZCL_DH_STORAGE_CS (Content Server),
"! ZCL_DH_STORAGE_DB (yalnız geliştirme/test). Seçim ZCL_DH_STORAGE_FACTORY'de.
INTERFACE zif_dh_storage PUBLIC.
  METHODS create
    IMPORTING iv_content           TYPE xstring
              iv_mime              TYPE string
              iv_file_name         TYPE string
    RETURNING VALUE(rv_storage_id) TYPE string
    RAISING   zcx_dh.
  METHODS read
    IMPORTING iv_storage_id     TYPE string
    RETURNING VALUE(rv_content) TYPE xstring
    RAISING   zcx_dh.
  METHODS delete
    IMPORTING iv_storage_id TYPE string
    RAISING   zcx_dh.
ENDINTERFACE.
