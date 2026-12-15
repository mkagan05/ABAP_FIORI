*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_server DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Server RESULT result.
    METHODS test FOR MODIFY
      IMPORTING keys FOR ACTION Server~test RESULT result.
    METHODS test_all FOR MODIFY
      IMPORTING keys FOR ACTION Server~testAll RESULT result.
ENDCLASS.

CLASS lhc_server IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-server.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-test = lv_auth.
    result-%action-testAll = lv_auth.
  ENDMETHOD.

  METHOD test.
    " serverInfo yoklaması; durum, süre, sürüm ve disk satıra yazılır (ZCL_DH_SERVER=>check günlüğe de yazar).
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_server\\Server.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server FIELDS ( Version ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_old).
    LOOP AT lt_old INTO DATA(ls_old).
      DATA(ls_res) = zcl_dh_server=>check( ls_old-ServerId ).
      APPEND VALUE #( %tky = ls_old-%tky Status = ls_res-status LastMs = ls_res-ms LastTestAt = lv_now
                      DiskPct = ls_res-disk
                      Version = COND #( WHEN ls_res-version IS NOT INITIAL THEN ls_res-version ELSE ls_old-Version ) )
        TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server UPDATE FIELDS ( Status LastMs LastTestAt DiskPct Version ) WITH lt_update.
    READ ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_res).
    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD test_all.
    " Depolar ekranındaki "Tümünü test et": tüm sunucular; sonuç başarılı / uyarı / hata sayıları.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_server\\Server.
    DATA ls_sum TYPE zcl_dh_server=>ty_sum.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    SELECT server_id, version FROM zdh_server ORDER BY server_id INTO TABLE @DATA(lt_srv).
    LOOP AT lt_srv INTO DATA(ls_srv).
      DATA(ls_res) = zcl_dh_server=>check( ls_srv-server_id ).
      zcl_dh_server=>count( EXPORTING iv_status = ls_res-status CHANGING cs_sum = ls_sum ).
      APPEND VALUE #( %key-ServerId = ls_srv-server_id Status = ls_res-status LastMs = ls_res-ms
                      LastTestAt = lv_now DiskPct = ls_res-disk
                      Version = COND #( WHEN ls_res-version IS NOT INITIAL THEN ls_res-version ELSE ls_srv-version ) )
        TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server UPDATE FIELDS ( Status LastMs LastTestAt DiskPct Version ) WITH lt_update.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %cid = ls_key-%cid %param = VALUE #( Ok = ls_sum-ok Warn = ls_sum-warn Fail = ls_sum-fail ) )
        TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_server DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_server
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Server
                update TYPE REQUEST FOR CHANGE ZR_DH_Server
                delete TYPE REQUEST FOR DELETE ZR_DH_Server.
ENDCLASS.

CLASS lsc_server IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_server( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_server.
    DATA lv_fields TYPE string.
    LOOP AT create-server INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |Server { ls_new-ServerId }| ).
    ENDLOOP.
    LOOP AT update-server INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Host = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Host`.
      ENDIF.
      IF ls_upd-%control-Dest = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Dest`.
      ENDIF.
      IF ls_upd-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      IF ls_upd-%control-Version = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Version`.
      ENDIF.
      IF ls_upd-%control-CertTo = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` CertTo`.
      ENDIF.
      IF ls_upd-%control-DiskPct = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` DiskPct`.
      ENDIF.
      IF ls_upd-%control-Status = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Status`.
      ENDIF.
      IF ls_upd-%control-LastTestAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LastTestAt`.
      ENDIF.
      IF ls_upd-%control-LastMs = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LastMs`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |Server { ls_upd-ServerId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-server INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |Server { ls_del-ServerId }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
