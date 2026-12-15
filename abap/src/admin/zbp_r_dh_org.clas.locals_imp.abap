*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_org DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Org RESULT result.
    METHODS validate_parent FOR VALIDATE ON SAVE
      IMPORTING keys FOR Org~validateParent.
    METHODS sync_from_om FOR MODIFY
      IMPORTING keys FOR ACTION Org~syncFromOm RESULT result.
    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE Org.
ENDCLASS.

CLASS lhc_org IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-org.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-syncFromOm = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD sync_from_om.
    " SAP OM eşitlemesi isteğe bağlı kurulur (ZCL_DH_ORG_SYNC, kurulum §16); yoksa 155.
    DATA lv_count TYPE i.
    LOOP AT keys INTO DATA(ls_key).
      cl_abap_typedescr=>describe_by_name( EXPORTING p_name = 'ZCL_DH_ORG_SYNC' EXCEPTIONS type_not_found = 1 OTHERS = 2 ).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-org.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '155' ) ) TO reported-org.
        CONTINUE.
      ENDIF.
      TRY.
          CALL METHOD ('ZCL_DH_ORG_SYNC')=>('RUN') RECEIVING rv = lv_count.
        CATCH cx_sy_dyn_call_error.
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-org.
          APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '155' ) ) TO reported-org.
          CONTINUE.
      ENDTRY.
      APPEND VALUE #( %cid = ls_key-%cid %param-ItemCount = lv_count ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_parent.
    DATA lt_seen TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA lv_cursor TYPE zdh_uuid.

    READ ENTITIES OF zr_dh_org IN LOCAL MODE
      ENTITY Org FIELDS ( ParentId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_orgs).

    LOOP AT lt_orgs INTO DATA(ls_org) WHERE ParentId IS NOT INITIAL.
      CLEAR lt_seen.
      lv_cursor = ls_org-ParentId.
      WHILE lv_cursor IS NOT INITIAL.
        IF lv_cursor = ls_org-OrgId.
          APPEND VALUE #( %tky = ls_org-%tky ) TO failed-org.
          APPEND VALUE #( %tky              = ls_org-%tky
                          %msg              = zcx_dh=>create( iv_msgno = '042' iv_v1 = ls_org-OrgId )
                          %element-ParentId = if_abap_behv=>mk-on ) TO reported-org.
          EXIT.
        ENDIF.
        INSERT lv_cursor INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
        SELECT SINGLE parent_id FROM zdh_org WHERE org_id = @lv_cursor INTO @lv_cursor.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
      ENDWHILE.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_delete.
    " Başka kayıtların gösterdiği ana veri silinmez (177): silinirse o kayıtlar boşa düşer.
    DATA lv_used TYPE abap_bool.
    LOOP AT keys INTO DATA(ls_key) WHERE %is_draft = if_abap_behv=>mk-off.
      lv_used = abap_false.
      SELECT SINGLE parent_id FROM zdh_org WHERE parent_id = @ls_key-OrgId INTO @DATA(lv_1).
      IF sy-subrc = 0 AND lv_1 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      SELECT SINGLE org_id FROM zdh_user WHERE org_id = @ls_key-OrgId INTO @DATA(lv_2).
      IF sy-subrc = 0 AND lv_2 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      SELECT SINGLE org_id FROM zdh_user_role WHERE org_id = @ls_key-OrgId INTO @DATA(lv_3).
      IF sy-subrc = 0 AND lv_3 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      SELECT SINGLE org_id FROM zdh_doc WHERE org_id = @ls_key-OrgId INTO @DATA(lv_4).
      IF sy-subrc = 0 AND lv_4 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      IF lv_used = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-org.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '177' ) ) TO reported-org.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_org DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS save_org
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Org
                update TYPE REQUEST FOR CHANGE ZR_DH_Org
                delete TYPE REQUEST FOR DELETE ZR_DH_Org.
    METHODS save_orgtx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Org
                update TYPE REQUEST FOR CHANGE ZR_DH_Org
                delete TYPE REQUEST FOR DELETE ZR_DH_Org.
ENDCLASS.

