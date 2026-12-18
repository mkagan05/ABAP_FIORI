"! Bildirim yazma (plan M3 Ruling 8, 15): doğrudan, @bahsetme (yalnız belgeyi gören), takipçiler.
CLASS ltcl_notif DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS writes_row_with_params FOR TESTING.
    METHODS no_self_notification FOR TESTING.
    METHODS no_empty_user FOR TESTING.
    METHODS mention_visible_user_notified FOR TESTING.
    METHODS mention_invisible_user_skipped FOR TESTING.
    METHODS followers_except_actor FOR TESTING.
    METHODS folder_doc_notifies_followers FOR TESTING.
    METHODS rows
      IMPORTING iv_kind   TYPE zdh_notif_kind
      RETURNING VALUE(rt) TYPE string_table.
ENDCLASS.

CLASS ltcl_notif IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_NOTIF' ) ( 'ZDH_DOC' ) ( 'ZDH_FOLLOW' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDERT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_follow TYPE STANDARD TABLE OF zdh_follow WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc title = 'Fatura 4711' doctype = 'ZFI_INV' status = 'A' ) ).
    " BOB ve CAROL belgeyi görür; DAVE görmez.
    lt_vis = VALUE #( ( docid = c_doc uname = 'ALICE' ) ( docid = c_doc uname = 'BOB' ) ( docid = c_doc uname = 'CAROL' ) ).
    lt_follow = VALUE #( obj_kind = 'D' obj_id = c_doc ( uname = 'ALICE' ) ( uname = 'BOB' ) ( uname = 'DAVE' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_follow ).
  ENDMETHOD.

  METHOD rows.
    SELECT uname FROM zdh_notif WHERE kind = @iv_kind ORDER BY uname INTO TABLE @rt.
  ENDMETHOD.

  METHOD writes_row_with_params.
    zcl_dh_notif=>add( iv_user = 'BOB' iv_kind = 'SHARE' it_params = VALUE #( ( `Fatura` ) ( `Aziza` ) )
                       iv_link = `doc/D1` iv_actor = 'ALICE' ).
    SELECT * FROM zdh_notif INTO TABLE @DATA(lt_rows).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-uname exp = 'BOB' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-kind exp = 'SHARE' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-params exp = `["Fatura","Aziza"]` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-link exp = 'doc/D1' ).
    cl_abap_unit_assert=>assert_false( lt_rows[ 1 ]-is_read ).
    cl_abap_unit_assert=>assert_not_initial( lt_rows[ 1 ]-notif_id ).
  ENDMETHOD.

  METHOD no_self_notification.
    zcl_dh_notif=>add( iv_user = 'ALICE' iv_kind = 'SHARE' it_params = VALUE #( ) iv_link = `` iv_actor = 'ALICE' ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.

  METHOD no_empty_user.
    zcl_dh_notif=>add( iv_user = '' iv_kind = 'SHARE' it_params = VALUE #( ) iv_link = `` iv_actor = 'ALICE' ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.

  METHOD mention_visible_user_notified.
    zcl_dh_notif=>mention( iv_doc = c_doc iv_author = 'ALICE' iv_mentions = `bob, CAROL` ).
    cl_abap_unit_assert=>assert_equals( act = rows( 'MENTION' ) exp = VALUE string_table( ( `BOB` ) ( `CAROL` ) ) ).
    SELECT SINGLE params, link FROM zdh_notif WHERE uname = 'BOB' INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-params exp = `["Fatura 4711","ALICE"]` ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-link exp = |doc/{ c_doc }| ).
  ENDMETHOD.

  METHOD mention_invisible_user_skipped.
    zcl_dh_notif=>mention( iv_doc = c_doc iv_author = 'ALICE' iv_mentions = `DAVE,ALICE,BOB,BOB` ).
    " DAVE belgeyi görmez, ALICE kendisi, BOB bir kez.
    cl_abap_unit_assert=>assert_equals( act = rows( 'MENTION' ) exp = VALUE string_table( ( `BOB` ) ) ).
  ENDMETHOD.

  METHOD followers_except_actor.
    zcl_dh_notif=>followers( iv_doc = c_doc iv_kind = 'FOLLOW' it_params = VALUE #( ( `NEWVER` ) ( `Fatura 4711` ) )
                             iv_except = 'ALICE' ).
    " ALICE eylemi yapan, DAVE artık göremiyor.
    cl_abap_unit_assert=>assert_equals( act = rows( 'FOLLOW' ) exp = VALUE string_table( ( `BOB` ) ) ).
  ENDMETHOD.

  METHOD folder_doc_notifies_followers.
    " Klasörü ya da üst klasörünü takip edenler, belgeyi görüyorlarsa bilgilenir (M7d Ruling 11).
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_text TYPE STANDARD TABLE OF zdh_foldert WITH EMPTY KEY.
    DATA lt_follow TYPE STANDARD TABLE OF zdh_follow WITH EMPTY KEY.
    CONSTANTS: c_top TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_sub TYPE zdh_uuid VALUE '000000000000000000000000000000F2'.
    lt_folder = VALUE #( ( folder_id = c_top ) ( folder_id = c_sub parent_id = c_top ) ).
    lt_text = VALUE #( ( folder_id = c_sub lang = zcl_dh_language=>get_user_language( ) text = 'Faturalar' ) ).
    " BOB alt klasörü, CAROL üst klasörü, DAVE (göremez) üst klasörü takip ediyor.
    lt_follow = VALUE #( obj_kind = 'F' ( uname = 'BOB' obj_id = c_sub ) ( uname = 'CAROL' obj_id = c_top )
                                        ( uname = 'DAVE' obj_id = c_top ) ).
    go_env->insert_test_data( lt_folder ).
    go_env->insert_test_data( lt_text ).
    go_env->insert_test_data( lt_follow ).
    zcl_dh_notif=>folder_doc( iv_folder = c_sub iv_doc = c_doc iv_except = 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = rows( 'FOLLOW' ) exp = VALUE string_table( ( `BOB` ) ( `CAROL` ) ) ).
    SELECT SINGLE params FROM zdh_notif WHERE uname = 'BOB' INTO @DATA(lv_params).
    cl_abap_unit_assert=>assert_equals( act = lv_params exp = `["FOLDER","Fatura 4711","Faturalar"]` ).
  ENDMETHOD.
ENDCLASS.
