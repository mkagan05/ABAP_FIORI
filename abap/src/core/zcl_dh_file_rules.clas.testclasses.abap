CLASS ltcl_file_rules DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS assert_msg
      IMPORTING iv_name  TYPE string
                iv_size  TYPE int8
                iv_msgno TYPE symsgno.
    METHODS uppercase_ext_allowed FOR TESTING RAISING zcx_dh.
    METHODS no_extension_rejected_002 FOR TESTING.
    METHODS double_ext_uses_last FOR TESTING.
    METHODS zero_bytes_rejected_001 FOR TESTING.
    METHODS over_limit_rejected_003 FOR TESTING.
    METHODS at_limit_allowed FOR TESTING RAISING zcx_dh.
    METHODS sha256_known_value FOR TESTING.
    METHODS extension_lowercase FOR TESTING.
    "! Güvenlik (XSS): MIME türü istemciden alınmaz, uzantıdan sunucuda belirlenir.
    METHODS mime_from_known_extension FOR TESTING.
    METHODS unknown_ext_is_octet_stream FOR TESTING.
    "! Belge türüne özel biçim ve boyut (M7c): tür değeri doluysa geneli ezer.
    METHODS rules_doctype_format_denied FOR TESTING.
    METHODS rules_doctype_max_mb_overrides FOR TESTING RAISING zcx_dh.
    METHODS rules_doctype_zero_uses_global FOR TESTING.
    METHODS rules_no_doctype_global FOR TESTING.
    METHODS put_type
      IMPORTING iv_formats TYPE csequence
                iv_max_mb  TYPE i.
ENDCLASS.

CLASS ltcl_file_rules IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_CONFIG' ) ( 'ZDH_DTYPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_conf = VALUE #( ( conf_key = 'MAX_FILE_MB' conf_value = '1' ) ).
    go_env->insert_test_data( lt_conf ).
  ENDMETHOD.

  METHOD assert_msg.
    TRY.
        zcl_dh_file_rules=>check( iv_file_name = iv_name iv_size = iv_size ).
        cl_abap_unit_assert=>fail( |exception { iv_msgno } expected for { iv_name }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = iv_msgno ).
    ENDTRY.
  ENDMETHOD.

  METHOD uppercase_ext_allowed.
    zcl_dh_file_rules=>check( iv_file_name = `RAPOR.PDF` iv_size = 100 ).
  ENDMETHOD.

  METHOD no_extension_rejected_002.
    assert_msg( iv_name = `README` iv_size = 100 iv_msgno = '002' ).
  ENDMETHOD.

  METHOD double_ext_uses_last.
    assert_msg( iv_name = `a.pdf.exe` iv_size = 100 iv_msgno = '002' ).
  ENDMETHOD.

  METHOD zero_bytes_rejected_001.
    assert_msg( iv_name = `bos.pdf` iv_size = 0 iv_msgno = '001' ).
  ENDMETHOD.

  METHOD over_limit_rejected_003.
    assert_msg( iv_name = `buyuk.pdf` iv_size = 1048577 iv_msgno = '003' ).
  ENDMETHOD.

  METHOD at_limit_allowed.
    zcl_dh_file_rules=>check( iv_file_name = `tam.pdf` iv_size = 1048576 ).
  ENDMETHOD.

  METHOD sha256_known_value.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_file_rules=>sha256( CONV xstring( '616263' ) )
      exp = 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad' ).
  ENDMETHOD.

  METHOD extension_lowercase.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>extension( `Scan.TIFF` ) exp = `tiff` ).
  ENDMETHOD.

  METHOD mime_from_known_extension.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `RAPOR.PDF` ) exp = `application/pdf` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `scan.tif` ) exp = `image/tiff` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `foto.JPEG` ) exp = `image/jpeg` ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_file_rules=>mime_for( `tablo.xlsx` )
      exp = `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` ).
  ENDMETHOD.

  METHOD unknown_ext_is_octet_stream.
    " Yönetici uzantı listesine html/svg eklese bile tarayıcıda çalıştırılabilir tür dönmez.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `x.html` ) exp = `application/octet-stream` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `x.svg` ) exp = `application/octet-stream` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_file_rules=>mime_for( `noext` ) exp = `application/octet-stream` ).
  ENDMETHOD.
  METHOD put_type.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZT_RULES' formats = iv_formats max_mb = iv_max_mb ) ).
    go_env->insert_test_data( lt_type ).
  ENDMETHOD.

  METHOD rules_doctype_format_denied.
    put_type( iv_formats = `pdf,tif` iv_max_mb = 0 ).
    TRY.
        zcl_dh_file_rules=>check( iv_file_name = `a.docx` iv_size = 100 iv_doctype = 'ZT_RULES' ).
        cl_abap_unit_assert=>fail( `002 expected` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '002' ).
    ENDTRY.
  ENDMETHOD.

  METHOD rules_doctype_max_mb_overrides.
    put_type( iv_formats = `` iv_max_mb = 5 ).
    zcl_dh_file_rules=>check( iv_file_name = `b.pdf` iv_size = 3145728 iv_doctype = 'ZT_RULES' ).
  ENDMETHOD.

  METHOD rules_doctype_zero_uses_global.
    put_type( iv_formats = `` iv_max_mb = 0 ).
    TRY.
        zcl_dh_file_rules=>check( iv_file_name = `c.pdf` iv_size = 3145728 iv_doctype = 'ZT_RULES' ).
        cl_abap_unit_assert=>fail( `003 expected` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '003' ).
    ENDTRY.
  ENDMETHOD.

  METHOD rules_no_doctype_global.
    put_type( iv_formats = `tif` iv_max_mb = 50 ).
    assert_msg( iv_name = `d.pdf` iv_size = 3145728 iv_msgno = '003' ).
  ENDMETHOD.
ENDCLASS.
