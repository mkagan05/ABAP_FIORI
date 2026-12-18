"! Arayüz okuyucu dikişi: bilinen fonksiyonlar ve ham parametreleri (alanlar DDIC'ten gerçek okunur).
CLASS ltd_reader DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_func_reader.
    TYPES: BEGIN OF ty_func,
             func   TYPE rs38l_fnam,
             params TYPE zif_dh_wf_func_reader=>tt_raw,
           END OF ty_func.
    DATA mt_func TYPE STANDARD TABLE OF ty_func WITH EMPTY KEY.
ENDCLASS.

CLASS ltd_reader IMPLEMENTATION.
  METHOD zif_dh_wf_func_reader~exists.
    rv = xsdbool( line_exists( mt_func[ func = iv_func ] ) ).
  ENDMETHOD.

  METHOD zif_dh_wf_func_reader~read.
    READ TABLE mt_func INTO DATA(ls_func) WITH KEY func = iv_func.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = iv_func ).
    ENDIF.
    rt = ls_func-params.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_iface DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_reader TYPE REF TO ltd_reader.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS allow_list_active_only FOR TESTING.
    METHODS unknown_func_rejected FOR TESTING.
    METHODS struct_fields_listed FOR TESTING RAISING zcx_dh.
    METHODS class_inactive_or_foreign FOR TESTING.
    METHODS class_params_needs_allow FOR TESTING.
ENDCLASS.

