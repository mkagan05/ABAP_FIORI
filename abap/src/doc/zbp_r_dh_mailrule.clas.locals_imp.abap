*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_mailrule DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR MailRule RESULT result.
    METHODS validate_rule FOR VALIDATE ON SAVE
      IMPORTING keys FOR MailRule~validateRule.
ENDCLASS.

CLASS lhc_mailrule IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-mailrule.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_rule.
    " Adres ve belge türü zorunlu (168); adres eşlemesi büyük/küçük harf duyarsızdır (ZCL_DH_MAIL_STORE).
    READ ENTITIES OF zr_dh_mailrule IN LOCAL MODE
      ENTITY MailRule FIELDS ( Address Doctype ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_rule).
    LOOP AT lt_rule INTO DATA(ls_rule).
      DATA(lv_field) = COND string( WHEN ls_rule-Address IS INITIAL THEN `Address`
                                    WHEN ls_rule-Doctype IS INITIAL THEN `Doctype` ).
      IF lv_field IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_rule-%tky ) TO failed-mailrule.
        APPEND VALUE #( %tky = ls_rule-%tky %msg = zcx_dh=>create( iv_msgno = '168' iv_v1 = lv_field ) )
          TO reported-mailrule.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_mailrule DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_mailrule
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_MailRule
                update TYPE REQUEST FOR CHANGE ZR_DH_MailRule
                delete TYPE REQUEST FOR DELETE ZR_DH_MailRule.
ENDCLASS.

CLASS lsc_mailrule IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_mailrule( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_mailrule.
    DATA lv_fields TYPE string.
    LOOP AT create-mailrule INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RuleId
                         iv_action   = 'CREATE' iv_detail = |MailRule { ls_new-RuleId }| ).
    ENDLOOP.
    LOOP AT update-mailrule INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Address = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Address`.
      ENDIF.
      IF ls_upd-%control-Doctype = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Doctype`.
      ENDIF.
      IF ls_upd-%control-OrgId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` OrgId`.
      ENDIF.
      IF ls_upd-%control-FolderId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` FolderId`.
      ENDIF.
      IF ls_upd-%control-Active = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Active`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RuleId
                         iv_action   = 'UPDATE' iv_detail = |MailRule { ls_upd-RuleId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-mailrule INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RuleId
                         iv_action   = 'DELETE' iv_detail = |MailRule { ls_del-RuleId }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
