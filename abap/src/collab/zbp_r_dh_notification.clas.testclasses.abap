"! Bildirim (plan M3 Ruling 8): kişi yalnız kendi bildirimini okundu yapar.
CLASS ltcl_notification DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_mine  TYPE zdh_uuid VALUE '0000000000000000000000000000AA01',
               c_other TYPE zdh_uuid VALUE '0000000000000000000000000000AA02'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS notif_mark_read_own_only FOR TESTING.
    METHODS mark_all_read_only_mine FOR TESTING.
ENDCLASS.

CLASS ltcl_notification IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_NOTIF' ) ( 'ZR_DH_NOTIFICATION' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_notif TYPE STANDARD TABLE OF zdh_notif WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_notification WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_notif = VALUE #( kind = 'SHARE' ( notif_id = c_mine uname = sy-uname ) ( notif_id = c_other uname = 'OTHER' ) ).
    lt_rap = VALUE #( kind = 'SHARE' ( notifid = c_mine uname = sy-uname ) ( notifid = c_other uname = 'OTHER' ) ).
    go_env->insert_test_data( lt_notif ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD notif_mark_read_own_only.
    MODIFY ENTITIES OF zr_dh_notification ENTITY Notification
      EXECUTE markRead FROM VALUE #( ( NotifId = c_other ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-notification ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_reported-notification[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '040' ).
    MODIFY ENTITIES OF zr_dh_notification ENTITY Notification
      EXECUTE markRead FROM VALUE #( ( NotifId = c_mine ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_notification FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE is_read FROM zdh_notif WHERE notif_id = @c_mine INTO @DATA(lv_mine).
    SELECT SINGLE is_read FROM zdh_notif WHERE notif_id = @c_other INTO @DATA(lv_other).
    cl_abap_unit_assert=>assert_true( lv_mine ).
    cl_abap_unit_assert=>assert_false( lv_other ).
  ENDMETHOD.

  METHOD mark_all_read_only_mine.
    MODIFY ENTITIES OF zr_dh_notification ENTITY Notification
      EXECUTE markAllRead FROM VALUE #( ( %cid = 'ALL' ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_notification FAILED ls_failed.
    SELECT SINGLE is_read FROM zdh_notif WHERE notif_id = @c_other INTO @DATA(lv_other).
    cl_abap_unit_assert=>assert_false( lv_other ).
    SELECT SINGLE is_read FROM zdh_notif WHERE notif_id = @c_mine INTO @DATA(lv_mine).
    cl_abap_unit_assert=>assert_true( lv_mine ).
  ENDMETHOD.
ENDCLASS.
