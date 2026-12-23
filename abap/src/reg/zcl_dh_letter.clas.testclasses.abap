CLASS ltcl_letter DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS msgno
      IMPORTING iv_name   TYPE csequence
                iv_size   TYPE i
                iv_title  TYPE csequence DEFAULT 'Teklif yazısı'
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS validate_extension_and_size FOR TESTING.
ENDCLASS.

CLASS ltcl_letter IMPLEMENTATION.
  METHOD msgno.
    TRY.
        zcl_dh_letter=>check_file( iv_title = iv_title iv_name = iv_name iv_size = iv_size ).
      CATCH zcx_dh INTO DATA(lx).
        rv = lx->if_t100_message~t100key-msgno.
    ENDTRY.
  ENDMETHOD.

  METHOD validate_extension_and_size.
    cl_abap_unit_assert=>assert_initial( msgno( iv_name = 'Teklif.DOCX' iv_size = 2097152 ) ).
    cl_abap_unit_assert=>assert_equals( act = msgno( iv_name = 'teklif.doc' iv_size = 10 ) exp = '002' ).
    cl_abap_unit_assert=>assert_equals( act = msgno( iv_name = 'teklif.pdf' iv_size = 10 ) exp = '002' ).
    cl_abap_unit_assert=>assert_equals( act = msgno( iv_name = 'teklif.docx' iv_size = 2097153 ) exp = '003' ).
    cl_abap_unit_assert=>assert_equals( act = msgno( iv_name = 'teklif.docx' iv_size = 0 ) exp = '168' ).
    cl_abap_unit_assert=>assert_equals( act = msgno( iv_name = 'teklif.docx' iv_size = 10 iv_title = ` ` ) exp = '168' ).
  ENDMETHOD.
ENDCLASS.
