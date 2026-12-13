*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_cabinettpl DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR CabinetTpl RESULT result.

ENDCLASS.

CLASS lhc_cabinettpl IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-cabinettpl.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.


ENDCLASS.

CLASS lsc_cabinettpl DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_cabinettpl
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
    METHODS audit_cabinetlevel
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
    METHODS audit_cabinettpltx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
ENDCLASS.

CLASS lsc_cabinettpl IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_cabinettpl( create = create update = update delete = delete ).
    audit_cabinetlevel( create = create update = update delete = delete ).
    audit_cabinettpltx( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_cabinettpl.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinettpl INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetTpl { ls_new-TplId }| ).
    ENDLOOP.
    LOOP AT update-cabinettpl INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      IF ls_upd-%control-PublishedAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` PublishedAt`.
      ENDIF.
      IF ls_upd-%control-PublishedBy = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` PublishedBy`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetTpl { ls_upd-TplId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinettpl INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetTpl { ls_del-TplId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_cabinetlevel.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinetlevel INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetLevel { ls_new-TplId }/{ ls_new-Seq }| ).
    ENDLOOP.
    LOOP AT update-cabinetlevel INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-NamePattern = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` NamePattern`.
      ENDIF.
      IF ls_upd-%control-Doctypes = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Doctypes`.
      ENDIF.
      IF ls_upd-%control-LvlName = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LvlName`.
      ENDIF.
      IF ls_upd-%control-Meta = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Meta`.
      ENDIF.
      IF ls_upd-%control-OpenMode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` OpenMode`.
      ENDIF.
      IF ls_upd-%control-Src = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Src`.
      ENDIF.
      IF ls_upd-%control-Inherit = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Inherit`.
      ENDIF.
      IF ls_upd-%control-DynAuth = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` DynAuth`.
      ENDIF.
      IF ls_upd-%control-SapMatch = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SapMatch`.
      ENDIF.
      IF ls_upd-%control-AutoSub = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` AutoSub`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetLevel { ls_upd-TplId }/{ ls_upd-Seq }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinetlevel INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetLevel { ls_del-TplId }/{ ls_del-Seq }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_cabinettpltx.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinettpltx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetTplTx { ls_new-TplId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-cabinettpltx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      IF ls_upd-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetTplTx { ls_upd-TplId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinettpltx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetTplTx { ls_del-TplId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
