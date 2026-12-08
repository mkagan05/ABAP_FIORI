*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py)

CLASS lhc_repo DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Repo RESULT result.
    METHODS validate_storage FOR VALIDATE ON SAVE
      IMPORTING keys FOR Repo~validateStorage.
ENDCLASS.

CLASS lhc_repo IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE abp_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-repo.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_storage.
    " Üretim istemcisinde veritabanı saklama seçilemez (022).
    IF zcl_dh_config=>get_instance( )->is_production( ) = abap_false.
      RETURN.
    ENDIF.
    READ ENTITIES OF zr_dh_repo IN LOCAL MODE
      ENTITY Repo FIELDS ( StorageKind ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_repos).
    LOOP AT lt_repos INTO DATA(ls_repo) WHERE StorageKind = 'DB'.
      APPEND VALUE #( %tky = ls_repo-%tky ) TO failed-repo.
      APPEND VALUE #( %tky                 = ls_repo-%tky
                      %msg                 = zcx_dh=>create( iv_msgno = '022' )
                      %element-StorageKind = if_abap_behv=>mk-on ) TO reported-repo.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
