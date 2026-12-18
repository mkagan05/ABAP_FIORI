"! Entegrasyon çağrı günlüğü: satır ana bağlantıya yazılır (inline test kipi).
CLASS ltcl_log DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS int_log_success_row FOR TESTING.
    METHODS int_log_error_kept FOR TESTING.
    METHODS int_log_separate_connection FOR TESTING.
ENDCLASS.

CLASS ltcl_log IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_INT_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_int_log=>set_inline_for_test( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_int_log=>set_inline_for_test( abap_false ).
  ENDMETHOD.

  METHOD int_log_success_row.
    zcl_dh_int_log=>add( iv_code = 'CS' iv_op = `get · Z1` iv_ms = 38 iv_result = 'S' iv_server = 'CS-PRD-01' ).
    SELECT * FROM zdh_int_log INTO TABLE @DATA(lt).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-code exp = 'CS' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-op exp = 'get · Z1' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-ms exp = 38 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-log_result exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-server_id exp = 'CS-PRD-01' ).
    cl_abap_unit_assert=>assert_not_initial( lt[ 1 ]-ts ).
  ENDMETHOD.

  METHOD int_log_error_kept.
    DATA(lv_long) = repeat( val = `x` occ = 400 ).
    zcl_dh_int_log=>add( iv_code = 'CS' iv_op = `create · Z4` iv_ms = 5012 iv_result = 'E' iv_msg = lv_long ).
    SELECT SINGLE log_result, msg FROM zdh_int_log INTO @DATA(ls).
    cl_abap_unit_assert=>assert_equals( act = ls-log_result exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = strlen( ls-msg ) exp = 255 ).
  ENDMETHOD.

  METHOD int_log_separate_connection.
    " Gerçek kipte satır ayrı bağlantıda kaydedilir (ana işlem geri alınsa da kalır); burada inline kipte
    " aynı çağrının iki satır bıraktığını ve kimliklerin farklı olduğunu doğrularız.
    zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = `Görev atandı` iv_ms = 210 iv_result = 'S' ).
    zcl_dh_int_log=>add( iv_code = 'MAIL' iv_op = `Görev atandı` iv_ms = 190 iv_result = 'S' ).
    SELECT DISTINCT log_id FROM zdh_int_log INTO TABLE @DATA(lt_ids).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_ids ) exp = 2 ).
  ENDMETHOD.
ENDCLASS.
