CLASS ltcl_userpref DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS save_pref
      IMPORTING iv_uname  TYPE syuname
      EXPORTING ev_ok     TYPE abap_bool
                et_msgnos TYPE string_table.
    METHODS user_pref_only_own_row FOR TESTING.
ENDCLASS.

CLASS ltcl_userpref IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_USER_PREF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD save_pref.
    CLEAR: ev_ok, et_msgnos.
    MODIFY ENTITIES OF zr_dh_userpref ENTITY UserPref
      CREATE FIELDS ( Uname Lang ) WITH VALUE #( ( %cid = 'P' Uname = iv_uname Lang = 'uz' ) )
      FAILED DATA(ls_failed).
    IF ls_failed IS NOT INITIAL.
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_userpref FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-userpref INTO DATA(ls_r) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_r-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    ev_ok = xsdbool( ls_cf IS INITIAL ).
    IF ev_ok = abap_false.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD user_pref_only_own_row.
    save_pref( EXPORTING iv_uname = 'SOMEONE_ELSE' IMPORTING ev_ok = DATA(lv_ok) et_msgnos = DATA(lt_msgnos) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `040` table = lt_msgnos ).

    save_pref( EXPORTING iv_uname = sy-uname IMPORTING ev_ok = lv_ok ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    SELECT SINGLE lang FROM zdh_user_pref WHERE uname = @sy-uname INTO @DATA(lv_lang).
    cl_abap_unit_assert=>assert_equals( act = lv_lang exp = 'uz' ).
  ENDMETHOD.
ENDCLASS.
