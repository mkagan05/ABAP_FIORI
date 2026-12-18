*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_wffunc DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR WfFunc RESULT result.
    METHODS set_changed FOR DETERMINE ON MODIFY
      IMPORTING keys FOR WfFunc~setChanged.
    METHODS validate_name FOR VALIDATE ON SAVE
      IMPORTING keys FOR WfFunc~validateName.
ENDCLASS.

CLASS lhc_wffunc IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-wffunc.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD set_changed.
    " Son değiştiren ve zamanı (salt okunur alanlar).
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_wffunc IN LOCAL MODE
      ENTITY WfFunc UPDATE FIELDS ( ChangedBy ChangedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky ChangedBy = sy-uname ChangedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_name.
    " Sistemde olmayan, küçük harfli ya da boşluklu fonksiyon adı listeye girmez (184).
    READ ENTITIES OF zr_dh_wffunc IN LOCAL MODE
      ENTITY WfFunc FIELDS ( FuncName ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF ls_row-FuncName <> to_upper( condense( ls_row-FuncName ) ) OR zcl_dh_wf_iface=>func_exists( ls_row-FuncName ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-wffunc.
        APPEND VALUE #( %tky              = ls_row-%tky
                        %msg              = zcx_dh=>create( iv_msgno = '184' iv_v1 = ls_row-FuncName )
                        %element-FuncName = if_abap_behv=>mk-on ) TO reported-wffunc.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_wffunc DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_wffunc IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    DATA lv_fields TYPE string.
    LOOP AT create-wffunc INTO DATA(ls_new_wffunc).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |WfFunc { ls_new_wffunc-FuncName }| ).
    ENDLOOP.
    LOOP AT update-wffunc INTO DATA(ls_upd_wffunc).
      CLEAR lv_fields.
      IF ls_upd_wffunc-%control-Active = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Active`.
      ENDIF.
      IF ls_upd_wffunc-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      IF ls_upd_wffunc-%control-ChangedBy = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ChangedBy`.
      ENDIF.
      IF ls_upd_wffunc-%control-ChangedAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ChangedAt`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |WfFunc { ls_upd_wffunc-FuncName }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-wffunc INTO DATA(ls_del_wffunc).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |WfFunc { ls_del_wffunc-FuncName }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
