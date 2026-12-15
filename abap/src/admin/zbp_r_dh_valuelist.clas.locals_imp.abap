*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_valuelist DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ValueList RESULT result.
    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE ValueList.
ENDCLASS.

CLASS lhc_valuelist IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-valuelist.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.


  METHOD precheck_delete.
    " Başka kayıtların gösterdiği ana veri silinmez (177): silinirse o kayıtlar boşa düşer.
    DATA lv_used TYPE abap_bool.
    LOOP AT keys INTO DATA(ls_key) WHERE %is_draft = if_abap_behv=>mk-off.
      lv_used = abap_false.
      SELECT SINGLE vlist FROM zdh_dtfld WHERE vlist = @ls_key-Vlist INTO @DATA(lv_1).
      IF sy-subrc = 0 AND lv_1 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      IF lv_used = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-valuelist.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '177' ) ) TO reported-valuelist.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_valuelist DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_valuelist IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    DATA lv_fields TYPE string.
    LOOP AT create-valuelist INTO DATA(ls_new_valuelist).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |ValueList { ls_new_valuelist-Vlist }| ).
    ENDLOOP.
    LOOP AT update-valuelist INTO DATA(ls_upd_valuelist).
      CLEAR lv_fields.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |ValueList { ls_upd_valuelist-Vlist }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-valuelist INTO DATA(ls_del_valuelist).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |ValueList { ls_del_valuelist-Vlist }| ).
    ENDLOOP.
    LOOP AT create-valuelistvalue INTO DATA(ls_new_valuelistvalue).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |ValueListValue { ls_new_valuelistvalue-Vlist }/{ ls_new_valuelistvalue-ValCode }| ).
    ENDLOOP.
    LOOP AT update-valuelistvalue INTO DATA(ls_upd_valuelistvalue).
      CLEAR lv_fields.
      IF ls_upd_valuelistvalue-%control-Seq = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Seq`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |ValueListValue { ls_upd_valuelistvalue-Vlist }/{ ls_upd_valuelistvalue-ValCode }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-valuelistvalue INTO DATA(ls_del_valuelistvalue).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |ValueListValue { ls_del_valuelistvalue-Vlist }/{ ls_del_valuelistvalue-ValCode }| ).
    ENDLOOP.
    LOOP AT create-valuelisttx INTO DATA(ls_new_valuelisttx).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |ValueListTx { ls_new_valuelisttx-Vlist }/{ ls_new_valuelisttx-ValCode }/{ ls_new_valuelisttx-Lang }| ).
    ENDLOOP.
    LOOP AT update-valuelisttx INTO DATA(ls_upd_valuelisttx).
      CLEAR lv_fields.
      IF ls_upd_valuelisttx-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |ValueListTx { ls_upd_valuelisttx-Vlist }/{ ls_upd_valuelisttx-ValCode }/{ ls_upd_valuelisttx-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-valuelisttx INTO DATA(ls_del_valuelisttx).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |ValueListTx { ls_del_valuelisttx-Vlist }/{ ls_del_valuelisttx-ValCode }/{ ls_del_valuelisttx-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
