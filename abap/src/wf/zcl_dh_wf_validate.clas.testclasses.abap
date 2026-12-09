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
ENDCLASS.
