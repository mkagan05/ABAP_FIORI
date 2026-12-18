"! Sahte ortam: TUTAR = 1500 (N), AD = 'Ali' (S); belge türü ZFI_INV, indeks BUKRS = 7350.
CLASS ltd_env DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_expr_env.
ENDCLASS.

CLASS ltd_env IMPLEMENTATION.
  METHOD zif_dh_wf_expr_env~get_var.
    CASE to_upper( iv_name ).
      WHEN 'TUTAR'.
        rs = VALUE #( kind = 'N' n = 1500 ).
      WHEN 'AD'.
        rs = VALUE #( kind = 'S' s = `Ali` ).
      WHEN OTHERS.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '179' iv_v1 = iv_name ).
    ENDCASE.
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~doc.
    rs = VALUE #( kind = 'S' s = COND #( WHEN iv_field = 'DOCTYPE' THEN `ZFI_INV` ) ).
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~idx.
    rs = VALUE #( kind = 'S' s = COND #( WHEN iv_field = 'BUKRS' THEN `7350` ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_expr DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_env TYPE REF TO zif_dh_wf_expr_env.
    METHODS setup.
    METHODS run
      IMPORTING iv_expr   TYPE string
      RETURNING VALUE(rs) TYPE zcl_dh_wf_expr=>ty_val.
    "! Hata beklenen ifade: ileti numarasını döndürür (istisna yoksa test başarısız).
    METHODS fail
      IMPORTING iv_expr      TYPE string
      EXPORTING ev_v1        TYPE symsgv
      RETURNING VALUE(rv_no) TYPE symsgno.
    METHODS arithmetic_precedence FOR TESTING RAISING zcx_dh.
    METHODS compare_numeric_vs_text FOR TESTING RAISING zcx_dh.
    METHODS logic_and_not FOR TESTING RAISING zcx_dh.
    METHODS string_with_operator_and_quote FOR TESTING RAISING zcx_dh.
    METHODS if_short_circuit FOR TESTING RAISING zcx_dh.
    METHODS div_by_zero FOR TESTING.
    METHODS unknown_var FOR TESTING.
    METHODS limits FOR TESTING RAISING zcx_dh.
    METHODS substr_adddays FOR TESTING RAISING zcx_dh.
    METHODS syntax_error_position FOR TESTING.
    METHODS doc_idx_and_functions FOR TESTING RAISING zcx_dh.
    METHODS refs_doc_field FOR TESTING.
    METHODS eval_bool_needs_bool FOR TESTING.
    METHODS unknown_function FOR TESTING.
    METHODS to_text_formats FOR TESTING.
    METHODS to_text_no_exponent FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_expr IMPLEMENTATION.
  METHOD setup.
    mo_env = NEW ltd_env( ).
  ENDMETHOD.

  METHOD run.
    TRY.
        rs = zcl_dh_wf_expr=>eval( iv_expr = iv_expr io_env = mo_env ).
      CATCH zcx_dh INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( msg = |{ iv_expr }: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD fail.
    TRY.
        zcl_dh_wf_expr=>eval( iv_expr = iv_expr io_env = mo_env ).
        cl_abap_unit_assert=>fail( msg = |{ iv_expr }: istisna bekleniyordu| ).
      CATCH zcx_dh INTO DATA(lx_error).
        rv_no = lx_error->if_t100_message~t100key-msgno.
        ev_v1 = lx_error->if_t100_dyn_msg~msgv1.
    ENDTRY.
  ENDMETHOD.

  METHOD arithmetic_precedence.
    DATA(ls_val) = run( `1 + 2 * 3` ).
    cl_abap_unit_assert=>assert_equals( act = ls_val-kind exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = ls_val-n exp = CONV decfloat34( 7 ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `(1+2)*3` )-n exp = CONV decfloat34( 9 ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `-2 * 3 + 10 / 4` )-n exp = CONV decfloat34( '-3.5' ) ).
  ENDMETHOD.

  METHOD compare_numeric_vs_text.
    " İki taraf sayıysa sayısal (metin olarak '10' < '9' olurdu); değilse harf duyarsız metin.
    cl_abap_unit_assert=>assert_equals( act = run( `'10' > '9'` ) exp = VALUE zcl_dh_wf_expr=>ty_val( kind = 'B' b = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `'b' > 'A'` )-b exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = run( `'ali' = AD` )-b exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = run( `TUTAR <> 1500` )-b exp = abap_false ).
  ENDMETHOD.

  METHOD logic_and_not.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_expr=>eval_bool( iv_expr = `TUTAR > 1000 AND NOT ISEMPTY(AD)` io_env = mo_env ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_expr=>eval_bool( iv_expr = `TUTAR > 2000 OR FALSE` io_env = mo_env ) ).
  ENDMETHOD.

  METHOD string_with_operator_and_quote.
    " Tırnak içindeki AND işleç değildir; '' tek tırnaktır.
    cl_abap_unit_assert=>assert_equals( act = run( `'A AND B' & 'O''Neil'` )
                                        exp = VALUE zcl_dh_wf_expr=>ty_val( kind = 'S' s = `A AND BO'Neil` ) ).
  ENDMETHOD.

  METHOD if_short_circuit.
    " Seçilmeyen dal değerlendirilmez: 1/0 hata vermez.
    cl_abap_unit_assert=>assert_equals( act = run( `IF(TRUE, 1, 1/0)` )-n exp = CONV decfloat34( 1 ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `IF(TUTAR < 10, 'az', 'çok')` )-s exp = `çok` ).
  ENDMETHOD.

  METHOD div_by_zero.
    cl_abap_unit_assert=>assert_equals( act = fail( `1/0` ) exp = '181' ).
  ENDMETHOD.

  METHOD unknown_var.
    DATA lv_v1 TYPE symsgv.
    cl_abap_unit_assert=>assert_equals( act = fail( EXPORTING iv_expr = `X + 1` IMPORTING ev_v1 = lv_v1 ) exp = '179' ).
    cl_abap_unit_assert=>assert_equals( act = lv_v1 exp = 'X' ).
    DATA(lt_err) = zcl_dh_wf_expr=>check( iv_expr = `X + 1`
                                          it_vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_err ) exp = 1 ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_expr=>check( iv_expr = `TUTAR + 1`
                                                                it_vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ) ) ).
  ENDMETHOD.

  METHOD limits.
    cl_abap_unit_assert=>assert_equals( act = fail( repeat( val = `1` occ = 1001 ) ) exp = '182' ).
    DATA(lv_deep) = |{ repeat( val = `(` occ = 21 ) }1{ repeat( val = `)` occ = 21 ) }|.
    cl_abap_unit_assert=>assert_equals( act = fail( lv_deep ) exp = '182' ).
    " 20 düzey izinli.
    DATA(lv_ok) = |{ repeat( val = `(` occ = 20 ) }1{ repeat( val = `)` occ = 20 ) }|.
    cl_abap_unit_assert=>assert_equals( act = run( lv_ok )-n exp = CONV decfloat34( 1 ) ).
  ENDMETHOD.

  METHOD substr_adddays.
    cl_abap_unit_assert=>assert_equals( act = run( `SUBSTR('ABCDEF',2,3)` )-s exp = `BCD` ).
    cl_abap_unit_assert=>assert_equals( act = run( `ADDDAYS('20261230',3)` )
                                        exp = VALUE zcl_dh_wf_expr=>ty_val( kind = 'D' s = `20270102` ) ).
  ENDMETHOD.

  METHOD syntax_error_position.
    DATA lv_v1 TYPE symsgv.
    cl_abap_unit_assert=>assert_equals( act = fail( EXPORTING iv_expr = `1 +` IMPORTING ev_v1 = lv_v1 ) exp = '178' ).
    cl_abap_unit_assert=>assert_equals( act = lv_v1 exp = '4' ).
    cl_abap_unit_assert=>assert_equals( act = fail( `'açık` ) exp = '178' ).
    cl_abap_unit_assert=>assert_equals( act = fail( `(1 + 2` ) exp = '178' ).
    cl_abap_unit_assert=>assert_equals( act = fail( `DOC.NOPE` ) exp = '178' ).
  ENDMETHOD.

  METHOD doc_idx_and_functions.
    cl_abap_unit_assert=>assert_equals( act = run( `DOC.DOCTYPE = 'zfi_inv' AND IDX.BUKRS = 7350` )-b exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = run( `UPPER(AD) & LOWER('X') & '|' & TRIM('  a b  ') & '|'` )-s
                                        exp = `ALIx|a b|` ).
    cl_abap_unit_assert=>assert_equals( act = run( `LEN(AD) + NUM('2.5')` )-n exp = CONV decfloat34( '5.5' ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `STR(TUTAR / 4)` )-s exp = `375` ).
    cl_abap_unit_assert=>assert_equals( act = run( `ROUND(10 / 3, 2)` )-n exp = CONV decfloat34( '3.33' ) ).
    cl_abap_unit_assert=>assert_equals( act = run( `CONTAINS(AD, 'LI') AND STARTS(AD, 'a')` )-b exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = run( `TODAY()` )-kind exp = 'D' ).
  ENDMETHOD.

  METHOD eval_bool_needs_bool.
    TRY.
        zcl_dh_wf_expr=>eval_bool( iv_expr = `TUTAR + 1` io_env = mo_env ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '178' ).
    ENDTRY.
    " Metin sonuç: iletide değer değil, beklenen tip etiketi (günlüğe değer yazılmaz).
    TRY.
        zcl_dh_wf_expr=>eval_bool( iv_expr = `AD & 'GIZLI123'` io_env = mo_env ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_dh INTO lx_error.
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '178' ).
        cl_abap_unit_assert=>assert_false( xsdbool( lx_error->get_text( ) CS 'GIZLI123' ) ).
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_dyn_msg~msgv2 exp = 'BOOL' ).
    ENDTRY.
  ENDMETHOD.

  METHOD unknown_function.
    cl_abap_unit_assert=>assert_equals( act = fail( `FOO(1)` ) exp = '193' ).
    cl_abap_unit_assert=>assert_equals( act = lines( zcl_dh_wf_expr=>check( iv_expr = `FOO(1)` it_vars = VALUE #( ) ) )
                                        exp = 1 ).
  ENDMETHOD.

  METHOD to_text_formats.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = CONV decfloat34( '12.50' ) ) )
                                        exp = `12.5` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = 1500 ) ) exp = `1500` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'B' b = abap_true ) ) exp = `TRUE` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'D' s = `20261218` ) ) exp = `20261218` ).
  ENDMETHOD.

  METHOD to_text_no_exponent.
    " Pozitif ya da negatif üslü decfloat değerleri de düz ondalık yazılır (SAP parametrelerine gider).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( run( `ROUND(1500,-2)` ) ) exp = `1500` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( run( `1.5 * 1000` ) ) exp = `1500` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( run( `0.000125 * 1` ) ) exp = `0.000125` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = CONV decfloat34( '-2.50' ) ) )
                                        exp = `-2.5` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = CONV decfloat34( '1.5E3' ) ) )
                                        exp = `1500` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = CONV decfloat34( '1.25E-4' ) ) )
                                        exp = `0.000125` ).
  ENDMETHOD.

  METHOD refs_doc_field.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_expr=>refs_doc_field( iv_expr = `doc.decision = 'R'` iv_field = `DECISION` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_expr=>refs_doc_field( iv_expr = `DECISION_LIMIT > 0` iv_field = `DECISION` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_expr=>refs_doc_field( iv_expr = `NOTE = 'DOC.DECISION'` iv_field = `DECISION` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_expr=>refs_doc_field( iv_expr = `DOC.DECISION_X = 1` iv_field = `DECISION` ) ).
    " Ayrıştırılamayan ifadede de belirteçler taranır (değerlendirme hatası loglansın).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_expr=>refs_doc_field( iv_expr = `DOC.DECISION = ` iv_field = `DECISION` ) ).
  ENDMETHOD.
ENDCLASS.
