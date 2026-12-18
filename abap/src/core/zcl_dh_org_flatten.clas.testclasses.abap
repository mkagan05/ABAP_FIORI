CLASS ltcl_flatten DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CONSTANTS: c_a TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_b TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_c TYPE zdh_uuid VALUE '000000000000000000000000000000C3'.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_chain_a_b_c.
    METHODS three_levels FOR TESTING RAISING zcx_dh.
    METHODS cycle_raises_042 FOR TESTING.
    METHODS rebuild_is_idempotent FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_flatten IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD given_chain_a_b_c.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    lt_org = VALUE #( ( org_id = c_a code = 'A' kind = 'S' )
                      ( org_id = c_b parent_id = c_a code = 'B' kind = 'U' )
                      ( org_id = c_c parent_id = c_b code = 'C' kind = 'U' ) ).
    go_env->insert_test_data( lt_org ).
  ENDMETHOD.

  METHOD three_levels.
    given_chain_a_b_c( ).
    zcl_dh_org_flatten=>rebuild( ).
    SELECT * FROM zdh_org_flat INTO TABLE @DATA(lt_all).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_all ) exp = 6 ).
    SELECT ancestor_id, depth FROM zdh_org_flat WHERE org_id = @c_c
      ORDER BY depth INTO TABLE @DATA(lt_c).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_c ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_c[ 1 ]-ancestor_id exp = c_c ).
    cl_abap_unit_assert=>assert_equals( act = lt_c[ 2 ]-ancestor_id exp = c_b ).
    cl_abap_unit_assert=>assert_equals( act = lt_c[ 2 ]-depth exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_c[ 3 ]-ancestor_id exp = c_a ).
    cl_abap_unit_assert=>assert_equals( act = lt_c[ 3 ]-depth exp = 2 ).
  ENDMETHOD.

  METHOD cycle_raises_042.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    lt_org = VALUE #( ( org_id = c_a parent_id = c_b code = 'A' )
                      ( org_id = c_b parent_id = c_a code = 'B' ) ).
    go_env->insert_test_data( lt_org ).
    TRY.
        zcl_dh_org_flatten=>rebuild( ).
        cl_abap_unit_assert=>fail( 'cycle not detected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '042' ).
    ENDTRY.
  ENDMETHOD.

  METHOD rebuild_is_idempotent.
    given_chain_a_b_c( ).
    zcl_dh_org_flatten=>rebuild( ).
    zcl_dh_org_flatten=>rebuild( ).
    SELECT COUNT(*) FROM zdh_org_flat INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 6 ).
  ENDMETHOD.
ENDCLASS.
