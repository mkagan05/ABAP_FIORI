CLASS ltcl_action_save DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS non_admin_create_rejected FOR TESTING.
    METHODS foreign_class_185 FOR TESTING.
ENDCLASS.

CLASS ltcl_action_save IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_ACTION' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD non_admin_create_rejected.
    zcl_dh_auth=>set_admin_double( abap_false ).
    MODIFY ENTITIES OF zr_dh_wfaction ENTITY WfAction
      CREATE FIELDS ( ClassName Active )
        WITH VALUE #( ( %cid = 'A' ClassName = 'ZCL_DH_WF_IFACE' Active = abap_true ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-wfaction ).
  ENDMETHOD.

  METHOD foreign_class_185.
    " ZIF_DH_WF_ACTION uygulamayan sınıf listeye girmez.
    DATA lt_msgnos TYPE string_table.
    MODIFY ENTITIES OF zr_dh_wfaction ENTITY WfAction
      CREATE FIELDS ( ClassName Active )
        WITH VALUE #( ( %cid = 'A' ClassName = 'ZCL_DH_WF_IFACE' Active = abap_true ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed-wfaction ).
    COMMIT ENTITIES RESPONSE OF zr_dh_wfaction FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-wfaction INTO DATA(ls_r) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_r-%msg )->t100key-msgno TO lt_msgnos.
    ENDLOOP.
    cl_abap_unit_assert=>assert_not_initial( ls_cf-wfaction ).
    cl_abap_unit_assert=>assert_table_contains( line = `185` table = lt_msgnos ).
  ENDMETHOD.
ENDCLASS.
