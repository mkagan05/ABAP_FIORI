"! Teslim al / teslim et kuralları (plan M3 Task 2, Ruling 7). Saf: veritabanı yok.
CLASS ltcl_checkout DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_now TYPE timestampl VALUE '20261209100000'.
    METHODS doc
      IMPORTING iv_holder TYPE syuname OPTIONAL
      RETURNING VALUE(rs) TYPE zdh_doc.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS check_out_sets_holder FOR TESTING RAISING zcx_dh.
    METHODS second_check_out_fails_098 FOR TESTING.
    METHODS check_in_by_holder_clears FOR TESTING RAISING zcx_dh.
    METHODS check_in_not_out_fails_099 FOR TESTING.
    METHODS check_in_by_other_fails_097 FOR TESTING.
    METHODS admin_force_check_in FOR TESTING RAISING zcx_dh.
    METHODS write_by_holder_allowed FOR TESTING RAISING zcx_dh.
    METHODS write_by_other_fails_097 FOR TESTING.
    METHODS write_when_free_allowed FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_checkout IMPLEMENTATION.
  METHOD doc.
    rs = VALUE #( doc_id = '000000000000000000000000000000D1' co_by = iv_holder
                  co_at = COND #( WHEN iv_holder IS NOT INITIAL THEN c_now ) ).
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD check_out_sets_holder.
    DATA(ls_doc) = zcl_dh_checkout=>check_out( is_doc = doc( ) iv_user = 'ALICE' iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-co_by exp = 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-co_at exp = c_now ).
  ENDMETHOD.

  METHOD second_check_out_fails_098.
    TRY.
        zcl_dh_checkout=>check_out( is_doc = doc( 'ALICE' ) iv_user = 'BOB' iv_now = c_now ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '098' ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_in_by_holder_clears.
    DATA(ls_res) = zcl_dh_checkout=>check_in( is_doc = doc( 'ALICE' ) iv_user = 'ALICE' iv_is_admin = abap_false ).
    cl_abap_unit_assert=>assert_initial( ls_res-doc-co_by ).
    cl_abap_unit_assert=>assert_initial( ls_res-doc-co_at ).
    cl_abap_unit_assert=>assert_false( ls_res-forced ).
  ENDMETHOD.

  METHOD check_in_not_out_fails_099.
    TRY.
        zcl_dh_checkout=>check_in( is_doc = doc( ) iv_user = 'ALICE' iv_is_admin = abap_true ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '099' ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_in_by_other_fails_097.
    TRY.
        zcl_dh_checkout=>check_in( is_doc = doc( 'ALICE' ) iv_user = 'BOB' iv_is_admin = abap_false ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '097' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = 'ALICE' ).
    ENDTRY.
  ENDMETHOD.

  METHOD admin_force_check_in.
    DATA(ls_res) = zcl_dh_checkout=>check_in( is_doc = doc( 'ALICE' ) iv_user = 'ADMIN' iv_is_admin = abap_true ).
    cl_abap_unit_assert=>assert_initial( ls_res-doc-co_by ).
    cl_abap_unit_assert=>assert_true( ls_res-forced ).
  ENDMETHOD.

  METHOD write_by_holder_allowed.
    zcl_dh_checkout=>check_write( is_doc = doc( 'ALICE' ) iv_user = 'ALICE' ).
  ENDMETHOD.

  METHOD write_by_other_fails_097.
    TRY.
        zcl_dh_checkout=>check_write( is_doc = doc( 'ALICE' ) iv_user = 'BOB' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '097' ).
    ENDTRY.
  ENDMETHOD.

  METHOD write_when_free_allowed.
    zcl_dh_checkout=>check_write( is_doc = doc( ) iv_user = 'BOB' ).
  ENDMETHOD.
ENDCLASS.
