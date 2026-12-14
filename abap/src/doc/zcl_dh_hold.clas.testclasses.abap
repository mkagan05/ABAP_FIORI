CLASS ltcl_hold DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES tt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    CONSTANTS: c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_held TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_ctr  TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_role TYPE zdh_uuid VALUE '000000000000000000000000000000E1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS given_hold_permission.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS place_needs_permission FOR TESTING.
    METHODS place_with_app_permission FOR TESTING.
    METHODS place_type_not_allowed FOR TESTING.
    METHODS place_needs_reason FOR TESTING.
    METHODS place_twice FOR TESTING.
    METHODS release_not_held FOR TESTING.
    METHODS release_held FOR TESTING.
    METHODS assert_not_held_raises FOR TESTING.
ENDCLASS.

CLASS ltcl_hold IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DTYPE' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_APP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZLG_CTR' hold_allowed = abap_true ) ( doctype = 'ZFI_INV' ) ).
    go_env->insert_test_data( lt_type ).
    DATA(lt_doc) = VALUE tt_doc( ( doc_id = c_doc doctype = 'ZLG_CTR' status = 'A' )
                                 ( doc_id = c_held doctype = 'ZLG_CTR' status = 'A' hold = abap_true hold_reason = 'Dava' )
                                 ( doc_id = c_ctr doctype = 'ZFI_INV' status = 'A' ) ).
    go_env->insert_test_data( lt_doc ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD given_hold_permission.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = sy-uname role_id = c_role ) ).
    lt_app = VALUE #( ( role_id = c_role area = 'APP' code = 'HOLD' value = 1 ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD place_needs_permission.
    TRY.
        zcl_dh_hold=>check_place( iv_doc = c_doc iv_reason = `Dava` ).
        cl_abap_unit_assert=>fail( '040 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '040' ).
    ENDTRY.
  ENDMETHOD.

  METHOD place_with_app_permission.
    given_hold_permission( ).
    TRY.
        zcl_dh_hold=>check_place( iv_doc = c_doc iv_reason = `Dava` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>fail( lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD place_type_not_allowed.
    zcl_dh_auth=>set_admin_double( abap_true ).
    TRY.
        zcl_dh_hold=>check_place( iv_doc = c_ctr iv_reason = `Denetim` ).
        cl_abap_unit_assert=>fail( '173 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '173' ).
    ENDTRY.
  ENDMETHOD.

  METHOD place_needs_reason.
    zcl_dh_auth=>set_admin_double( abap_true ).
    TRY.
        zcl_dh_hold=>check_place( iv_doc = c_doc iv_reason = `  ` ).
        cl_abap_unit_assert=>fail( '168 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '168' ).
    ENDTRY.
  ENDMETHOD.

  METHOD place_twice.
    zcl_dh_auth=>set_admin_double( abap_true ).
    TRY.
        zcl_dh_hold=>check_place( iv_doc = c_held iv_reason = `Dava` ).
        cl_abap_unit_assert=>fail( '174 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '174' ).
    ENDTRY.
  ENDMETHOD.

  METHOD release_not_held.
    zcl_dh_auth=>set_admin_double( abap_true ).
    TRY.
        zcl_dh_hold=>check_release( iv_doc = c_doc iv_reason = `Bitti` ).
        cl_abap_unit_assert=>fail( '174 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '174' ).
    ENDTRY.
  ENDMETHOD.

  METHOD release_held.
    zcl_dh_auth=>set_admin_double( abap_true ).
    TRY.
        zcl_dh_hold=>check_release( iv_doc = c_held iv_reason = `Dava kapandı` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>fail( lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD assert_not_held_raises.
    TRY.
        zcl_dh_hold=>assert_not_held( c_held ).
        cl_abap_unit_assert=>fail( '172 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '172' ).
    ENDTRY.
    TRY.
        zcl_dh_hold=>assert_not_held( c_doc ).
      CATCH zcx_dh INTO lx.
        cl_abap_unit_assert=>fail( lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
