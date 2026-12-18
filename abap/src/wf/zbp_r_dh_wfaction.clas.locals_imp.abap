*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_wfaction DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR WfAction RESULT result.
    METHODS set_changed FOR DETERMINE ON MODIFY
      IMPORTING keys FOR WfAction~setChanged.
    METHODS validate_name FOR VALIDATE ON SAVE
      IMPORTING keys FOR WfAction~validateName.
ENDCLASS.

CLASS lhc_wfaction IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-wfaction.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD set_changed.
    " Son değiştiren ve zamanı (salt okunur alanlar).
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_wfaction IN LOCAL MODE
      ENTITY WfAction UPDATE FIELDS ( ChangedBy ChangedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky ChangedBy = sy-uname ChangedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_name.
    " ZIF_DH_WF_ACTION uygulamayan ya da örneklenemeyen sınıf listeye girmez (185).
    READ ENTITIES OF zr_dh_wfaction IN LOCAL MODE
      ENTITY WfAction FIELDS ( ClassName ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF ls_row-ClassName <> to_upper( condense( ls_row-ClassName ) ) OR zcl_dh_wf_iface=>implements_action( ls_row-ClassName ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-wfaction.
        APPEND VALUE #( %tky              = ls_row-%tky
                        %msg              = zcx_dh=>create( iv_msgno = '185' iv_v1 = ls_row-ClassName )
                        %element-ClassName = if_abap_behv=>mk-on ) TO reported-wfaction.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_wfaction DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_wfaction IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    DATA lv_fields TYPE string.
    LOOP AT create-wfaction INTO DATA(ls_new_wfaction).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |WfAction { ls_new_wfaction-ClassName }| ).
    ENDLOOP.
    LOOP AT update-wfaction INTO DATA(ls_upd_wfaction).
      CLEAR lv_fields.
      IF ls_upd_wfaction-%control-Active = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Active`.
      ENDIF.
      IF ls_upd_wfaction-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      IF ls_upd_wfaction-%control-ChangedBy = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ChangedBy`.
      ENDIF.
      IF ls_upd_wfaction-%control-ChangedAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ChangedAt`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |WfAction { ls_upd_wfaction-ClassName }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-wfaction INTO DATA(ls_del_wfaction).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |WfAction { ls_del_wfaction-ClassName }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
