"! <p class="shorttext synchronized">DocHub storage: database (dev/test)</p>
"! İçeriği ZDH_CONTENT_DEV tablosunda tutar. Üretimde fabrika bunu vermez (022).
CLASS zcl_dh_storage_db DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
ENDCLASS.


CLASS zcl_dh_storage_db IMPLEMENTATION.

  METHOD zif_dh_storage~create.
    DATA ls_row TYPE zdh_content_dev.
    TRY.
        ls_row-storage_id = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error INTO DATA(lx_uuid).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '021' iv_v1 = lx_uuid->get_text( ) ).
    ENDTRY.
    ls_row-content = iv_content.
    ls_row-mime = iv_mime.
    INSERT zdh_content_dev FROM @ls_row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '021' iv_v1 = 'INSERT ZDH_CONTENT_DEV' ).
    ENDIF.
    rv_storage_id = ls_row-storage_id.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    SELECT SINGLE content FROM zdh_content_dev WHERE storage_id = @iv_storage_id INTO @rv_content.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '021' iv_v1 = iv_storage_id ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    DELETE FROM zdh_content_dev WHERE storage_id = @iv_storage_id.
  ENDMETHOD.

ENDCLASS.
