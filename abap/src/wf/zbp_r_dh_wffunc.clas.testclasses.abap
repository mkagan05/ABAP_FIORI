"! Dikiş: yalnız Z_DH_KNOWN sistemde var.
CLASS ltd_reader DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_func_reader.
ENDCLASS.

CLASS ltd_reader IMPLEMENTATION.
  METHOD zif_dh_wf_func_reader~exists.
    rv = xsdbool( iv_func = 'Z_DH_KNOWN' ).
  ENDMETHOD.

  METHOD zif_dh_wf_func_reader~read.
    IF iv_func <> 'Z_DH_KNOWN'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = iv_func ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_func_save DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create_func
      IMPORTING iv_func   TYPE rs38l_fnam
      EXPORTING ev_ok     TYPE abap_bool
                et_msgnos TYPE string_table.
    METHODS non_admin_create_rejected FOR TESTING.
    METHODS unknown_func_184 FOR TESTING.
    METHODS known_func_saved FOR TESTING.
ENDCLASS.

CLASS ltcl_func_save IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_FUNC' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    zcl_dh_wf_iface=>set_test_reader( NEW ltd_reader( ) ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
    zcl_dh_wf_iface=>set_test_reader( ).
  ENDMETHOD.

  METHOD create_func.
    CLEAR: ev_ok, et_msgnos.
    MODIFY ENTITIES OF zr_dh_wffunc ENTITY WfFunc
      CREATE FIELDS ( FuncName Active Descr )
        WITH VALUE #( ( %cid = 'F' FuncName = iv_func Active = abap_true Descr = 'Test' ) )
      FAILED DATA(ls_failed).
    IF ls_failed IS NOT INITIAL.
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_wffunc FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-wffunc INTO DATA(ls_r) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_r-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    ev_ok = xsdbool( ls_cf IS INITIAL ).
  ENDMETHOD.

  METHOD non_admin_create_rejected.
    " İzin listesini yalnız yönetici bakar.
    zcl_dh_auth=>set_admin_double( abap_false ).
    MODIFY ENTITIES OF zr_dh_wffunc ENTITY WfFunc
      CREATE FIELDS ( FuncName Active )
        WITH VALUE #( ( %cid = 'F' FuncName = 'Z_DH_KNOWN' Active = abap_true ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-wffunc ).
  ENDMETHOD.

  METHOD unknown_func_184.
    create_func( EXPORTING iv_func = 'Z_DH_NOPE' IMPORTING ev_ok = DATA(lv_ok) et_msgnos = DATA(lt_msgnos) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `184` table = lt_msgnos ).
  ENDMETHOD.

  METHOD known_func_saved.
    create_func( EXPORTING iv_func = 'Z_DH_KNOWN' IMPORTING ev_ok = DATA(lv_ok) ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    SELECT SINGLE changed_by FROM zdh_wf_func WHERE funcname = 'Z_DH_KNOWN' INTO @DATA(lv_by).
    cl_abap_unit_assert=>assert_equals( act = lv_by exp = sy-uname ).
  ENDMETHOD.
ENDCLASS.
