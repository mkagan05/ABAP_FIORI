"! Kayıtlı arama (M7d Ruling 4): sahibi oturum kullanıcısı; adsız ya da uzun ölçüt reddedilir; başkasınınki silinmez.
CLASS ltcl_saved_search DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_other TYPE zdh_uuid VALUE '000000000000000000000000000000B1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create_sets_owner FOR TESTING.
    METHODS empty_name_168 FOR TESTING.
    METHODS long_criteria_011 FOR TESTING.
    METHODS delete_other_040 FOR TESTING.
ENDCLASS.

CLASS ltcl_saved_search IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_SAVED_SRCH' ) ( 'ZR_DH_SAVEDSEARCH' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_rows TYPE STANDARD TABLE OF zdh_saved_srch WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_rows = VALUE #( ( srch_id = c_other uname = 'OTHER' name = 'Paylaşılan' shared = abap_true criteria = `{}` ) ).
    go_env->insert_test_data( lt_rows ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD create_sets_owner.
    MODIFY ENTITIES OF zr_dh_savedsearch ENTITY SavedSearch
      CREATE FIELDS ( Name Criteria Shared )
      WITH VALUE #( ( %cid = 'S' Name = 'Bu ay faturalar' Criteria = `{"q":"fatura"}` Shared = abap_true ) )
      MAPPED DATA(ls_mapped).
    DATA(lv_id) = ls_mapped-savedsearch[ 1 ]-SrchId.
    COMMIT ENTITIES RESPONSE OF zr_dh_savedsearch FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE uname, shared FROM zdh_saved_srch WHERE srch_id = @lv_id
      INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-uname exp = sy-uname ).
    cl_abap_unit_assert=>assert_true( ls_row-shared ).
  ENDMETHOD.

  METHOD empty_name_168.
    MODIFY ENTITIES OF zr_dh_savedsearch ENTITY SavedSearch
      CREATE FIELDS ( Name Criteria ) WITH VALUE #( ( %cid = 'S' Name = ' ' Criteria = `{}` ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_savedsearch FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-savedsearch ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-savedsearch[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '168' ).
  ENDMETHOD.

  METHOD long_criteria_011.
    DATA(lv_long) = repeat( val = `x` occ = 4001 ).
    MODIFY ENTITIES OF zr_dh_savedsearch ENTITY SavedSearch
      CREATE FIELDS ( Name Criteria ) WITH VALUE #( ( %cid = 'S' Name = 'Uzun' Criteria = lv_long ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_savedsearch FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-savedsearch ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-savedsearch[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '011' ).
  ENDMETHOD.

  METHOD delete_other_040.
    MODIFY ENTITIES OF zr_dh_savedsearch ENTITY SavedSearch
      DELETE FROM VALUE #( ( SrchId = c_other ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-savedsearch ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-savedsearch[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '040' ).
  ENDMETHOD.
ENDCLASS.
