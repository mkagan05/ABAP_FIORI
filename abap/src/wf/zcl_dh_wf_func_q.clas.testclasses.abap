"! Dikiş: Z_DH_POST tek yapı girdili.
CLASS ltd_reader DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_func_reader.
ENDCLASS.

CLASS ltd_reader IMPLEMENTATION.
  METHOD zif_dh_wf_func_reader~exists.
    rv = xsdbool( iv_func = 'Z_DH_POST' ).
  ENDMETHOD.

  METHOD zif_dh_wf_func_reader~read.
    IF iv_func <> 'Z_DH_POST'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = iv_func ).
    ENDIF.
    rt = VALUE #( ( name = `DOCUMENTHEADER` kind = 'I' typename = `BAPIACHE09` ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_func_q DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS allowed_func_rows FOR TESTING.
    METHODS not_allowed_only_admin FOR TESTING.
    METHODS no_filter_empty FOR TESTING.
    METHODS json_escaped FOR TESTING.
ENDCLASS.

CLASS ltcl_func_q IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_FUNC' ) ( 'ZDH_WF_ACTION' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    zcl_dh_wf_iface=>set_test_reader( NEW ltd_reader( ) ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
    zcl_dh_wf_iface=>set_test_reader( ).
  ENDMETHOD.

  METHOD allowed_func_rows.
    DATA lt_func TYPE STANDARD TABLE OF zdh_wf_func WITH EMPTY KEY.
    lt_func = VALUE #( ( funcname = 'Z_DH_POST' active = abap_true ) ).
    go_env->insert_test_data( lt_func ).

    DATA(lt_rows) = zcl_dh_wf_func_q=>rows( iv_func = `z_dh_post` iv_class = `` ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-param exp = 'DOCUMENTHEADER' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-funcname exp = 'Z_DH_POST' ).
    cl_abap_unit_assert=>assert_char_cp( act = lt_rows[ 1 ]-fields exp = '*"COMP_CODE"*' ).
  ENDMETHOD.

  METHOD not_allowed_only_admin.
    " Listede değil: kullanıcı göremez, yönetici (listeye eklemeden önce) görür.
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_func_q=>rows( iv_func = `Z_DH_POST` iv_class = `` ) ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    cl_abap_unit_assert=>assert_not_initial( zcl_dh_wf_func_q=>rows( iv_func = `Z_DH_POST` iv_class = `` ) ).
    " İzinsiz sınıf yöneticiye de okunmaz (oluşturulmaz).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_func_q=>rows( iv_func = `` iv_class = `ZCL_DH_WF_IFACE` ) ).
  ENDMETHOD.

  METHOD no_filter_empty.
    zcl_dh_auth=>set_admin_double( abap_true ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_func_q=>rows( iv_func = `` iv_class = `` ) ).
  ENDMETHOD.

  METHOD json_escaped.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_func_q=>to_json( VALUE #( ( `A` ) ( `B"C` ) ) )
                                        exp = `["A","B\"C"]` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_func_q=>to_json( VALUE #( ) ) exp = `[]` ).
  ENDMETHOD.
ENDCLASS.
