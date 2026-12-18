"! JSON Web Token, yalnız HS256 (OnlyOffice Document Server ile, plan M4 Ruling 6).
"! Doğrulama sırası: biçim → alg (HS256 dışı ret, "none" dahil) → imza (sabit süreli) → exp.
"! Ret nedeni 136 iletisinin &1'inde: format | alg | sig | exp.
CLASS zcl_dh_jwt DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS sign
      IMPORTING iv_payload TYPE string
                iv_key     TYPE xstring
      RETURNING VALUE(rv)  TYPE string.
    "! Geçerliyse yükü (JSON metni) döner.
    CLASS-METHODS verify
      IMPORTING iv_token          TYPE string
                iv_key            TYPE xstring
                iv_now            TYPE timestampl
      RETURNING VALUE(rv_payload) TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS b64url_encode
      IMPORTING iv        TYPE xstring
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS b64url_decode
      IMPORTING iv        TYPE string
      RETURNING VALUE(rv) TYPE xstring.
  PRIVATE SECTION.
    CONSTANTS c_header TYPE string VALUE `{"alg":"HS256","typ":"JWT"}`.
    CLASS-METHODS mac
      IMPORTING iv_data   TYPE string
                iv_key    TYPE xstring
      RETURNING VALUE(rv) TYPE xstring.
    CLASS-METHODS same
      IMPORTING iv_a      TYPE xstring
                iv_b      TYPE xstring
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS fail
      IMPORTING iv_reason TYPE string
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_jwt IMPLEMENTATION.
  METHOD sign.
    DATA(lv_input) = |{ b64url_encode( cl_abap_codepage=>convert_to( c_header ) ) }.| &&
                     b64url_encode( cl_abap_codepage=>convert_to( iv_payload ) ).
    rv = |{ lv_input }.{ b64url_encode( mac( iv_data = lv_input iv_key = iv_key ) ) }|.
  ENDMETHOD.

  METHOD verify.
    TYPES: BEGIN OF ty_header,
             alg TYPE string,
           END OF ty_header,
           BEGIN OF ty_claims,
             exp TYPE int8,
           END OF ty_claims.
    DATA ls_header TYPE ty_header.
    DATA ls_claims TYPE ty_claims.

    SPLIT iv_token AT '.' INTO TABLE DATA(lt_part).
    IF lines( lt_part ) <> 3
       OR NOT matches( val = lt_part[ 1 ] pcre = `[A-Za-z0-9_-]+` )
       OR NOT matches( val = lt_part[ 2 ] pcre = `[A-Za-z0-9_-]+` )
       OR NOT matches( val = lt_part[ 3 ] pcre = `[A-Za-z0-9_-]*` ).
      fail( `format` ).
    ENDIF.
    TRY.
        DATA(lv_header) = cl_abap_codepage=>convert_from( b64url_decode( lt_part[ 1 ] ) ).
        rv_payload = cl_abap_codepage=>convert_from( b64url_decode( lt_part[ 2 ] ) ).
        /ui2/cl_json=>deserialize( EXPORTING json = lv_header CHANGING data = ls_header ).
        /ui2/cl_json=>deserialize( EXPORTING json = rv_payload CHANGING data = ls_claims ).
      CATCH cx_root.
        fail( `format` ).
    ENDTRY.
    IF ls_header-alg <> `HS256`.
      fail( `alg` ).
    ENDIF.
    IF same( iv_a = mac( iv_data = |{ lt_part[ 1 ] }.{ lt_part[ 2 ] }| iv_key = iv_key )
             iv_b = b64url_decode( lt_part[ 3 ] ) ) = abap_false.
      fail( `sig` ).
    ENDIF.
    IF ls_claims-exp > 0.
      DATA(lv_now) = cl_abap_tstmp=>subtract( tstmp1 = iv_now tstmp2 = CONV timestampl( '19700101000000' ) ).
      IF lv_now >= ls_claims-exp.
        fail( `exp` ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD b64url_encode.
    rv = translate( val = cl_web_http_utility=>encode_x_base64( iv ) from = `+/` to = `-_` ).
    REPLACE ALL OCCURRENCES OF `=` IN rv WITH ``.
  ENDMETHOD.

  METHOD b64url_decode.
    DATA(lv_b64) = translate( val = iv from = `-_` to = `+/` ).
    DATA(lv_pad) = ( 4 - strlen( lv_b64 ) MOD 4 ) MOD 4.
    DO lv_pad TIMES.
      lv_b64 = lv_b64 && `=`.
    ENDDO.
    TRY.
        rv = cl_web_http_utility=>decode_x_base64( lv_b64 ).
      CATCH cx_root.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD mac.
    TRY.
        cl_abap_hmac=>calculate_hmac_for_raw( EXPORTING if_algorithm   = 'SHA256'
                                                        if_key         = iv_key
                                                        if_data        = cl_abap_codepage=>convert_to( iv_data )
                                              IMPORTING ef_hmacxstring = rv ).
      CATCH cx_abap_message_digest.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD same.
    " Sabit süreli karşılaştırma: uzunluk eşitse her bayt XOR'lanır, erken çıkılmaz.
    IF xstrlen( iv_a ) <> xstrlen( iv_b ) OR xstrlen( iv_a ) = 0.
      RETURN.
    ENDIF.
    DATA lv_diff TYPE x LENGTH 1.
    DATA lv_i TYPE i.
    DO xstrlen( iv_a ) TIMES.
      lv_diff = lv_diff BIT-OR ( iv_a+lv_i(1) BIT-XOR iv_b+lv_i(1) ).
      lv_i += 1.
    ENDDO.
    rv = xsdbool( lv_diff = '00' ).
  ENDMETHOD.

  METHOD fail.
    RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = iv_reason ).
  ENDMETHOD.
ENDCLASS.
