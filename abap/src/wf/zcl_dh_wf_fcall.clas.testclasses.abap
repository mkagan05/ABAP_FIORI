"! Arayüz okuyucu dikişi: bilinen fonksiyonlar ve ham parametreleri.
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

"! Çağrı dikişi: gerçek BAPI yerine RETURN satırlarını ve istisnayı verir, parametreleri saklar.
CLASS ltd_caller DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_fcaller.
    TYPES: BEGIN OF ty_msg,
             type    TYPE c LENGTH 1,
             message TYPE string,
           END OF ty_msg,
           tt_msg TYPE STANDARD TABLE OF ty_msg WITH EMPTY KEY.
    DATA mt_return TYPE tt_msg.
    DATA mv_exc TYPE string.
    DATA mv_called TYPE abap_bool.
    DATA mt_ptab TYPE abap_func_parmbind_tab.
ENDCLASS.

CLASS ltd_caller IMPLEMENTATION.
  METHOD zif_dh_wf_fcaller~call.
    FIELD-SYMBOLS <lv_data> TYPE any.
    FIELD-SYMBOLS <lt_tab> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_line> TYPE any.
    FIELD-SYMBOLS <lv_comp> TYPE any.
    mv_called = abap_true.
    ev_exc = mv_exc.
    READ TABLE ct_ptab INTO DATA(ls_ret) WITH KEY name = 'RETURN'.
    IF sy-subrc = 0 AND mt_return IS NOT INITIAL.
      ASSIGN ls_ret-value->* TO <lv_data>.
      IF cl_abap_typedescr=>describe_by_data( <lv_data> )->kind = cl_abap_typedescr=>kind_table.
        ASSIGN <lv_data> TO <lt_tab>.
        LOOP AT mt_return INTO DATA(ls_msg).
          APPEND INITIAL LINE TO <lt_tab> ASSIGNING <ls_line>.
          ASSIGN COMPONENT 'TYPE' OF STRUCTURE <ls_line> TO <lv_comp>.
          <lv_comp> = ls_msg-type.
          ASSIGN COMPONENT 'MESSAGE' OF STRUCTURE <ls_line> TO <lv_comp>.
          <lv_comp> = ls_msg-message.
        ENDLOOP.
      ELSE.
        ASSIGN COMPONENT 'TYPE' OF STRUCTURE <lv_data> TO <lv_comp>.
        <lv_comp> = mt_return[ 1 ]-type.
        ASSIGN COMPONENT 'MESSAGE' OF STRUCTURE <lv_data> TO <lv_comp>.
        <lv_comp> = mt_return[ 1 ]-message.
      ENDIF.
    ENDIF.
    mt_ptab = ct_ptab.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_fcall DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_reader TYPE REF TO ltd_reader.
    DATA mo_caller TYPE REF TO ltd_caller.
    DATA mo_vars TYPE REF TO zcl_dh_wf_vars.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS call
      IMPORTING is_set    TYPE zcl_dh_wf_engine=>ty_sys_settings
      RETURNING VALUE(rs) TYPE zcl_dh_wf_fcall=>ty_result.
    METHODS var
      IMPORTING iv_name   TYPE csequence
      RETURNING VALUE(rv) TYPE string.
    METHODS alpha_input_roundtrip FOR TESTING.
    METHODS not_allowed_rejected FOR TESTING.
    METHODS return_struct_and_table FOR TESTING.
    METHODS table_row_field_mapping FOR TESTING.
    METHODS sy_field_type FOR TESTING.
    METHODS failure_hides_values FOR TESTING.
    METHODS return_var_error_keeps_bapi FOR TESTING.
    METHODS return_var_first_error_warning FOR TESTING.
    METHODS collect_outputs_and_return FOR TESTING.
    METHODS outputs_struct_table_limits FOR TESTING.
ENDCLASS.

