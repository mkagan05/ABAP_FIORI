CLASS ltcl_try_q DEFINITION DEFERRED.
CLASS zcl_dh_wf_try_q DEFINITION LOCAL FRIENDS ltcl_try_q.

CLASS ltcl_try_q DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS setup.
    METHODS teardown.
    METHODS filter
      RETURNING VALUE(rs) TYPE zcl_dh_wf_try_q=>ty_filter.
    METHODS not_admin_error_no_call FOR TESTING.
    METHODS missing_filter_empty FOR TESTING.
    METHODS filter_single_eq_only FOR TESTING.
    METHODS rfc_failure_error_row FOR TESTING.
    METHODS rows_from_json_keyed FOR TESTING.
    METHODS json_roundtrip FOR TESTING.
    METHODS parse_vars_object FOR TESTING RAISING zcx_dh.
    METHODS parse_vars_bad FOR TESTING.
    METHODS failure_vars_before_plus_ret FOR TESTING.
    METHODS success_outputs_and_messages FOR TESTING.
ENDCLASS.

CLASS ltcl_try_q IMPLEMENTATION.
  METHOD setup.
    zcl_dh_auth=>set_admin_double( abap_true ).
    zcl_dh_wf_try_q=>gv_seam = abap_true.
    CLEAR: zcl_dh_wf_try_q=>gv_seam_json, zcl_dh_wf_try_q=>gv_seam_error, zcl_dh_wf_try_q=>gv_rfc_calls.
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
    zcl_dh_wf_try_q=>gv_seam = abap_false.
  ENDMETHOD.

  METHOD filter.
    rs = VALUE #( flow = 'WF01' ver = 4 step = 'n7' ).
  ENDMETHOD.

  METHOD not_admin_error_no_call.
    zcl_dh_auth=>set_admin_double( abap_false ).
    DATA(lt_rows) = zcl_dh_wf_try_q=>rows( filter( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-kind exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-value
                                        exp = zcx_dh=>create( iv_msgno = '194' )->get_text( ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_try_q=>gv_rfc_calls exp = 0 ).
    " Doğrudan RFC ile çağrılan gövde de yönetici olmayanı reddeder.
    DATA(lt_lines) = zcl_dh_wf_try_q=>execute( iv_flow = 'WF01' iv_ver = 4 iv_step = 'n7' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_lines ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_lines[ 1 ]-kind exp = 'E' ).
  ENDMETHOD.

  METHOD missing_filter_empty.
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_try_q=>rows( VALUE #( flow = 'WF01' ver = 4 ) ) ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_try_q=>rows( VALUE #( flow = 'WF01' step = 'n7' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_try_q=>gv_rfc_calls exp = 0 ).
  ENDMETHOD.

  METHOD filter_single_eq_only.
    DATA(ls) = zcl_dh_wf_try_q=>filter( VALUE #(
      ( name = `FLOW` range = VALUE #( ( sign = 'I' option = 'EQ' low = `wf01` ) ) )
      ( name = `VER`  range = VALUE #( ( sign = 'I' option = 'EQ' low = `4` ) ) )
      ( name = `STEP` range = VALUE #( ( sign = 'I' option = 'EQ' low = `n7` ) ) )
      ( name = `VARS` range = VALUE #( ( sign = 'I' option = 'EQ' low = `{"A":"1"}` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls-flow exp = 'WF01' ).
    cl_abap_unit_assert=>assert_equals( act = ls-ver exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = ls-step exp = 'n7' ).
    cl_abap_unit_assert=>assert_equals( act = ls-vars exp = `{"A":"1"}` ).
    " İki değer ya da EQ olmayan işleç yok sayılır; sayı olmayan sürüm 0.
    ls = zcl_dh_wf_try_q=>filter( VALUE #(
      ( name = `FLOW` range = VALUE #( ( sign = 'I' option = 'EQ' low = `A` ) ( sign = 'I' option = 'EQ' low = `B` ) ) )
      ( name = `STEP` range = VALUE #( ( sign = 'I' option = 'CP' low = `n*` ) ) )
      ( name = `VER`  range = VALUE #( ( sign = 'I' option = 'EQ' low = `x` ) ) ) ) ).
    cl_abap_unit_assert=>assert_initial( ls ).
  ENDMETHOD.

  METHOD rfc_failure_error_row.
    " Kısa döküm: SYSTEM_FAILURE iletisi E satırında; sorgu düşmez.
    zcl_dh_wf_try_q=>gv_seam_error = `Runtime error MESSAGE_TYPE_X`.
    DATA(lt_rows) = zcl_dh_wf_try_q=>rows( filter( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-kind exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-value
                                        exp = zcx_dh=>create( iv_msgno = '189'
                                                              iv_v1    = `Runtime error MESSAGE_TYPE_X` )->get_text( ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_try_q=>gv_rfc_calls exp = 1 ).
    " Boş yanıt da E satırıdır.
    CLEAR zcl_dh_wf_try_q=>gv_seam_error.
    lt_rows = zcl_dh_wf_try_q=>rows( filter( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-kind exp = 'E' ).
  ENDMETHOD.

  METHOD rows_from_json_keyed.
    zcl_dh_wf_try_q=>gv_seam_json = zcl_dh_wf_try_q=>to_json( VALUE #(
      ( kind = 'S' name = `BAPI_X` msg_type = 'S' )
      ( kind = 'O' name = `OBJ_KEY` value = `4711` )
      ( kind = 'V' name = `TUTAR` value = `12.5` ) ) ).
    DATA(ls_filter) = filter( ).
    ls_filter-vars = `{"TUTAR":"1"}`.
    DATA(lt_rows) = zcl_dh_wf_try_q=>rows( ls_filter ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 2 ]-seq exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 2 ]-flow exp = 'WF01' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 2 ]-ver exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 2 ]-step exp = 'n7' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 2 ]-value exp = `4711` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 3 ]-vars exp = `{"TUTAR":"1"}` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-msgtype exp = 'S' ).
  ENDMETHOD.

  METHOD json_roundtrip.
    DATA(lt_in) = VALUE zcl_dh_wf_try_q=>tt_line( ( kind = 'R' name = `E` value = `Bad "quote"` msg_type = 'E' )
                                                  ( kind = 'V' name = `A` value = `` ) ).
    DATA(lv_json) = zcl_dh_wf_try_q=>to_json( lt_in ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_json exp = `*"msgType":"E"*` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_try_q=>from_json( lv_json ) exp = lt_in ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_try_q=>from_json( `` ) ).
  ENDMETHOD.

  METHOD parse_vars_object.
    DATA(lt) = zcl_dh_wf_try_q=>parse_vars( ` {"tutar":"12.5","ONAY":"TRUE"} ` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ name = `TUTAR` ]-value exp = `12.5` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ name = `ONAY` ]-value exp = `TRUE` ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_try_q=>parse_vars( `` ) ).
  ENDMETHOD.

  METHOD parse_vars_bad.
    TRY.
        zcl_dh_wf_try_q=>parse_vars( `[1,2]` ).
        cl_abap_unit_assert=>fail( `dizi kabul edildi` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->get_text( )
                                            exp = zcx_dh=>create( iv_msgno = '189' iv_v1 = `Vars` )->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD failure_vars_before_plus_ret.
    " Hata: motor gibi adım öncesi değerler, returnVar RETURN metniyle; S ve E satırı ileti taşır.
    DATA(lt) = zcl_dh_wf_try_q=>result_lines(
      iv_target = `BAPI_X`
      iv_return = `MSG`
      is_res    = VALUE #( ok = abap_false message = `Belge dengesiz` return_text = `Belge dengesiz`
                           messages = VALUE #( ( type = 'E' message = `Belge dengesiz` ) ) )
      it_before = VALUE #( ( name = 'KEY' value = `` ) ( name = 'MSG' value = `` ) )
      it_after  = VALUE #( ( name = 'KEY' value = `4711` ) ( name = 'MSG' value = `Belge dengesiz` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'S' ]-msg_type exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'E' ]-value exp = `Belge dengesiz` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'R' ]-msg_type exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'V' name = `KEY` ]-value exp = `` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'V' name = `MSG` ]-value exp = `Belge dengesiz` ).
  ENDMETHOD.

  METHOD success_outputs_and_messages.
    DATA(lt) = zcl_dh_wf_try_q=>result_lines(
      iv_target = `BAPI_X`
      iv_return = ``
      is_res    = VALUE #( ok = abap_true
                           outputs  = VALUE #( ( name = `OBJ_KEY` value = `4711` ) )
                           messages = VALUE #( ( type = 'S' message = `Posted` ) ) )
      it_before = VALUE #( ( name = 'KEY' value = `` ) )
      it_after  = VALUE #( ( name = 'KEY' value = `4711` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-kind exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-msg_type exp = 'S' ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt[ kind = 'E' ] ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'O' ]-value exp = `4711` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'R' ]-value exp = `Posted` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ kind = 'V' ]-value exp = `4711` ).
  ENDMETHOD.
ENDCLASS.
