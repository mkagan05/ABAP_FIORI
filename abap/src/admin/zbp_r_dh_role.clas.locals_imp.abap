*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_role DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Role RESULT result.
    METHODS copy FOR MODIFY
      IMPORTING keys FOR ACTION Role~copy.
    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE Role.
ENDCLASS.

CLASS lhc_role IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-role.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-copy = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD copy.
    " Rolün kopyası: kod <kod>_COPY, izinler, metinler, uygulama izinleri ve alan kuralları birlikte.
    LOOP AT keys INTO DATA(ls_key).
      READ ENTITIES OF zr_dh_role IN LOCAL MODE
        ENTITY Role ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_role)
        ENTITY Role BY \_RolePerm ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_perm)
        ENTITY Role BY \_RoleTx ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_tx)
        ENTITY Role BY \_RoleApp ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_app)
        ENTITY Role BY \_FieldRule ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_rule).
      IF lt_role IS INITIAL.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-role.
        CONTINUE.
      ENDIF.
      DATA(lv_draft) = ls_key-%param-%is_draft.
      DATA(lv_code) = |{ substring( val = condense( CONV string( lt_role[ 1 ]-Code ) ) len = nmin( val1 = 15
                         val2 = strlen( condense( CONV string( lt_role[ 1 ]-Code ) ) ) ) ) }_COPY|.
      MODIFY ENTITIES OF zr_dh_role IN LOCAL MODE
        ENTITY Role CREATE FIELDS ( Code ) WITH VALUE #( ( %cid = ls_key-%cid %is_draft = lv_draft Code = lv_code ) )
        ENTITY Role CREATE BY \_RolePerm FIELDS ( Doctype Action ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR p IN lt_perm INDEX INTO i
                               ( %cid = |P{ i }| %is_draft = lv_draft Doctype = p-Doctype Action = p-Action ) ) ) )
        ENTITY Role CREATE BY \_RoleTx FIELDS ( Lang Text Descr ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR t IN lt_tx INDEX INTO j
                               ( %cid = |T{ j }| %is_draft = lv_draft Lang = t-Lang Text = t-Text Descr = t-Descr ) ) ) )
        ENTITY Role CREATE BY \_RoleApp FIELDS ( Area Code Value ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR a IN lt_app INDEX INTO k
                               ( %cid = |A{ k }| %is_draft = lv_draft Area = a-Area Code = a-Code Value = a-Value ) ) ) )
        ENTITY Role CREATE BY \_FieldRule FIELDS ( Doctype Fieldname RuleCode ) WITH VALUE #( ( %cid_ref = ls_key-%cid
            %is_draft = lv_draft
            %target = VALUE #( FOR r IN lt_rule INDEX INTO m
                               ( %cid = |F{ m }| %is_draft = lv_draft Doctype = r-Doctype Fieldname = r-Fieldname
                                 RuleCode = r-RuleCode ) ) ) )
        MAPPED DATA(ls_mapped)
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported).
      APPEND LINES OF ls_mapped-role TO mapped-role.
      APPEND LINES OF ls_failed-role TO failed-role.
      APPEND LINES OF ls_reported-role TO reported-role.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_delete.
    " Başka kayıtların gösterdiği ana veri silinmez (177): silinirse o kayıtlar boşa düşer.
    DATA lv_used TYPE abap_bool.
    LOOP AT keys INTO DATA(ls_key) WHERE %is_draft = if_abap_behv=>mk-off.
      lv_used = abap_false.
      SELECT SINGLE role_id FROM zdh_user_role WHERE role_id = @ls_key-RoleId INTO @DATA(lv_1).
      IF sy-subrc = 0 AND lv_1 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      IF lv_used = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-role.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '177' ) ) TO reported-role.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_role DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_role
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_roleperm
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_roletx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_roleapp
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_fieldrule
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
ENDCLASS.

CLASS lsc_role IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_role( create = create update = update delete = delete ).
    audit_roleperm( create = create update = update delete = delete ).
    audit_roletx( create = create update = update delete = delete ).
    audit_roleapp( create = create update = update delete = delete ).
    audit_fieldrule( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_role.
    DATA lv_fields TYPE string.
    LOOP AT create-role INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |Role { ls_new-RoleId }| ).
    ENDLOOP.
    LOOP AT update-role INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |Role { ls_upd-RoleId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-role INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |Role { ls_del-RoleId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_roleperm.
    DATA lv_fields TYPE string.
    LOOP AT create-roleperm INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |RolePerm { ls_new-RoleId }/{ ls_new-Doctype }/{ ls_new-Action }| ).
    ENDLOOP.
    LOOP AT update-roleperm INTO DATA(ls_upd).
      CLEAR lv_fields.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |RolePerm { ls_upd-RoleId }/{ ls_upd-Doctype }/{ ls_upd-Action }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-roleperm INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |RolePerm { ls_del-RoleId }/{ ls_del-Doctype }/{ ls_del-Action }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_roletx.
    DATA lv_fields TYPE string.
    LOOP AT create-roletx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |RoleTx { ls_new-RoleId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-roletx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      IF ls_upd-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |RoleTx { ls_upd-RoleId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-roletx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |RoleTx { ls_del-RoleId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_roleapp.
    DATA lv_fields TYPE string.
    LOOP AT create-roleapp INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |RoleApp { ls_new-RoleId }/{ ls_new-Area }/{ ls_new-Code }| ).
    ENDLOOP.
    LOOP AT update-roleapp INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Value = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Value`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |RoleApp { ls_upd-RoleId }/{ ls_upd-Area }/{ ls_upd-Code }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-roleapp INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |RoleApp { ls_del-RoleId }/{ ls_del-Area }/{ ls_del-Code }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_fieldrule.
    DATA lv_fields TYPE string.
    LOOP AT create-fieldrule INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |FieldRule { ls_new-RoleId }/{ ls_new-Doctype }/{ ls_new-Fieldname }| ).
    ENDLOOP.
    LOOP AT update-fieldrule INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-RuleCode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` RuleCode`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |FieldRule { ls_upd-RoleId }/{ ls_upd-Doctype }/{ ls_upd-Fieldname }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-fieldrule INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |FieldRule { ls_del-RoleId }/{ ls_del-Doctype }/{ ls_del-Fieldname }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
