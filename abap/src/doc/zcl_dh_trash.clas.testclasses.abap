CLASS ltcl_trash DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_d1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_d3 TYPE zdh_uuid VALUE '000000000000000000000000000000D3'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS ts
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS trash_days_left FOR TESTING.
    METHODS trash_days_left_floor_zero FOR TESTING.
    METHODS trash_list_visible_only FOR TESTING.
    METHODS trash_admin_sees_all FOR TESTING.
    METHODS trash_due_notifies_admins FOR TESTING.
    METHODS trash_due_not_repeated FOR TESTING.
    METHODS trash_job_skips_held FOR TESTING.
    METHODS request_purge_notifies_admins FOR TESTING.
ENDCLASS.

CLASS ltcl_trash IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZDH_CONFIG' ) ( 'ZDH_NOTIF' ) ( 'ZDH_AUDIT' ) ( 'ZDH_USER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD ts.
    CONVERT DATE iv_date TIME '100000' INTO TIME STAMP DATA(lv_ts) TIME ZONE 'UTC'.
    rv = lv_ts.
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    go_env->clear_doubles( ).
    " D1: 5 gün önce çöpe; D2: 40 gün önce (süresi doldu); D3: etkin. ALICE yalnız D1'i görür.
    lt_doc = VALUE #( ( doc_id = c_d1 title = 'Invoice' doctype = 'INVOICE' status = 'T' changed_by = 'ALICE'
                        trashed_at = ts( '20261206' ) )
                      ( doc_id = c_d2 title = 'Old contract' doctype = 'CONTRACT' status = 'T' changed_by = 'BOB'
                        trashed_at = ts( '20261101' ) )
                      ( doc_id = c_d3 title = 'Active' doctype = 'INVOICE' status = 'A' ) ).
    lt_vis = VALUE #( ( docid = c_d1 uname = 'ALICE' ) ( docid = c_d3 uname = 'ALICE' ) ).
    lt_cfg = VALUE #( ( conf_key = 'TRASH_DAYS' conf_value = '30' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_cfg ).
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ( 'ADMIN1' ) ( 'ADMIN2' ) ) iv_inline = abap_true ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ) iv_inline = abap_false ).
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD trash_days_left.
    DATA(lt_rows) = zcl_dh_trash=>list( iv_uname = 'ALICE' iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-days_left exp = 25 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-trashed_by exp = 'ALICE' ).
  ENDMETHOD.

  METHOD trash_days_left_floor_zero.
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(lt_rows) = zcl_dh_trash=>list( iv_uname = 'ADMIN1' iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ doc_id = c_d2 ]-days_left exp = 0 ).
  ENDMETHOD.

  METHOD trash_list_visible_only.
    DATA(lt_rows) = zcl_dh_trash=>list( iv_uname = 'ALICE' iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_rows[ doc_id = c_d2 ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_rows[ doc_id = c_d3 ] ) ) ).
  ENDMETHOD.

  METHOD trash_admin_sees_all.
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(lt_rows) = zcl_dh_trash=>list( iv_uname = 'ADMIN1' iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 2 ).
  ENDMETHOD.

  METHOD trash_due_notifies_admins.
    " D2 01.11'de çöpe, 30 gün: süresi 01.12'de dolar; o gün bildirilir, bağlantı çöp kutusu rotası.
    DATA(lv_count) = zcl_dh_trash=>notify_due( iv_today = '20261201' ).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 1 ).
    SELECT uname, kind, params, link FROM zdh_notif ORDER BY uname INTO TABLE @DATA(lt_notif).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_notif ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-kind exp = 'TRASH_DUE' ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_notif[ 1 ]-params exp = '*Old contract*' ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-link exp = 'trash' ).
  ENDMETHOD.

  METHOD trash_due_not_repeated.
    " Süresi önceki günlerde dolan belge her gün yeniden bildirilmez (final inceleme #5).
    DATA(lv_count) = zcl_dh_trash=>notify_due( iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_equals( act = lv_notif exp = 0 ).
  ENDMETHOD.

  METHOD request_purge_notifies_admins.
    zcl_dh_trash=>request_purge( iv_doc_id = c_d1 iv_user = 'ALICE' ).
    SELECT uname, kind FROM zdh_notif ORDER BY uname INTO TABLE @DATA(lt_notif).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_notif ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 2 ]-uname exp = 'ADMIN2' ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-kind exp = 'PURGE_REQ' ).
    SELECT SINGLE link FROM zdh_notif WHERE kind = 'PURGE_REQ' INTO @DATA(lv_link).
    cl_abap_unit_assert=>assert_equals( act = lv_link exp = 'trash' ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @c_d1 AND action = 'PURGE_REQ' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.
  METHOD trash_job_skips_held.
    " Hukuki kilit altındaki belge (M8 Task 1): süresi dolsa da imha için bildirilmez.
    UPDATE zdh_doc SET hold = @abap_true WHERE doc_id = @c_d2.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_trash=>notify_due( iv_today = '20261201' ) exp = 0 ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_equals( act = lv_notif exp = 0 ).
  ENDMETHOD.
ENDCLASS.
