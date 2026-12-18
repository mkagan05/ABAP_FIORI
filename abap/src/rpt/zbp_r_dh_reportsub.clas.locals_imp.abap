*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_reportsub DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ReportSub RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR ReportSub~validateOwner.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ReportSub RESULT result.
    METHODS set_owner FOR DETERMINE ON MODIFY
      IMPORTING keys FOR ReportSub~setOwner.
ENDCLASS.

CLASS lhc_reportsub IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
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

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_reportsub IN LOCAL MODE
      ENTITY ReportSub FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-reportsub.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_owner.
    MODIFY ENTITIES OF zr_dh_reportsub IN LOCAL MODE
      ENTITY ReportSub UPDATE FIELDS ( Uname )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky Uname = sy-uname ) ).
  ENDMETHOD.

ENDCLASS.
