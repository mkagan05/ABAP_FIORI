CLASS ltcl_graph DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS c_json RETURNING VALUE(rv) TYPE string.
    METHODS json_roundtrip FOR TESTING.
    METHODS outgoing_sorted_by_seq FOR TESTING.
    METHODS start_step_found FOR TESTING.
    METHODS duplicate_step_ids_dropped FOR TESTING.
    METHODS roundtrip_vars_and_expr FOR TESTING.
ENDCLASS.

CLASS ltcl_graph IMPLEMENTATION.
  METHOD c_json.
    rv =
      `{"steps":[{"id":"n1","kind":"start","name":"Belge yüklendi","x":40,"y":60},` &&
      `{"id":"n2","kind":"task","name":"İndeks kontrolü","assign":"role","role":"005056a0-1b2c-1ed0-a1b2-c3d4e5f60718",` &&
      `"sla":8,"slaAct":"n","decisions":"A,B","settings":"{\"x\":1}"},` &&
      `{"id":"n3","kind":"gateway","name":"Tutar > 50 mn UZS?"},{"id":"n4","kind":"end","name":"Arşivlendi"}],` &&
      `"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n3"},` &&
      `{"src":"n3","tgt":"n4","label":"Evet","cond":{"field":"WRBTR","op":"GT","low":"50000000"}},` &&
      `{"src":"n3","tgt":"n2","label":"İade","ret":true}]}`.
  ENDMETHOD.

  METHOD json_roundtrip.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( c_json( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_graph-steps ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_graph-edges ) exp = 4 ).
    DATA(ls_n2) = ls_graph-steps[ step_id = 'n2' ].
    cl_abap_unit_assert=>assert_equals( act = ls_n2-role_id exp = '005056A01B2C1ED0A1B2C3D4E5F60718' ).
    cl_abap_unit_assert=>assert_equals( act = ls_n2-sla_h exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = ls_n2-settings exp = `{"x":1}` ).
    DATA(ls_cond) = ls_graph-edges[ src = 'n3' tgt = 'n4' ].
    cl_abap_unit_assert=>assert_equals( act = ls_cond-c_op exp = 'GT' ).
    cl_abap_unit_assert=>assert_equals( act = ls_cond-seq exp = 3 ).
    cl_abap_unit_assert=>assert_true( ls_graph-edges[ src = 'n3' tgt = 'n2' ]-is_return ).

    DATA(ls_again) = zcl_dh_wf_graph=>from_json( zcl_dh_wf_graph=>to_json( ls_graph ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_again exp = ls_graph ).
  ENDMETHOD.

  METHOD outgoing_sorted_by_seq.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( c_json( ) ).
    " Sırayı tersine çevir: outgoing yine SEQ'e göre döner.
    ls_graph-edges[ src = 'n3' tgt = 'n4' ]-seq = 9.
    DATA(lt_out) = zcl_dh_wf_graph=>create( ls_graph )->outgoing( 'n3' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_out ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_out[ 1 ]-tgt exp = 'n2' ).
  ENDMETHOD.

  METHOD start_step_found.
    DATA(lo_graph) = zcl_dh_wf_graph=>create( zcl_dh_wf_graph=>from_json( c_json( ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_graph->start( )-step_id exp = 'n1' ).
    cl_abap_unit_assert=>assert_equals( act = lo_graph->step( 'n4' )-kind exp = 'end' ).
    cl_abap_unit_assert=>assert_initial( lo_graph->step( 'zz' ) ).
  ENDMETHOD.

  METHOD duplicate_step_ids_dropped.
    " Aynı kimlikli ya da kimliksiz adım tabloya iki kez yazılamaz (kaydetme aşamasında döküm olurdu): ilki kalır.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"n1","kind":"start","name":"A"},{"id":"n1","kind":"task","name":"B"},` &&
      `{"id":"","kind":"task","name":"C"},{"id":"n2","kind":"end","name":"D"}],"edges":[]}` ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_graph-steps ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_graph-steps[ step_id = 'n1' ]-name exp = 'A' ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( ls_graph-steps[ step_id = 'n2' ] ) ) ).
  ENDMETHOD.

  METHOD roundtrip_vars_and_expr.
    " vars, cond.expr ve err alanları okunur ve aynen geri yazılır.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"a","kind":"start"},{"id":"b","kind":"end"}],` &&
      `"vars":[{"name":"tutar","type":"N","init":"0","descr":"Tutar"}],` &&
      `"edges":[{"src":"a","tgt":"b","cond":{"expr":"TUTAR > 1000"},"err":true}]}` ).
    DATA(lo_graph) = zcl_dh_wf_graph=>create( ls_graph ).
    cl_abap_unit_assert=>assert_equals( act = lines( lo_graph->mt_vars ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lo_graph->mt_vars[ 1 ]-name exp = 'TUTAR' ).
    cl_abap_unit_assert=>assert_equals( act = lo_graph->mt_vars[ 1 ]-vtype exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = lo_graph->mt_vars[ 1 ]-init exp = `0` ).
    cl_abap_unit_assert=>assert_equals( act = ls_graph-edges[ 1 ]-c_expr exp = `TUTAR > 1000` ).
    cl_abap_unit_assert=>assert_true( ls_graph-edges[ 1 ]-is_error ).

    DATA(lv_json) = zcl_dh_wf_graph=>to_json( ls_graph ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_json exp = '*"vars":[{"name":"TUTAR"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_json exp = '*"expr":"TUTAR > 1000"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_json exp = '*"err":true*' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_graph=>from_json( lv_json ) exp = ls_graph ).
  ENDMETHOD.
ENDCLASS.
