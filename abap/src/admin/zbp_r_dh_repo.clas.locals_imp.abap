*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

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

CLASS lsc_repo DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_repo
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Repo
                update TYPE REQUEST FOR CHANGE ZR_DH_Repo
                delete TYPE REQUEST FOR DELETE ZR_DH_Repo.
ENDCLASS.

CLASS lsc_repo IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_repo( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_repo.
    DATA lv_fields TYPE string.
    LOOP AT create-repo INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |Repo { ls_new-RepoId }| ).
    ENDLOOP.
    LOOP AT update-repo INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      IF ls_upd-%control-StorageKind = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` StorageKind`.
      ENDIF.
      IF ls_upd-%control-Active = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Active`.
      ENDIF.
      IF ls_upd-%control-ServerId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ServerId`.
      ENDIF.
      IF ls_upd-%control-SecMode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SecMode`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |Repo { ls_upd-RepoId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-repo INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |Repo { ls_del-RepoId }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