CLASS lsc_org IMPLEMENTATION.

  METHOD save_modified.
    " Unmanaged save: tablolar burada yazılır, ardından türetilmiş tablolar yeniden hesaplanır.
    save_org( create = create update = update delete = delete ).
    save_orgtx( create = create update = update delete = delete ).
    TRY.
        zcl_dh_org_flatten=>rebuild( ).
      CATCH zcx_dh.
        " Döngü kaydetmeden önce validateParent ile engellenir; buraya gelinmez.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD save_org.
    DATA lv_fields TYPE string.
    LOOP AT create-org INTO DATA(ls_new).
      INSERT zdh_org FROM @( VALUE zdh_org( org_id = ls_new-OrgId parent_id = ls_new-ParentId code = ls_new-Code kind = ls_new-Kind manager = ls_new-Manager cost_center = ls_new-CostCenter comp_code = ls_new-CompCode local_last_changed = ls_new-LocalLastChanged last_changed = ls_new-LastChanged ) ).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-OrgId
                         iv_action   = 'CREATE' iv_detail = |Org { ls_new-OrgId }| ).
    ENDLOOP.
    LOOP AT update-org INTO DATA(ls_upd).
      SELECT SINGLE * FROM zdh_org WHERE org_id = @ls_upd-OrgId INTO @DATA(ls_row).
      IF ls_upd-%control-ParentId = if_abap_behv=>mk-on.
        ls_row-parent_id = ls_upd-ParentId.
      ENDIF.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        ls_row-code = ls_upd-Code.
      ENDIF.
      IF ls_upd-%control-Kind = if_abap_behv=>mk-on.
        ls_row-kind = ls_upd-Kind.
      ENDIF.
      IF ls_upd-%control-Manager = if_abap_behv=>mk-on.
        ls_row-manager = ls_upd-Manager.
      ENDIF.
      IF ls_upd-%control-CostCenter = if_abap_behv=>mk-on.
        ls_row-cost_center = ls_upd-CostCenter.
      ENDIF.
      IF ls_upd-%control-CompCode = if_abap_behv=>mk-on.
        ls_row-comp_code = ls_upd-CompCode.
      ENDIF.
      IF ls_upd-%control-LocalLastChanged = if_abap_behv=>mk-on.
        ls_row-local_last_changed = ls_upd-LocalLastChanged.
      ENDIF.
      IF ls_upd-%control-LastChanged = if_abap_behv=>mk-on.
        ls_row-last_changed = ls_upd-LastChanged.
      ENDIF.
      UPDATE zdh_org FROM @ls_row.
      CLEAR lv_fields.
      IF ls_upd-%control-ParentId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ParentId`.
      ENDIF.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      IF ls_upd-%control-Kind = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Kind`.
      ENDIF.
      IF ls_upd-%control-Manager = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Manager`.
      ENDIF.
      IF ls_upd-%control-CostCenter = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` CostCenter`.
      ENDIF.
      IF ls_upd-%control-CompCode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` CompCode`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-OrgId
                         iv_action   = 'UPDATE' iv_detail = |Org { ls_upd-OrgId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-org INTO DATA(ls_del).
      DELETE FROM zdh_org WHERE org_id = @ls_del-OrgId.
      DELETE FROM zdh_orgt WHERE org_id = @ls_del-OrgId.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-OrgId
                         iv_action   = 'DELETE' iv_detail = |Org { ls_del-OrgId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD save_orgtx.
    DATA lv_fields TYPE string.
    LOOP AT create-orgtx INTO DATA(ls_new).
      INSERT zdh_orgt FROM @( VALUE zdh_orgt( org_id = ls_new-OrgId lang = ls_new-Lang text = ls_new-Text ) ).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-OrgId
                         iv_action   = 'CREATE' iv_detail = |OrgTx { ls_new-OrgId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-orgtx INTO DATA(ls_upd).
      SELECT SINGLE * FROM zdh_orgt WHERE org_id = @ls_upd-OrgId AND lang = @ls_upd-Lang INTO @DATA(ls_row).
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        ls_row-text = ls_upd-Text.
      ENDIF.
      UPDATE zdh_orgt FROM @ls_row.
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-OrgId
                         iv_action   = 'UPDATE' iv_detail = |OrgTx { ls_upd-OrgId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-orgtx INTO DATA(ls_del).
      DELETE FROM zdh_orgt WHERE org_id = @ls_del-OrgId AND lang = @ls_del-Lang.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-OrgId
                         iv_action   = 'DELETE' iv_detail = |OrgTx { ls_del-OrgId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
