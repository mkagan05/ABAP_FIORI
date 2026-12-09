"! RFC 7914 §11 ve RFC 6070'in SHA-256 karşılığı test vektörleri.
CLASS ltcl_pbkdf2 DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS rfc7914_one_iteration FOR TESTING.
    METHODS sha256_4096_iterations FOR TESTING.
    METHODS different_salt_differs FOR TESTING.
ENDCLASS.

CLASS ltcl_pbkdf2 IMPLEMENTATION.
  METHOD rfc7914_one_iteration.
    DATA(lv_dk) = zcl_dh_pbkdf2=>derive( iv_password = `passwd` iv_salt = '73616C74' iv_iterations = 1 iv_length = 64 ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_dk
      exp = CONV xstring( '55AC046E56E3089FEC1691C22544B605F94185216DDE0465E68B9D57C20DACBC49CA9CCCF179B645991664B39D77EF317C71B845B1E30BD509112041D3A19783' ) ).
  ENDMETHOD.

  METHOD sha256_4096_iterations.
    DATA(lv_dk) = zcl_dh_pbkdf2=>derive( iv_password = `password` iv_salt = '73616C74' iv_iterations = 4096 iv_length = 32 ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_dk
      exp = CONV xstring( 'C5E478D59288C841AA530DB6845C4C8D962893A001CE4E11A4963873AA98134A' ) ).
  ENDMETHOD.

  METHOD different_salt_differs.
    cl_abap_unit_assert=>assert_differs(
      act = zcl_dh_pbkdf2=>derive( iv_password = `x` iv_salt = '01' iv_iterations = 2 iv_length = 32 )
      exp = zcl_dh_pbkdf2=>derive( iv_password = `x` iv_salt = '02' iv_iterations = 2 iv_length = 32 ) ).
  ENDMETHOD.
ENDCLASS.
