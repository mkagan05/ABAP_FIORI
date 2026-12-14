CLASS ltcl_org DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS org_save_rebuilds_flat FOR TESTING.
ENDCLASS.

CLASS ltcl_org IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_ORG' ) ( 'ZDH_ORGT' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_AUDIT' ) ) ).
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

  METHOD org_save_rebuilds_flat.
    MODIFY ENTITIES OF zr_dh_org ENTITY Org
      CREATE FIELDS ( Code Kind ) WITH VALUE #( ( %cid = 'A' Code = 'HQ' Kind = 'S' ) )
      MAPPED DATA(ls_mapped_a).
    DATA(lv_a) = ls_mapped_a-org[ 1 ]-OrgId.
    MODIFY ENTITIES OF zr_dh_org ENTITY Org
      CREATE FIELDS ( ParentId Code Kind ) WITH VALUE #( ( %cid = 'B' ParentId = lv_a Code = 'IT' Kind = 'U' ) )
      MAPPED DATA(ls_mapped_b).
    DATA(lv_b) = ls_mapped_b-org[ 1 ]-OrgId.
    COMMIT ENTITIES RESPONSE OF zr_dh_org FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).

    SELECT COUNT(*) FROM zdh_org_flat INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 3 ).
    SELECT SINGLE depth FROM zdh_org_flat WHERE ancestor_id = @lv_a AND org_id = @lv_b INTO @DATA(lv_depth).
    cl_abap_unit_assert=>assert_equals( act = lv_depth exp = 1 ).
  ENDMETHOD.
ENDCLASS.
