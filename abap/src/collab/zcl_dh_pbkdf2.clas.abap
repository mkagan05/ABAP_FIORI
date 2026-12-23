"! <p class="shorttext synchronized">DocHub PBKDF2-HMAC-SHA256</p>
"! RFC 8018 PBKDF2, PRF = HMAC-SHA256. Paylaşım parolaları yalnız bu özetle saklanır (spec §6.7).
CLASS zcl_dh_pbkdf2 DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS derive
      IMPORTING iv_password   TYPE string
                iv_salt       TYPE xstring
                iv_iterations TYPE i
                iv_length     TYPE i
      RETURNING VALUE(rv_key) TYPE xstring.
  PRIVATE SECTION.
    CLASS-METHODS hmac
      IMPORTING iv_key       TYPE xstring
                iv_data      TYPE xstring
      RETURNING VALUE(rv_mac) TYPE xstring.
ENDCLASS.

CLASS zcl_dh_pbkdf2 IMPLEMENTATION.
  METHOD derive.
    DATA lv_block_no TYPE x LENGTH 4.
    DATA lv_u TYPE xstring.
    DATA lv_t TYPE xstring.
    DATA(lv_password) = cl_abap_codepage=>convert_to( source = iv_password codepage = `UTF-8` ).
    DATA(lv_blocks) = ( iv_length + 31 ) DIV 32.
    DO lv_blocks TIMES.
      lv_block_no = sy-index.
      DATA(lv_first) = iv_salt.
      CONCATENATE lv_first lv_block_no INTO lv_first IN BYTE MODE.
      lv_u = hmac( iv_key = lv_password iv_data = lv_first ).
      lv_t = lv_u.
      DO iv_iterations - 1 TIMES.
        lv_u = hmac( iv_key = lv_password iv_data = lv_u ).
        lv_t = lv_t BIT-XOR lv_u.
      ENDDO.
      CONCATENATE rv_key lv_t INTO rv_key IN BYTE MODE.
    ENDDO.
    rv_key = rv_key(iv_length).
  ENDMETHOD.

  METHOD hmac.
    TRY.
        cl_abap_hmac=>calculate_hmac_for_raw( EXPORTING if_algorithm   = 'SHA256'
                                                        if_key         = iv_key
                                                        if_data        = iv_data
                                              IMPORTING ef_hmacxstring = rv_mac ).
      CATCH cx_abap_message_digest.
        CLEAR rv_mac.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
