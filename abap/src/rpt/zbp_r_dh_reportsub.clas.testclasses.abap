CLASS ltcl_reportsub DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_other_sub TYPE sysuuid_x16 VALUE '000000000000000000000000000000B1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS commit_ok RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS owner_set_on_create FOR TESTING.
    METHODS other_users_sub_not_deleted FOR TESTING.
    METHODS other_users_sub_not_updated FOR TESTING.
ENDCLASS.

CLASS ltcl_reportsub IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_RPT_SUB' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_sub TYPE STANDARD TABLE OF zdh_rpt_sub WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_sub = VALUE #( ( sub_id = c_other_sub uname = 'SOMEONE_ELSE' report = 'VOLUME' weekday = 1 send_hour = 8
                        active = abap_true ) ).
    go_env->insert_test_data( lt_sub ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD commit_ok.
    COMMIT ENTITIES RESPONSE OF zr_dh_reportsub FAILED DATA(ls_failed).
    rv_ok = xsdbool( ls_failed IS INITIAL ).
    IF rv_ok = abap_false.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD owner_set_on_create.
    " Uname istemciden alınmaz; oluşturan kullanıcı yazılır.
    MODIFY ENTITIES OF zr_dh_reportsub ENTITY ReportSub
      CREATE FIELDS ( Report Weekday SendHour Active )
      WITH VALUE #( ( %cid = 'S' Report = 'REPO' Weekday = 1 SendHour = 8 Active = abap_true ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE uname FROM zdh_rpt_sub WHERE report = 'REPO' INTO @DATA(lv_uname).
    cl_abap_unit_assert=>assert_equals( act = lv_uname exp = sy-uname ).
  ENDMETHOD.

  METHOD other_users_sub_not_deleted.
    MODIFY ENTITIES OF zr_dh_reportsub ENTITY ReportSub
      DELETE FROM VALUE #( ( SubId = c_other_sub ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-reportsub ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT SINGLE @abap_true FROM zdh_rpt_sub WHERE sub_id = @c_other_sub INTO @DATA(lv_exists).
    cl_abap_unit_assert=>assert_true( lv_exists ).
  ENDMETHOD.

  METHOD other_users_sub_not_updated.
    MODIFY ENTITIES OF zr_dh_reportsub ENTITY ReportSub
      UPDATE FIELDS ( SendHour ) WITH VALUE #( ( SubId = c_other_sub SendHour = 9 ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-reportsub ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT SINGLE send_hour FROM zdh_rpt_sub WHERE sub_id = @c_other_sub INTO @DATA(lv_hour).
    cl_abap_unit_assert=>assert_equals( act = lv_hour exp = 8 ).
  ENDMETHOD.
ENDCLASS.
