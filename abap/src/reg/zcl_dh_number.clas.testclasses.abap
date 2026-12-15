CLASS ltcl_number DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS counter IMPORTING iv_year TYPE zdh_num-num_year iv_last TYPE i.
    METHODS number_first_of_year FOR TESTING RAISING zcx_dh.
    METHODS number_sequential_per_year FOR TESTING RAISING zcx_dh.
    METHODS number_new_year_restarts FOR TESTING RAISING zcx_dh.
    METHODS number_out_format FOR TESTING RAISING zcx_dh.
    METHODS number_bad_format_138 FOR TESTING.
    METHODS check_format_bad_138 FOR TESTING.
    METHODS check_format_no_year_138 FOR TESTING.
    METHODS check_format_too_long_138 FOR TESTING.
    METHODS format_138 IMPORTING iv_fmt TYPE string.
    METHODS check_format_default_ok FOR TESTING RAISING zcx_dh.
    METHODS number_qcr_default FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_number IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_NUM' ) ( 'ZDH_CONFIG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD counter.
    DATA lt_num TYPE STANDARD TABLE OF zdh_num WITH EMPTY KEY.
    lt_num = VALUE #( ( object = 'REG_IN' num_year = iv_year last_no = iv_last ) ).
    go_env->insert_test_data( lt_num ).
  ENDMETHOD.

  METHOD number_first_of_year.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = 'REG_IN' iv_date = '20261203' )
                                        exp = `GLN-2026-000001` ).
    SELECT SINGLE last_no FROM zdh_num WHERE object = 'REG_IN' AND num_year = '2026' INTO @DATA(lv_last).
    cl_abap_unit_assert=>assert_equals( act = lv_last exp = 1 ).
  ENDMETHOD.

  METHOD number_sequential_per_year.
    counter( iv_year = '2026' iv_last = 4530 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = 'REG_IN' iv_date = '20261203' )
                                        exp = `GLN-2026-004531` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = 'REG_IN' iv_date = '20261231' )
                                        exp = `GLN-2026-004532` ).
  ENDMETHOD.

  METHOD number_new_year_restarts.
    counter( iv_year = '2026' iv_last = 4531 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = 'REG_IN' iv_date = '20270101' )
                                        exp = `GLN-2027-000001` ).
    SELECT SINGLE last_no FROM zdh_num WHERE object = 'REG_IN' AND num_year = '2026' INTO @DATA(lv_last).
    cl_abap_unit_assert=>assert_equals( act = lv_last exp = 4531 ).
  ENDMETHOD.

  METHOD number_out_format.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = 'REG_OUT' iv_date = '20261203' )
                                        exp = `GDN-2026-000001` ).
  ENDMETHOD.

  METHOD number_bad_format_138.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'REG_IN_FMT' conf_value = 'GLN-{YYYY}' ) ).
    go_env->insert_test_data( lt_conf ).
    TRY.
        zcl_dh_number=>next( iv_object = 'REG_IN' iv_date = '20261203' ).
        cl_abap_unit_assert=>fail( `138 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '138' ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_format_bad_138.
    " Kayıt eylemi biçimi etkileşimde denetler: hata kayıt aşamasına kalmaz (son inceleme).
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'REG_IN_FMT' conf_value = 'GLN-{YYYY}' ) ).
    go_env->insert_test_data( lt_conf ).
    TRY.
        zcl_dh_number=>check_format( 'REG_IN' ).
        cl_abap_unit_assert=>fail( `138 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '138' ).
    ENDTRY.
  ENDMETHOD.

  METHOD format_138.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'REG_IN_FMT' conf_value = iv_fmt ) ).
    go_env->insert_test_data( lt_conf ).
    TRY.
        zcl_dh_number=>check_format( 'REG_IN' ).
        cl_abap_unit_assert=>fail( `138 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '138' ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_format_no_year_138.
    " Sayaç yıl başına: yıl olmayan biçimde numara her yıl yinelenirdi.
    format_138( `E-{NNNNNN}` ).
  ENDMETHOD.

  METHOD check_format_too_long_138.
    " 27 karakterlik numara 20 karakterlik alana kesilerek yazılırdı.
    format_138( `KURUM-EVRAK-{YYYY}-{NNNNNN}` ).
  ENDMETHOD.

  METHOD check_format_default_ok.
    zcl_dh_number=>check_format( 'REG_OUT' ).
  ENDMETHOD.
  METHOD number_qcr_default.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_number=>next( iv_object = zcl_dh_number=>gc_object-qcr
                                                                   iv_date   = '20261204' )
                                        exp = `DDT-2026-0001` ).
  ENDMETHOD.
ENDCLASS.
