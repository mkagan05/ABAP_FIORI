CLASS lhc_notification DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Notification RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Notification RESULT result.
    METHODS mark_read FOR MODIFY
      IMPORTING keys FOR ACTION Notification~markRead RESULT result.
    METHODS mark_all_read FOR MODIFY
      IMPORTING keys FOR ACTION Notification~markAllRead.
ENDCLASS.

CLASS lhc_notification IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Herkes kendi bildirimini işaretler; başkasınınki örnek yetkisinde reddedilir.
    IF requested_authorizations-%action-markAllRead = if_abap_behv=>mk-on.
      result-%action-markAllRead = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_notification IN LOCAL MODE
      ENTITY Notification FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky             = ls_row-%tky
                      %action-markRead = COND #( WHEN requested_authorizations-%action-markRead = if_abap_behv=>mk-on
                                                 THEN lv_auth ) ) TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-notification.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD mark_read.
    MODIFY ENTITIES OF zr_dh_notification IN LOCAL MODE
      ENTITY Notification UPDATE FIELDS ( IsRead )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky IsRead = abap_true ) ).
    READ ENTITIES OF zr_dh_notification IN LOCAL MODE
      ENTITY Notification ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD mark_all_read.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.
    SELECT notif_id FROM zdh_notif WHERE uname = @sy-uname AND is_read = @abap_false INTO TABLE @DATA(lt_ids).
    IF lt_ids IS INITIAL.
      RETURN.
    ENDIF.
    MODIFY ENTITIES OF zr_dh_notification IN LOCAL MODE
      ENTITY Notification UPDATE FIELDS ( IsRead )
      WITH VALUE #( FOR id IN lt_ids ( NotifId = id-notif_id IsRead = abap_true ) ).
  ENDMETHOD.
ENDCLASS.
