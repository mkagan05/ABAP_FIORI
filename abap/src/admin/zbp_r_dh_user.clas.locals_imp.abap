*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_user DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR User RESULT result.
    "! LOCK yöntem adı kilit işleyicisine ayrılmış (FOR LOCK): lock_user.
    METHODS lock_user FOR MODIFY
      IMPORTING keys FOR ACTION User~lock RESULT result.
    METHODS unlock FOR MODIFY
      IMPORTING keys FOR ACTION User~unlock RESULT result.
    METHODS sync_from_sap FOR MODIFY
      IMPORTING keys FOR ACTION User~syncFromSap RESULT result.
ENDCLASS.

CLASS lhc_user IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-user.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-lock = lv_auth.
    result-%action-unlock = lv_auth.
    result-%action-syncFromSap = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD lock_user.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User BY \_UserLock ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_locks).
    LOOP AT keys INTO DATA(ls_key).
      IF condense( ls_key-%param-Reason ) = ''.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-user.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '156' ) ) TO reported-user.
        CONTINUE.
      ENDIF.
      " Zaten kilitliyse yalnız gerekçe güncellenir.
      IF line_exists( lt_locks[ Uname = ls_key-Uname ] ).
        MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
          ENTITY UserLock UPDATE FIELDS ( Reason LockedBy LockedAt )
          WITH VALUE #( ( %tky = lt_locks[ Uname = ls_key-Uname ]-%tky
                          Reason = ls_key-%param-Reason LockedBy = sy-uname LockedAt = lv_now ) ).
      ELSE.
        MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
          ENTITY User CREATE BY \_UserLock FIELDS ( Reason LockedBy LockedAt )
          WITH VALUE #( ( %tky = ls_key-%tky
                          %target = VALUE #( ( %cid = |L{ sy-tabix }| %is_draft = ls_key-%is_draft
                                               Reason = ls_key-%param-Reason LockedBy = sy-uname LockedAt = lv_now ) ) ) ).
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_users).
    result = VALUE #( FOR u IN lt_users ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.

  METHOD unlock.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User BY \_UserLock FIELDS ( Uname ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_locks).
    IF lt_locks IS NOT INITIAL.
      MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
        ENTITY UserLock DELETE FROM VALUE #( FOR l IN lt_locks ( %tky = l-%tky ) ).
    ENDIF.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_users).
    result = VALUE #( FOR u IN lt_users ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.

  METHOD sync_from_sap.
    " Etkin diyalog kullanıcılarından (USR02 USTYP A, UFLAG 0) kişi kaydı olmayanlar eklenir.
    SELECT l~bname FROM usr02 AS l
      WHERE l~ustyp = 'A' AND l~uflag = 0
        AND NOT EXISTS ( SELECT uname FROM zdh_user WHERE uname = l~bname )
      ORDER BY l~bname
      INTO TABLE @DATA(lt_new).
    IF lt_new IS NOT INITIAL.
      MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
        ENTITY User CREATE FIELDS ( Uname )
        WITH VALUE #( FOR n IN lt_new INDEX INTO i ( %cid = |U{ i }| %is_draft = if_abap_behv=>mk-off Uname = n-bname ) )
        FAILED DATA(ls_failed).
    ENDIF.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %cid = ls_key-%cid %param-ItemCount = lines( lt_new ) - lines( ls_failed-user ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_user DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_user
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_User
                update TYPE REQUEST FOR CHANGE ZR_DH_User
                delete TYPE REQUEST FOR DELETE ZR_DH_User.
    METHODS audit_userlock
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_User
                update TYPE REQUEST FOR CHANGE ZR_DH_User
                delete TYPE REQUEST FOR DELETE ZR_DH_User.
ENDCLASS.

CLASS lsc_user IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_user( create = create update = update delete = delete ).
    audit_userlock( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_user.
    DATA lv_fields TYPE string.
    LOOP AT create-user INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |User { ls_new-Uname }| ).
    ENDLOOP.
    LOOP AT update-user INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-OrgId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` OrgId`.
      ENDIF.
      IF ls_upd-%control-Title = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Title`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |User { ls_upd-Uname }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-user INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |User { ls_del-Uname }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_userlock.
    DATA lv_fields TYPE string.
    LOOP AT create-userlock INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |UserLock { ls_new-Uname }| ).
    ENDLOOP.
    LOOP AT update-userlock INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-LockedBy = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LockedBy`.
      ENDIF.
      IF ls_upd-%control-LockedAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LockedAt`.
      ENDIF.
      IF ls_upd-%control-Reason = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Reason`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |UserLock { ls_upd-Uname }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-userlock INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |UserLock { ls_del-Uname }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
