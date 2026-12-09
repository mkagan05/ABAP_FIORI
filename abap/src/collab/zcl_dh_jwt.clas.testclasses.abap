"! JWT HS256 (plan M4 Ruling 6): jwt.io örneği; imza, alg ve exp denetimi.
CLASS ltcl_jwt DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_token TYPE string VALUE `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c`.
    " Yük {"exp":1798761600} = 01.01.2027 00:00:00 UTC
    CONSTANTS c_exp_token TYPE string VALUE `eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTg3NjE2MDB9.LEHUrrBmC8IBFAyO6ihn2Mum3F0_nJPJsNBa7ly91C4`.
    CONSTANTS c_now TYPE timestampl VALUE '20261209120000'.
    METHODS key RETURNING VALUE(rv) TYPE xstring.
    METHODS expect_136
      IMPORTING iv_token  TYPE string
                iv_now    TYPE timestampl DEFAULT c_now
                iv_reason TYPE string.
    METHODS sign_jwt_io_vector FOR TESTING.
    METHODS verify_returns_payload FOR TESTING RAISING zcx_dh.
    METHODS verify_wrong_signature FOR TESTING.
    METHODS verify_alg_none FOR TESTING.
    METHODS verify_expired FOR TESTING RAISING zcx_dh.
    METHODS verify_malformed FOR TESTING.
ENDCLASS.

CLASS ltcl_jwt IMPLEMENTATION.
  METHOD key.
    rv = cl_abap_codepage=>convert_to( `your-256-bit-secret` ).
  ENDMETHOD.

  METHOD expect_136.
    TRY.
        zcl_dh_jwt=>verify( iv_token = iv_token iv_key = key( ) iv_now = iv_now ).
        cl_abap_unit_assert=>fail( |136 bekleniyordu ({ iv_reason })| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '136' ).
        cl_abap_unit_assert=>assert_equals( act = CONV string( lx->if_t100_dyn_msg~msgv1 ) exp = iv_reason ).
    ENDTRY.
  ENDMETHOD.

  METHOD sign_jwt_io_vector.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_jwt=>sign( iv_payload = `{"sub":"1234567890","name":"John Doe","iat":1516239022}` iv_key = key( ) )
      exp = c_token ).
  ENDMETHOD.

  METHOD verify_returns_payload.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_jwt=>verify( iv_token = c_token iv_key = key( ) iv_now = c_now )
                                        exp = `{"sub":"1234567890","name":"John Doe","iat":1516239022}` ).
  ENDMETHOD.

  METHOD verify_wrong_signature.
    expect_136( iv_token = replace( val = c_token sub = `SflKx` with = `SflKy` ) iv_reason = `sig` ).
    " Başka anahtarla imzalanmış jeton.
    TRY.
        zcl_dh_jwt=>verify( iv_token = c_token iv_key = cl_abap_codepage=>convert_to( `baska-anahtar` ) iv_now = c_now ).
        cl_abap_unit_assert=>fail( `136 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '136' ).
    ENDTRY.
  ENDMETHOD.

  METHOD verify_alg_none.
    " {"alg":"none","typ":"JWT"} — imzasız ve imzalı (geçerli HS256 imzası taşısa bile) reddedilir.
    expect_136( iv_token = `eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.`
                iv_reason = `alg` ).
    expect_136( iv_token = `eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c`
                iv_reason = `alg` ).
  ENDMETHOD.

  METHOD verify_expired.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_jwt=>verify( iv_token = c_exp_token iv_key = key( ) iv_now = '20261231235959' )
                                        exp = `{"exp":1798761600}` ).
    expect_136( iv_token = c_exp_token iv_now = '20270101000001' iv_reason = `exp` ).
  ENDMETHOD.

  METHOD verify_malformed.
    expect_136( iv_token = `abc.def` iv_reason = `format` ).
    expect_136( iv_token = `` iv_reason = `format` ).
    expect_136( iv_token = `!!!.***.###` iv_reason = `format` ).
  ENDMETHOD.
ENDCLASS.
