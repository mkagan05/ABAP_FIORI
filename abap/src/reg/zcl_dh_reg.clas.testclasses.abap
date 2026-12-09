"! Takvim dublörü: Cumartesi/Pazar ve verilen tatil günleri iş günü değil.
CLASS ltd_calendar DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_calendar.
    DATA mt_holiday TYPE STANDARD TABLE OF d WITH EMPTY KEY.
ENDCLASS.

CLASS ltd_calendar IMPLEMENTATION.
  METHOD zif_dh_calendar~is_workday.
    " 2026-12-07 Pazartesi: (gün - bilinen Pazartesi) mod 7 → 5, 6 hafta sonu
    DATA(lv_dow) = ( iv_date - CONV d( '20261207' ) ) MOD 7.
    rv = xsdbool( lv_dow < 5 AND NOT line_exists( mt_holiday[ table_line = iv_date ] ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_reg DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_cal TYPE REF TO ltd_calendar.
    METHODS setup.
    METHODS teardown.
    METHODS expect_140 IMPORTING iv_dir TYPE zdh_reg_dir iv_from TYPE zdh_reg_status iv_action TYPE string.
    METHODS expect_137 IMPORTING is_reg TYPE zdh_reg iv_field TYPE string.
    METHODS due_w10 FOR TESTING.
    METHODS due_skips_weekend FOR TESTING.
    METHODS due_skips_holiday FOR TESTING.
    METHODS due_d30 FOR TESTING.
    METHODS due_none_initial FOR TESTING.
    METHODS transition_matrix FOR TESTING RAISING zcx_dh.
    METHODS required_party_137 FOR TESTING.
    METHODS required_unit_137 FOR TESTING.
    METHODS required_in_type_137 FOR TESTING.
    METHODS required_out_ok FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_reg IMPLEMENTATION.
  METHOD setup.
    mo_cal = NEW #( ).
    zcl_dh_reg=>set_calendar_double( mo_cal ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_reg=>set_calendar_double( VALUE #( ) ).
  ENDMETHOD.

  METHOD due_w10.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = 'W10' )
                                        exp = '20261217' ).
  ENDMETHOD.

  METHOD due_skips_weekend.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261204' iv_rule = 'W3' )
                                        exp = '20261209' ).
  ENDMETHOD.

  METHOD due_skips_holiday.
    mo_cal->mt_holiday = VALUE #( ( '20261207' ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261204' iv_rule = 'W3' )
                                        exp = '20261210' ).
  ENDMETHOD.

  METHOD due_d30.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = 'D30' )
                                        exp = '20270102' ).
  ENDMETHOD.

  METHOD due_none_initial.
    cl_abap_unit_assert=>assert_initial( zcl_dh_reg=>due_date( iv_from = '20261203' iv_rule = '' ) ).
  ENDMETHOD.

  METHOD transition_matrix.
    TYPES: BEGIN OF ty_ok,
             dir    TYPE zdh_reg_dir,
             from   TYPE zdh_reg_status,
             action TYPE string,
             to     TYPE zdh_reg_status,
           END OF ty_ok.
    DATA lt_ok TYPE STANDARD TABLE OF ty_ok WITH EMPTY KEY.
    lt_ok = VALUE #( ( dir = 'I' from = 'D' action = `register` to = 'H' )
                     ( dir = 'I' from = 'H' action = `route` to = 'H' )
                     ( dir = 'I' from = 'W' action = `route` to = 'H' )
                     ( dir = 'I' from = 'H' action = `reply` to = 'W' )
                     ( dir = 'I' from = 'W' action = `reply` to = 'W' )
                     ( dir = 'I' from = 'H' action = `answered` to = 'A' )
                     ( dir = 'I' from = 'W' action = `answered` to = 'A' )
                     ( dir = 'I' from = 'H' action = `close` to = 'C' )
                     ( dir = 'I' from = 'W' action = `close` to = 'C' )
                     ( dir = 'I' from = 'A' action = `close` to = 'C' )
                     ( dir = 'O' from = 'D' action = `register` to = 'P' )
                     ( dir = 'O' from = 'P' action = `send` to = 'S' ) ).
    LOOP AT lt_ok INTO DATA(ls_ok).
      cl_abap_unit_assert=>assert_equals(
        act = zcl_dh_reg=>check_transition( iv_dir = ls_ok-dir iv_from = ls_ok-from iv_action = ls_ok-action )
        exp = ls_ok-to msg = |{ ls_ok-dir } { ls_ok-from } { ls_ok-action }| ).
    ENDLOOP.
    expect_140( iv_dir = 'I' iv_from = 'C' iv_action = `route` ).
    expect_140( iv_dir = 'I' iv_from = 'A' iv_action = `reply` ).
    expect_140( iv_dir = 'I' iv_from = 'H' iv_action = `send` ).
    expect_140( iv_dir = 'I' iv_from = 'H' iv_action = `register` ).
    expect_140( iv_dir = 'O' iv_from = 'S' iv_action = `send` ).
    expect_140( iv_dir = 'O' iv_from = 'P' iv_action = `route` ).
    expect_140( iv_dir = 'O' iv_from = 'D' iv_action = `send` ).
  ENDMETHOD.

  METHOD expect_140.
    TRY.
        zcl_dh_reg=>check_transition( iv_dir = iv_dir iv_from = iv_from iv_action = iv_action ).
        cl_abap_unit_assert=>fail( |140 bekleniyordu: { iv_dir } { iv_from } { iv_action }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '140' ).
    ENDTRY.
  ENDMETHOD.

  METHOD expect_137.
    TRY.
        zcl_dh_reg=>check_required( is_reg ).
        cl_abap_unit_assert=>fail( |137 bekleniyordu: { iv_field }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '137' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = CONV symsgv( iv_field ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD required_party_137.
    expect_137( is_reg = VALUE #( dir = 'I' subject = 'Konu' org_id = '00000000000000000000000000000001'
                                  rtype = 'RY' channel = 'K' )
                iv_field = `PARTY` ).
  ENDMETHOD.

  METHOD required_unit_137.
    expect_137( is_reg = VALUE #( dir = 'I' party = 'Kurum' subject = 'Konu' rtype = 'RY' channel = 'K' )
                iv_field = `ORG_ID` ).
  ENDMETHOD.

  METHOD required_in_type_137.
    expect_137( is_reg = VALUE #( dir = 'I' party = 'Kurum' subject = 'Konu'
                                  org_id = '00000000000000000000000000000001' channel = 'K' )
                iv_field = `RTYPE` ).
  ENDMETHOD.

  METHOD required_out_ok.
    zcl_dh_reg=>check_required( VALUE #( dir = 'O' party = 'Kurum' subject = 'Konu'
                                         org_id = '00000000000000000000000000000001' ) ).
  ENDMETHOD.
ENDCLASS.
