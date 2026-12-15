"! İşaret kuralları (plan M4 Ruling 1, Review Focus 3).
CLASS ltcl_markup DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES ty_color TYPE c LENGTH 7.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS mark
      IMPORTING iv_kind   TYPE char1 DEFAULT 'H'
                iv_geom   TYPE string DEFAULT `{"x":0.1,"y":0.2,"w":0.3,"h":0.05}`
                iv_page   TYPE i DEFAULT 1
                iv_color  TYPE ty_color DEFAULT '#FFD400'
                iv_stamp  TYPE char10 OPTIONAL
      RETURNING VALUE(rs) TYPE zdh_markup.
    METHODS expect_130
      IMPORTING is_mark  TYPE zdh_markup
                iv_field TYPE string.
    METHODS highlight_ok FOR TESTING RAISING zcx_dh.
    METHODS note_stamp_draw_ok FOR TESTING RAISING zcx_dh.
    METHODS geom_out_of_range_130 FOR TESTING.
    METHODS draw_too_many_points_130 FOR TESTING.
    METHODS bad_json_130 FOR TESTING.
    METHODS page_zero_130 FOR TESTING.
    METHODS bad_color_130 FOR TESTING.
    METHODS stamp_code_required_130 FOR TESTING.
    METHODS page_limit_135 FOR TESTING.
    METHODS delete_rights FOR TESTING.
ENDCLASS.

CLASS ltcl_markup IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_MARKUP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD mark.
    rs = VALUE #( mark_id = '000000000000000000000000000000E1' doc_id = c_doc ver_no = 1 page_no = iv_page
                  kind = iv_kind geom = iv_geom color = iv_color stamp = iv_stamp created_by = 'ALICE' ).
  ENDMETHOD.

  METHOD expect_130.
    TRY.
        zcl_dh_markup=>validate( is_mark ).
        cl_abap_unit_assert=>fail( |130 { iv_field } bekleniyordu| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '130' ).
        cl_abap_unit_assert=>assert_equals( act = condense( CONV string( lx->if_t100_dyn_msg~msgv1 ) )
                                            exp = iv_field ).
    ENDTRY.
  ENDMETHOD.

  METHOD highlight_ok.
    zcl_dh_markup=>validate( mark( ) ).
    " Kenarda: x + w = 1 geçerli.
    zcl_dh_markup=>validate( mark( iv_geom = `{"x":0.7,"y":0,"w":0.3,"h":1}` ) ).
  ENDMETHOD.

  METHOD note_stamp_draw_ok.
    zcl_dh_markup=>validate( mark( iv_kind = 'N' iv_geom = `{"x":0.5,"y":0.5}` ) ).
    zcl_dh_markup=>validate( mark( iv_kind = 'S' iv_geom = `{"x":0.6,"y":0.1}` iv_stamp = 'SEEN' ) ).
    zcl_dh_markup=>validate( mark( iv_kind = 'D' iv_geom = `{"pts":[[0.1,0.1],[0.2,0.25],[0.3,0.2]]}` ) ).
  ENDMETHOD.

  METHOD geom_out_of_range_130.
    expect_130( is_mark = mark( iv_geom = `{"x":1.2,"y":0.2,"w":0.1,"h":0.1}` ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_geom = `{"x":0.8,"y":0.2,"w":0.3,"h":0.1}` ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_geom = `{"x":0.1,"y":0.2,"w":0,"h":0.1}` ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_kind = 'N' iv_geom = `{"x":-0.1,"y":0.5}` ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_geom = `{"x":0.1,"y":0.2,"w":0.3}` ) iv_field = `GEOM` ).
  ENDMETHOD.

  METHOD draw_too_many_points_130.
    DATA(lv_pts) = ``.
    DO 501 TIMES.
      lv_pts = |{ lv_pts }{ COND string( WHEN sy-index > 1 THEN `,` ) }[0.5,0.5]|.
    ENDDO.
    expect_130( is_mark = mark( iv_kind = 'D' iv_geom = |\{"pts":[{ lv_pts }]\}| ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_kind = 'D' iv_geom = `{"pts":[[0.5,0.5]]}` ) iv_field = `GEOM` ).
  ENDMETHOD.

  METHOD bad_json_130.
    expect_130( is_mark = mark( iv_geom = `{x:` ) iv_field = `GEOM` ).
    expect_130( is_mark = mark( iv_geom = `` ) iv_field = `GEOM` ).
  ENDMETHOD.

  METHOD page_zero_130.
    expect_130( is_mark = mark( iv_page = 0 ) iv_field = `PAGE` ).
  ENDMETHOD.

  METHOD bad_color_130.
    expect_130( is_mark = mark( iv_color = 'red' ) iv_field = `COLOR` ).
    expect_130( is_mark = mark( iv_kind = 'X' ) iv_field = `KIND` ).
  ENDMETHOD.

  METHOD stamp_code_required_130.
    expect_130( is_mark = mark( iv_kind = 'S' iv_geom = `{"x":0.6,"y":0.1}` ) iv_field = `STAMP` ).
    expect_130( is_mark = mark( iv_kind = 'S' iv_geom = `{"x":0.6,"y":0.1}` iv_stamp = 'PAID' ) iv_field = `STAMP` ).
  ENDMETHOD.

  METHOD page_limit_135.
    DATA lt_mark TYPE STANDARD TABLE OF zdh_markup WITH EMPTY KEY.
    DO zcl_dh_markup=>gc_max_per_page TIMES.
      APPEND VALUE #( mark_id = CONV zdh_uuid( |{ sy-index WIDTH = 32 ALIGN = RIGHT PAD = '0' }| )
                      doc_id = c_doc ver_no = 1 page_no = 1 kind = 'H' ) TO lt_mark.
    ENDDO.
    go_env->insert_test_data( lt_mark ).
    TRY.
        zcl_dh_markup=>validate( mark( ) ).
        cl_abap_unit_assert=>fail( '135 bekleniyordu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '135' ).
    ENDTRY.
    " Başka sayfa sınırdan etkilenmez.
    TRY.
        zcl_dh_markup=>validate( mark( iv_page = 2 ) ).
      CATCH zcx_dh.
        cl_abap_unit_assert=>fail( 'Sayfa 2 serbest' ).
    ENDTRY.
  ENDMETHOD.

  METHOD delete_rights.
    DATA(ls) = mark( ).
    cl_abap_unit_assert=>assert_true( zcl_dh_markup=>can_delete( is_mark = ls iv_user = 'ALICE' iv_admin = abap_false ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_markup=>can_delete( is_mark = ls iv_user = 'BOB' iv_admin = abap_false ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_markup=>can_delete( is_mark = ls iv_user = 'BOB' iv_admin = abap_true ) ).
  ENDMETHOD.
ENDCLASS.
