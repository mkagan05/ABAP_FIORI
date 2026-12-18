CLASS ltcl_validate DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS wf01 RETURNING VALUE(rs) TYPE zcl_dh_wf_graph=>ty_graph.
    METHODS has
      IMPORTING it_issues TYPE zcl_dh_wf_validate=>tt_issue
                iv_msgno  TYPE symsgno
                iv_step   TYPE csequence OPTIONAL
      RETURNING VALUE(rv) TYPE abap_bool.
    METHODS prototype_wf01_warnings_only FOR TESTING.
    METHODS single_start FOR TESTING.
    METHODS missing_end FOR TESTING.
    METHODS step_without_exit FOR TESTING.
    METHODS unreachable_step FOR TESTING.
    METHODS gateway_without_condition FOR TESTING.
    METHODS task_without_assignment FOR TESTING.
    METHODS esign_with_provider_ok FOR TESTING.
    METHODS two_unconditional_edges FOR TESTING.
    METHODS bad_var_name FOR TESTING.
    METHODS expr_unknown_var FOR TESTING.
    METHODS bad_var_init FOR TESTING.
ENDCLASS.

CLASS ltcl_validate IMPLEMENTATION.
  METHOD wf01.
    " Prototip "Gelen fatura onayı" (D.nodes / D.edges).
    rs = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"n1","kind":"start","name":"Belge yüklendi"},` &&
      `{"id":"n2","kind":"task","name":"İndeks kontrolü","assign":"role","role":"000000000000000000000000000000C1","sla":8},` &&
      `{"id":"n3","kind":"gateway","name":"Tutar > 50 mn UZS?"},` &&
      `{"id":"n4","kind":"task","name":"Birim müdürü onayı","assign":"unitmgr","sla":16},` &&
      `{"id":"n5","kind":"parallel","name":"Müdür + finans direktörü","assign":"role","role":"000000000000000000000000000000C2","rule":"all","sla":24},` &&
      `{"id":"n6","kind":"esign","name":"E-imza","sla":8},` &&
      `{"id":"n7","kind":"sap","name":"SAP: faturayı kaydet"},` &&
      `{"id":"n8","kind":"end","name":"Arşivlendi"}],` &&
      `"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n3"},` &&
      `{"src":"n3","tgt":"n5","label":"Evet","cond":{"field":"WRBTR","op":"GT","low":"50000000"}},` &&
      `{"src":"n3","tgt":"n4","label":"Hayır"},{"src":"n4","tgt":"n6"},{"src":"n5","tgt":"n6"},` &&
      `{"src":"n6","tgt":"n7"},{"src":"n7","tgt":"n8"},{"src":"n4","tgt":"n2","label":"İade","ret":true}]}` ).
  ENDMETHOD.

  METHOD has.
    rv = xsdbool( line_exists( it_issues[ msgno = iv_msgno ] )
                  AND ( iv_step IS INITIAL OR line_exists( it_issues[ msgno = iv_msgno step_id = iv_step ] ) ) ).
  ENDMETHOD.

  METHOD prototype_wf01_warnings_only.
    " Prototip "0 hata, 1 uyarı (e-imza)" der; SAP adımı da M2'de çalışmadığı için ikinci uyarı (Ruling 2).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( wf01( ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_issues[ severity = 'E' ] ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_issues ) exp = 2 ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '085' iv_step = 'n6' ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '086' iv_step = 'n7' ) ).
  ENDMETHOD.

  METHOD single_start.
    DATA(ls_graph) = wf01( ).
    ls_graph-steps[ step_id = 'n2' ]-kind = 'start'.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '079' ) ).
  ENDMETHOD.

  METHOD missing_end.
    DATA(ls_graph) = wf01( ).
    ls_graph-steps[ step_id = 'n8' ]-kind = 'mail'.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '080' ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '081' iv_step = 'n8' ) ).
  ENDMETHOD.

  METHOD step_without_exit.
    DATA(ls_graph) = wf01( ).
    DELETE ls_graph-edges WHERE src = 'n6'.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '081' iv_step = 'n6' ) ).
  ENDMETHOD.

  METHOD unreachable_step.
    DATA(ls_graph) = wf01( ).
    DELETE ls_graph-edges WHERE tgt = 'n4' AND src = 'n3'.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '082' iv_step = 'n4' ) ).
  ENDMETHOD.

  METHOD gateway_without_condition.
    " Bir koşulsuz dal varsayılandır; iki koşulsuz dal hatadır.
    DATA(ls_graph) = wf01( ).
    cl_abap_unit_assert=>assert_false( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '083' ) ).
    CLEAR: ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_field, ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_op.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '083' iv_step = 'n3' ) ).
  ENDMETHOD.

  METHOD task_without_assignment.
    DATA(ls_graph) = wf01( ).
    CLEAR ls_graph-steps[ step_id = 'n5' ]-role_id.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '084' iv_step = 'n5' ) ).
  ENDMETHOD.

  METHOD esign_with_provider_ok.
    DATA(ls_graph) = wf01( ).
    ls_graph-steps[ step_id = 'n6' ]-settings = `{"provider":"EIMZO","format":"PAdES-LT"}`.
    cl_abap_unit_assert=>assert_false( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '085' ) ).
  ENDMETHOD.

  METHOD two_unconditional_edges.
    " İade ve hata kenarları sayılmaz; ifadeli kenar koşulludur.
    DATA(ls_graph) = wf01( ).
    APPEND VALUE #( src = 'n6' tgt = 'n8' is_error = abap_true ) TO ls_graph-edges.
    APPEND VALUE #( src = 'n2' tgt = 'n4' c_expr = `DOC.DOCTYPE = 'X'` ) TO ls_graph-edges.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_false( has( it_issues = lt_issues iv_msgno = '183' ) ).
    CLEAR ls_graph-edges[ src = 'n2' tgt = 'n4' ]-c_expr.
    lt_issues = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '183' iv_step = 'n2' ) ).
    cl_abap_unit_assert=>assert_false( has( it_issues = lt_issues iv_msgno = '183' iv_step = 'n6' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_issues[ msgno = '183' ] ) exp = '*n2*' ).
    " Geçitte ifadeli dal koşulludur: 083 yok.
    ls_graph = wf01( ).
    ls_graph-edges[ src = 'n3' tgt = 'n5' ] = VALUE #( BASE ls_graph-edges[ src = 'n3' tgt = 'n5' ]
                                                      c_field = '' c_op = '' c_expr = `IDX.WRBTR > 5` ).
    cl_abap_unit_assert=>assert_false( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '083' ) ).
  ENDMETHOD.

  METHOD bad_var_name.
    DATA(ls_graph) = wf01( ).
    ls_graph-vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ( name = '1ABC' vtype = 'S' ) ( name = 'AND' vtype = 'S' )
                             ( name = 'A_1' vtype = 'B' ) ( name = 'DOC' vtype = 'S' ) ).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    DATA(lt_180) = VALUE zcl_dh_wf_validate=>tt_issue( FOR i IN lt_issues WHERE ( msgno = '180' ) ( i ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_180 ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_180[ 1 ]-severity exp = 'E' ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_180[ 1 ] ) exp = '*1ABC*' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_validate=>to_exception( lt_180[ 1 ] )->if_t100_dyn_msg~msgv1 exp = '1ABC' ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_180[ 2 ] ) exp = '*AND*' ).
  ENDMETHOD.

  METHOD expr_unknown_var.
    DATA(ls_graph) = wf01( ).
    ls_graph-vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ).
    ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_expr = `TUTAR > 5 AND FOO = 1`.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '179' iv_step = 'n3' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '179' ]-severity exp = 'E' ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_issues[ msgno = '179' ] ) exp = '*FOO*' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '179' ]-v1 exp = 'FOO' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_validate=>to_exception( lt_issues[ msgno = '179' ] )->if_t100_dyn_msg~msgv1
                                        exp = 'FOO' ).
    " Sözdizimi hatası 178, bilinmeyen fonksiyon 193.
    ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_expr = `TUTAR >`.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '178' iv_step = 'n3' ) ).
    ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_expr = `BAR(TUTAR) = 1`.
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '193' iv_step = 'n3' ) ).
    ls_graph-edges[ src = 'n3' tgt = 'n5' ]-c_expr = `TUTAR > 5`.
    lt_issues = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_issues[ severity = 'E' ] ) ) ).
  ENDMETHOD.

  METHOD bad_var_init.
    " Başlangıç değeri tipe uymuyor: 192.
    DATA(ls_graph) = wf01( ).
    ls_graph-vars = VALUE #( ( name = 'TUTAR' vtype = 'N' init = `abc` ) ( name = 'TARIH' vtype = 'D' init = `20261231` ) ).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_validate=>tt_issue(
                                                       FOR i IN lt_issues WHERE ( msgno = '192' ) ( i ) ) )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_issues[ msgno = '192' ] ) exp = '*TUTAR*' ).
  ENDMETHOD.
ENDCLASS.