CLASS ltcl_iface IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_FUNC' ) ( 'ZDH_WF_ACTION' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_func TYPE STANDARD TABLE OF zdh_wf_func WITH EMPTY KEY.
    DATA lt_act TYPE STANDARD TABLE OF zdh_wf_action WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_func = VALUE #( ( funcname = 'Z_DH_ON' active = abap_true )
                       ( funcname = 'Z_DH_OFF' active = abap_false )
                       ( funcname = 'Z_DH_GONE' active = abap_true ) ).
    go_env->insert_test_data( lt_func ).
    " ZCL_DH_WF_IFACE ZIF_DH_WF_ACTION uygulamaz; ZCL_DH_WF_NOPE yok.
    lt_act = VALUE #( ( classname = 'ZCL_DH_WF_IFACE' active = abap_true )
                      ( classname = 'ZCL_DH_WF_NOPE' active = abap_true ) ).
    go_env->insert_test_data( lt_act ).
    mo_reader = NEW #( ).
    mo_reader->mt_func = VALUE #( ( func = 'Z_DH_ON' ) ( func = 'Z_DH_OFF' ) ).
    zcl_dh_wf_iface=>set_test_reader( mo_reader ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_iface=>set_test_reader( ).
  ENDMETHOD.

  METHOD allow_list_active_only.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_iface=>is_allowed_func( 'Z_DH_ON' ) ).
    " ACTIVE boş satır izin vermez; küçük harf ve boşluk aynı adı gösterir.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_func( 'Z_DH_OFF' ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_iface=>is_allowed_func( ` z_dh_on ` ) ).
    " Listede olmayan fonksiyon.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_func( 'Z_DH_OTHER' ) ).
  ENDMETHOD.

  METHOD unknown_func_rejected.
    " Listede etkin ama sistemde yok: izin verilmez, arayüz okunamaz (193).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_func( 'Z_DH_GONE' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>func_exists( 'Z_DH_GONE' ) ).
    TRY.
        zcl_dh_wf_iface=>func_params( 'Z_DH_GONE' ).
        cl_abap_unit_assert=>fail( 'Bilinmeyen fonksiyon okunmamalı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '193' ).
    ENDTRY.
  ENDMETHOD.

  METHOD struct_fields_listed.
    mo_reader->mt_func = VALUE #( ( func   = 'Z_DH_POST'
                                    params = VALUE #( ( name = `DOCUMENTHEADER` kind = 'I' typename = `BAPIACHE09` )
                                                      ( name = `TESTRUN` kind = 'I' typename = `BAPIACHE09-COMP_CODE`
                                                        optional = abap_true )
                                                      ( name = `OBJ_KEY` kind = 'E' typename = `BAPIACHE09-OBJ_KEY`
                                                        optional = abap_true )
                                                      ( name = `RETURN` kind = 'T' typename = `BAPIRET2`
                                                        optional = abap_true ) ) ) ).
    DATA(lt_params) = zcl_dh_wf_iface=>func_params( 'Z_DH_POST' ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_params ) exp = 4 ).
    DATA(ls_head) = lt_params[ name = `DOCUMENTHEADER` ].
    cl_abap_unit_assert=>assert_equals( act = ls_head-kind exp = 'I' ).
    cl_abap_unit_assert=>assert_false( ls_head-optional ).
    cl_abap_unit_assert=>assert_not_initial( ls_head-fields ).
    cl_abap_unit_assert=>assert_table_contains( line = `COMP_CODE` table = ls_head-fields ).
    " Tablo parametresi: satır yapısının alanları; tek alan tipli parametrenin alanı yok.
    cl_abap_unit_assert=>assert_table_contains( line = `MESSAGE` table = lt_params[ name = `RETURN` ]-fields ).
    cl_abap_unit_assert=>assert_initial( lt_params[ name = `TESTRUN` ]-fields ).
  ENDMETHOD.

  METHOD class_inactive_or_foreign.
    " Listede ama arayüzü uygulamıyor ya da sınıf yok; listede değil.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_class( 'ZCL_DH_WF_IFACE' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_class( 'ZCL_DH_WF_NOPE' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>is_allowed_class( 'ZCL_DH_WF_GRAPH' ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_iface=>implements_action( 'ZCL_DH_WF_IFACE' ) ).
  ENDMETHOD.

  METHOD class_params_needs_allow.
    " İzin yoksa sınıf oluşturulmaz (185).
    TRY.
        zcl_dh_wf_iface=>class_params( 'ZCL_DH_WF_IFACE' ).
        cl_abap_unit_assert=>fail( 'İzinsiz sınıf okunmamalı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '185' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

"! Varsayılan okuyucu: TFDIR ve FUPARAREF test ikizleriyle (kaynak okunmaz).
CLASS ltcl_sap_reader DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS params_from_fupararef FOR TESTING RAISING zcx_dh.
    METHODS no_params_exists FOR TESTING RAISING zcx_dh.
    METHODS unknown_193 FOR TESTING.
ENDCLASS.

CLASS ltcl_sap_reader IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'TFDIR' ) ( 'FUPARAREF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dir TYPE STANDARD TABLE OF tfdir WITH EMPTY KEY.
    DATA lt_par TYPE STANDARD TABLE OF fupararef WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_dir = VALUE #( ( funcname = 'Z_DH_POST' ) ( funcname = 'Z_DH_EMPTY' ) ).
    " Sıra karışık; X (istisna) ve etkin olmayan sürüm okunmaz.
    lt_par = VALUE #(
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'T' pposition = 5 parameter = 'RETURN' structure = 'BAPIRET2' )
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'E' pposition = 4 parameter = 'OBJ_KEY' structure = 'BAPIACHE09-OBJ_KEY' )
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'I' pposition = 1 parameter = 'HEADER' structure = 'BAPIACHE09' )
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'I' pposition = 2 parameter = 'TESTRUN' structure = 'BAPIACHE09-TESTRUN'
        defaultval = 'SPACE' )
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'C' pposition = 3 parameter = 'CNT' optional = abap_true )
      ( funcname = 'Z_DH_POST' r3state = 'A' paramtype = 'X' pposition = 6 parameter = 'NOT_FOUND' )
      ( funcname = 'Z_DH_POST' r3state = 'I' paramtype = 'I' pposition = 7 parameter = 'DRAFT' ) ).
    go_env->insert_test_data( lt_dir ).
    go_env->insert_test_data( lt_par ).
  ENDMETHOD.

  METHOD params_from_fupararef.
    DATA(lo_reader) = CAST zif_dh_wf_func_reader( NEW lcl_sap_reader( ) ).
    cl_abap_unit_assert=>assert_true( lo_reader->exists( 'Z_DH_POST' ) ).
    cl_abap_unit_assert=>assert_equals(
      act = lo_reader->read( 'Z_DH_POST' )
      exp = VALUE zif_dh_wf_func_reader=>tt_raw(
              ( name = `HEADER` kind = 'I' typename = `BAPIACHE09` optional = abap_false )
              ( name = `TESTRUN` kind = 'I' typename = `BAPIACHE09-TESTRUN` optional = abap_true )
              ( name = `OBJ_KEY` kind = 'E' typename = `BAPIACHE09-OBJ_KEY` optional = abap_true )
              ( name = `CNT` kind = 'C' typename = `` optional = abap_true )
              ( name = `RETURN` kind = 'T' typename = `BAPIRET2` optional = abap_false ) ) ).
  ENDMETHOD.

  METHOD no_params_exists.
    DATA(lo_reader) = CAST zif_dh_wf_func_reader( NEW lcl_sap_reader( ) ).
    cl_abap_unit_assert=>assert_initial( lo_reader->read( 'Z_DH_EMPTY' ) ).
  ENDMETHOD.

  METHOD unknown_193.
    DATA(lo_reader) = CAST zif_dh_wf_func_reader( NEW lcl_sap_reader( ) ).
    cl_abap_unit_assert=>assert_false( lo_reader->exists( 'Z_DH_NONE' ) ).
    TRY.
        lo_reader->read( 'Z_DH_NONE' ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '193' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
