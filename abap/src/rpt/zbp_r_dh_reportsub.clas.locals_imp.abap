*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py)

CLASS lhc_reportsub DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ReportSub RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR ReportSub~validateOwner.
ENDCLASS.

CLASS lhc_reportsub IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE abp_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi satırını yazabilir.
    READ ENTITIES OF zr_dh_reportsub IN LOCAL MODE
      ENTITY ReportSub FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-reportsub.
      APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-reportsub.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