CLASS ltcl_fcall IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_FUNC' ) ( 'ZDH_WF_VAR' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_func TYPE STANDARD TABLE OF zdh_wf_func WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_func = VALUE #( ( funcname = 'CONVERSION_EXIT_ALPHA_INPUT' active = abap_true )
                       ( funcname = 'Z_DH_RET_S' active = abap_true )
                       ( funcname = 'Z_DH_RET_T' active = abap_true )
                       ( funcname = 'Z_DH_NORET' active = abap_true )
                       ( funcname = 'Z_DH_TAB' active = abap_true )
                       ( funcname = 'Z_DH_DATE' active = abap_true ) ).
    go_env->insert_test_data( lt_func ).
    " CONVERSION_EXIT_ALPHA_INPUT'un parametreleri tipsizdir; okuyucu CHAR10 hedef verir.
    mo_reader = NEW #( ).
    mo_reader->mt_func = VALUE #(
      ( func   = 'CONVERSION_EXIT_ALPHA_INPUT'
        params = VALUE #( ( name = `INPUT` kind = 'I' typename = `CHAR10` )
                          ( name = `OUTPUT` kind = 'E' typename = `CHAR10` optional = abap_true ) ) )
      ( func   = 'Z_DH_RET_S'
        params = VALUE #( ( name = `RETURN` kind = 'E' typename = `BAPIRET2` optional = abap_true ) ) )
      ( func   = 'Z_DH_RET_T'
        params = VALUE #( ( name = `RETURN` kind = 'T' typename = `BAPIRET2` optional = abap_true ) ) )
      ( func   = 'Z_DH_NORET'
        params = VALUE #( ( name = `IV_NUM` kind = 'I' typename = `INT4` optional = abap_true ) ) )
      ( func   = 'Z_DH_TAB'
        params = VALUE #( ( name = `ITEMS` kind = 'T' typename = `BAPIRET2` optional = abap_true ) ) )
      ( func   = 'Z_DH_DATE'
        params = VALUE #( ( name = `DAY_IN` kind = 'I' typename = `SY-DATUM` ) ) )
      ( func   = 'Z_DH_OFF_LIST' ) ).
    zcl_dh_wf_iface=>set_test_reader( mo_reader ).
    mo_caller = NEW #( ).
    zcl_dh_wf_fcall=>set_test_caller( mo_caller ).
    mo_vars = NEW #( iv_inst = VALUE #( )
                     it_defs = VALUE #( ( name = 'X' vtype = 'S' )
                                        ( name = 'CNT' vtype = 'N' )
                                        ( name = 'MSG' vtype = 'S' ) )
                     is_ctx  = VALUE #( ) ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_iface=>set_test_reader( ).
    zcl_dh_wf_fcall=>set_test_caller( ).
  ENDMETHOD.

  METHOD call.
    rs = zcl_dh_wf_fcall=>call( is_set = is_set io_vars = mo_vars io_env = mo_vars ).
  ENDMETHOD.

  METHOD var.
    TRY.
        rv = zcl_dh_wf_expr=>to_text( mo_vars->zif_dh_wf_expr_env~get_var( iv_name ) ).
      CATCH zcx_dh.
        cl_abap_unit_assert=>fail( |Değişken yok: { iv_name }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD alpha_input_roundtrip.
    " Gerçek çağrı: dikiş kapalı (varsayılan CALL FUNCTION).
    zcl_dh_wf_fcall=>set_test_caller( ).
    DATA(ls) = call( VALUE #( func = 'CONVERSION_EXIT_ALPHA_INPUT'
                              in   = VALUE #( ( param = `INPUT` expr = `'123'` ) )
                              out  = VALUE #( ( param = `OUTPUT` var = `X` ) ) ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    cl_abap_unit_assert=>assert_equals( act = var( 'X' ) exp = `0000000123` ).
  ENDMETHOD.

  METHOD sy_field_type.
    " Parametre LIKE SY-DATUM ile tanımlı (ör. RP_LAST_DAY_OF_MONTHS).
    FIELD-SYMBOLS <lv_day> TYPE any.
    DATA(ls) = call( VALUE #( func = 'Z_DH_DATE'
                              in   = VALUE #( ( param = `DAY_IN` expr = `'20261223'` ) ) ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    READ TABLE mo_caller->mt_ptab INTO DATA(ls_day) WITH KEY name = 'DAY_IN'.
    cl_abap_unit_assert=>assert_subrc( ).
    ASSIGN ls_day-value->* TO <lv_day>.
    cl_abap_unit_assert=>assert_equals( act = <lv_day> exp = CONV d( '20261223' ) ).

    " Boş ifade: ileti nedeni belirtir, çağrı yapılmaz.
    CLEAR mo_caller->mv_called.
    ls = call( VALUE #( func = 'Z_DH_DATE' in = VALUE #( ( param = `DAY_IN` expr = `` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_false( mo_caller->mv_called ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-message exp = '*DAY_IN (ifade)*' ).
  ENDMETHOD.

  METHOD not_allowed_rejected.
    " Okuyucuda var ama izin listesinde yok: 184, çağrı yapılmaz.
    DATA(ls) = call( VALUE #( func = 'Z_DH_OFF_LIST' ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message
                                        exp = zcx_dh=>create( iv_msgno = '184' iv_v1 = 'Z_DH_OFF_LIST' )->get_text( ) ).
    cl_abap_unit_assert=>assert_false( mo_caller->mv_called ).
  ENDMETHOD.

  METHOD return_struct_and_table.
    " RETURN yapı (BAPIRET2), E satırı: başarısız, ileti RETURN MESSAGE; returnVar ilk E/A/W iletisi.
    mo_caller->mt_return = VALUE #( ( type = 'E' message = `Struct bad` ) ).
    DATA(ls) = call( VALUE #( func = 'Z_DH_RET_S' return_var = `MSG` ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `Struct bad` ).
    cl_abap_unit_assert=>assert_equals( act = var( 'MSG' ) exp = `Struct bad` ).

    " RETURN tablo: W sonra E; başarısız, ilk E iletisi; returnVar ilk E/A/W iletisi (W).
    mo_caller->mt_return = VALUE #( ( type = 'W' message = `Warn first` )
                                    ( type = 'E' message = `Error second` )
                                    ( type = 'A' message = `Abort third` ) ).
    ls = call( VALUE #( func = 'Z_DH_RET_T' return_var = `MSG` ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `Error second` ).
    cl_abap_unit_assert=>assert_equals( act = var( 'MSG' ) exp = `Warn first` ).

    " Yalnız S/W: başarılı.
    mo_caller->mt_return = VALUE #( ( type = 'S' message = `Posted` ) ).
    ls = call( VALUE #( func = 'Z_DH_RET_T' ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).

    " RETURN yok, istisna yok: başarılı.
    CLEAR mo_caller->mt_return.
    ls = call( VALUE #( func = 'Z_DH_NORET' in = VALUE #( ( param = `IV_NUM` expr = `40 + 2` ) ) ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    READ TABLE mo_caller->mt_ptab INTO DATA(ls_num) WITH KEY name = 'IV_NUM'.
    cl_abap_unit_assert=>assert_subrc( ).
    ASSIGN ls_num-value->* TO FIELD-SYMBOL(<lv_num>).
    cl_abap_unit_assert=>assert_equals( act = <lv_num> exp = 42 ).
    " Fonksiyonun girdisi çağıran tarafından EXPORTING'dir.
    cl_abap_unit_assert=>assert_equals( act = ls_num-kind exp = zcl_dh_wf_fcall=>gc_exporting ).
  ENDMETHOD.

  METHOD table_row_field_mapping.
    FIELD-SYMBOLS <lt_items> TYPE STANDARD TABLE.
    DATA(ls) = call( VALUE #( func = 'Z_DH_TAB'
                              in   = VALUE #( ( param = `ITEMS` row = 2 field = `MESSAGE` expr = `'Hi'` ) )
                              out  = VALUE #( ( param = `ITEMS` count = abap_true var = `CNT` )
                                              ( param = `ITEMS` row = 2 field = `MESSAGE` var = `X` ) ) ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    READ TABLE mo_caller->mt_ptab INTO DATA(ls_items) WITH KEY name = 'ITEMS'.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( act = ls_items-kind exp = zcl_dh_wf_fcall=>gc_tables ).
    ASSIGN ls_items-value->* TO <lt_items>.
    cl_abap_unit_assert=>assert_equals( act = lines( <lt_items> ) exp = 2 ).
    ASSIGN COMPONENT 'MESSAGE' OF STRUCTURE <lt_items>[ 1 ] TO FIELD-SYMBOL(<lv_first>).
    cl_abap_unit_assert=>assert_initial( <lv_first> ).
    ASSIGN COMPONENT 'MESSAGE' OF STRUCTURE <lt_items>[ 2 ] TO FIELD-SYMBOL(<lv_second>).
    cl_abap_unit_assert=>assert_equals( act = <lv_second> exp = `Hi` ).
    cl_abap_unit_assert=>assert_equals( act = var( 'CNT' ) exp = `2` ).
    cl_abap_unit_assert=>assert_equals( act = var( 'X' ) exp = `Hi` ).
  ENDMETHOD.

  METHOD failure_hides_values.
    " Klasik istisna: ileti yalnız istisna adı.
    mo_caller->mv_exc = `NOT_FOUND`.
    DATA(ls) = call( VALUE #( func = 'Z_DH_NORET' ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `NOT_FOUND` ).

    " Dönüştürülemeyen girdi: çağrı yapılmaz, ileti parametre adını verir, değeri vermez.
    CLEAR: mo_caller->mv_exc, mo_caller->mv_called.
    ls = call( VALUE #( func = 'Z_DH_NORET' in = VALUE #( ( param = `IV_NUM` expr = `'SECRETVAL'` ) ) ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_false( mo_caller->mv_called ).
    cl_abap_unit_assert=>assert_char_cp( act = ls-message exp = '*IV_NUM*' ).
    cl_abap_unit_assert=>assert_char_np( act = ls-message exp = '*SECRETVAL*' ).
  ENDMETHOD.

  METHOD return_var_error_keeps_bapi.
    " returnVar tanımsız: BAPI E iletisi sonuç kalır.
    mo_caller->mt_return = VALUE #( ( type = 'E' message = `Bapi failed` ) ).
    DATA(ls) = call( VALUE #( func = 'Z_DH_RET_T' return_var = `NOPE` ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `Bapi failed` ).

    " Çağrı başarılı ama returnVar yazılamıyor: 189 (değişken adıyla).
    mo_caller->mt_return = VALUE #( ( type = 'S' message = `Posted` ) ).
    ls = call( VALUE #( func = 'Z_DH_RET_T' return_var = `NOPE` ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-message
                                        exp = zcx_dh=>create( iv_msgno = '189' iv_v1 = `RETURN > NOPE` )->get_text( ) ).
  ENDMETHOD.

  METHOD return_var_first_error_warning.
    " returnVar ve RETURN_TEXT: ilk E/A/W iletisi; önceki S/I satırları alınmaz.
    mo_caller->mt_return = VALUE #( ( type = 'S' message = `Posted` )
                                    ( type = 'I' message = `Info` )
                                    ( type = 'E' message = `Account locked` ) ).
    DATA(ls) = call( VALUE #( func = 'Z_DH_RET_T' return_var = `MSG` ) ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-return_text exp = `Account locked` ).
    cl_abap_unit_assert=>assert_equals( act = var( 'MSG' ) exp = `Account locked` ).

    " Yalnız S/I: başarılı; returnVar boş (NULL).
    mo_caller->mt_return = VALUE #( ( type = 'S' message = `Posted` ) ( type = 'I' message = `Info` ) ).
    ls = call( VALUE #( func = 'Z_DH_RET_T' return_var = `MSG` ) ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    cl_abap_unit_assert=>assert_initial( ls-return_text ).
    cl_abap_unit_assert=>assert_initial( var( 'MSG' ) ).
  ENDMETHOD.

  METHOD collect_outputs_and_return.
    " Deneme: çıktılar ve RETURN iletileri sonuçta; koşucu (iv_collect yok) bunları almaz.
    mo_caller->mt_return = VALUE #( ( type = 'S' message = `Posted` ) ( type = 'E' message = `Bad` ) ).
    DATA(ls) = zcl_dh_wf_fcall=>call( is_set     = VALUE #( func = 'Z_DH_RET_T' )
                                      io_vars    = mo_vars
                                      io_env     = mo_vars
                                      iv_collect = abap_true ).
    cl_abap_unit_assert=>assert_false( ls-ok ).
    cl_abap_unit_assert=>assert_equals( act = ls-messages
                                        exp = VALUE zcl_dh_wf_fcall=>tt_msg( ( type = 'S' message = `Posted` )
                                                                             ( type = 'E' message = `Bad` ) ) ).
    " RETURN çıktılara girmez.
    cl_abap_unit_assert=>assert_initial( ls-outputs ).
    ls = call( VALUE #( func = 'Z_DH_RET_T' ) ).
    cl_abap_unit_assert=>assert_initial( ls-messages ).

    " Gerçek çağrı: EXPORTING parametresi değeriyle.
    zcl_dh_wf_fcall=>set_test_caller( ).
    ls = zcl_dh_wf_fcall=>call( is_set     = VALUE #( func = 'CONVERSION_EXIT_ALPHA_INPUT'
                                                      in   = VALUE #( ( param = `INPUT` expr = `'123'` ) )
                                                      out  = VALUE #( ( param = `OUTPUT` var = `X` ) ) )
                                io_vars    = mo_vars
                                io_env     = mo_vars
                                iv_collect = abap_true ).
    cl_abap_unit_assert=>assert_true( act = ls-ok msg = ls-message ).
    cl_abap_unit_assert=>assert_equals( act = ls-outputs
                                        exp = VALUE zcl_dh_wf_fcall=>tt_output( ( name = `OUTPUT` value = `0000000123` ) ) ).
  ENDMETHOD.

  METHOD outputs_struct_table_limits.
    DATA lt_ptab TYPE abap_func_parmbind_tab.
    DATA lt_ret TYPE bapiret2_t.
    DATA(lr_head) = NEW bapiret2( type = 'S' id = 'ZDH' ).
    DATA(lr_in) = NEW string( `secret input` ).
    DO 7 TIMES.
      APPEND VALUE #( number = sy-index ) TO lt_ret.
    ENDDO.
    DATA(lr_tab) = REF #( lt_ret ).
    INSERT VALUE #( name = 'HEAD' kind = zcl_dh_wf_fcall=>gc_importing value = lr_head ) INTO TABLE lt_ptab.
    INSERT VALUE #( name = 'IV_IN' kind = zcl_dh_wf_fcall=>gc_exporting value = lr_in ) INTO TABLE lt_ptab.
    INSERT VALUE #( name = 'ITEMS' kind = zcl_dh_wf_fcall=>gc_tables value = lr_tab ) INTO TABLE lt_ptab.
    INSERT VALUE #( name = 'RETURN' kind = zcl_dh_wf_fcall=>gc_tables value = lr_tab ) INTO TABLE lt_ptab.

    DATA(lt_out) = zcl_dh_wf_fcall=>outputs( lt_ptab ).

    cl_abap_unit_assert=>assert_equals( act = lt_out[ name = `HEAD-TYPE` ]-value exp = `S` ).
    cl_abap_unit_assert=>assert_equals( act = lt_out[ name = `HEAD-ID` ]-value exp = `ZDH` ).
    " Fonksiyonun girdisi ve RETURN gösterilmez.
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_out[ name = `IV_IN` ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_out[ name = `RETURN[#]` ] ) ) ).
    " Tablo: satır sayısı ve ilk gc_max_rows satır.
    cl_abap_unit_assert=>assert_equals( act = lt_out[ name = `ITEMS[#]` ]-value exp = `7` ).
    cl_abap_unit_assert=>assert_equals( act = lt_out[ name = `ITEMS[5]-NUMBER` ]-value exp = `005` ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_out[ name = `ITEMS[6]-NUMBER` ] ) ) ).
  ENDMETHOD.
ENDCLASS.
