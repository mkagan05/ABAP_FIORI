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

CLASS ltcl_validate DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS sys_graph
      IMPORTING iv_kind         TYPE csequence
                iv_settings     TYPE string
      RETURNING VALUE(rs)       TYPE zcl_dh_wf_graph=>ty_graph.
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
    METHODS func_not_allowed FOR TESTING.
    METHODS func_allowed_mapped_ok FOR TESTING.
    METHODS mandatory_param_unmapped FOR TESTING.
    METHODS class_not_allowed FOR TESTING.
    METHODS class_empty_is_185 FOR TESTING.
    METHODS class_mandatory_unmapped FOR TESTING.
    METHODS branch_without_error_edge FOR TESTING.
    METHODS in_expr_and_out_var FOR TESTING.
    METHODS assign_line_syntax FOR TESTING.
    METHODS assign_unknown_target FOR TESTING.
    METHODS legacy_sap_empty_func_ok FOR TESTING.
ENDCLASS.

CLASS ltcl_validate IMPLEMENTATION.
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
    lt_func = VALUE #( ( funcname = 'Z_DH_ON' active = abap_true ) ).
    go_env->insert_test_data( lt_func ).
    lt_act = VALUE #( ( classname = 'ZCL_DH_WF_ACT_SAMPLE' active = abap_true ) ).
    go_env->insert_test_data( lt_act ).
    DATA(lo_reader) = NEW ltd_reader( ).
    lo_reader->mt_func = VALUE #( ( func = 'Z_DH_ON'
                                    params = VALUE #( ( name = `ORDER_NO` kind = 'I' typename = `CHAR10` )
                                                      ( name = `NOTE` kind = 'I' typename = `CHAR10` optional = abap_true )
                                                      ( name = `RESULT` kind = 'E' typename = `CHAR10` ) ) ) ).
    zcl_dh_wf_iface=>set_test_reader( lo_reader ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_iface=>set_test_reader( ).
  ENDMETHOD.

  METHOD sys_graph.
    " wf01'in n7 adımı verilen türde ve ayarla.
    rs = wf01( ).
    rs-steps[ step_id = 'n7' ]-kind = iv_kind.
    rs-steps[ step_id = 'n7' ]-settings = iv_settings.
  ENDMETHOD.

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

  METHOD func_not_allowed.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( sys_graph( iv_kind = 'sap' iv_settings = `{"func":"Z_DH_OTHER"}` ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '184' iv_step = 'n7' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '184' ]-v1 exp = 'Z_DH_OTHER' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '184' ]-severity exp = 'E' ).
  ENDMETHOD.

  METHOD func_allowed_mapped_ok.
    DATA(lt_issues) = zcl_dh_wf_validate=>check(
      sys_graph( iv_kind = 'sap' iv_settings = `{"func":"z_dh_on","in":[{"param":"order_no","expr":"'A'"}]}` ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_issues[ severity = 'E' ] ) ) ).
  ENDMETHOD.

  METHOD mandatory_param_unmapped.
    " ORDER_NO zorunlu girdi; NOTE isteğe bağlı, RESULT çıktı: yalnız ORDER_NO için 186.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( sys_graph( iv_kind = 'sap' iv_settings = `{"func":"Z_DH_ON"}` ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_validate=>tt_issue(
                                                       FOR i IN lt_issues WHERE ( msgno = '186' ) ( i ) ) )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '186' ]-v1 exp = 'ORDER_NO' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '186' ]-v2 exp = 'n7' ).
    cl_abap_unit_assert=>assert_char_cp( act = zcl_dh_wf_validate=>text( lt_issues[ msgno = '186' ] ) exp = '*ORDER_NO*n7*' ).
  ENDMETHOD.

  METHOD class_not_allowed.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( sys_graph( iv_kind = 'code' iv_settings = `{"class":"ZCL_DH_WF_NOPE"}` ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '185' iv_step = 'n7' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '185' ]-v1 exp = 'ZCL_DH_WF_NOPE' ).
  ENDMETHOD.

  METHOD class_empty_is_185.
    " Boş sınıflı kod adımı reddedilir (sap'taki boş func'ın tersine).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( sys_graph( iv_kind = 'code' iv_settings = `{}` ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '185' iv_step = 'n7' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '185' ]-v1 exp = '?' ).
  ENDMETHOD.

  METHOD class_mandatory_unmapped.
    " ZCL_DH_WF_ACT_SAMPLE: A, B zorunlu girdi; yalnız A eşli → B için 186.
    DATA(lt_issues) = zcl_dh_wf_validate=>check(
      sys_graph( iv_kind = 'code'
                 iv_settings = `{"class":"ZCL_DH_WF_ACT_SAMPLE","in":[{"param":"a","expr":"1"}],"out":[]}` ) ).
    cl_abap_unit_assert=>assert_false( has( it_issues = lt_issues iv_msgno = '185' ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_validate=>tt_issue(
                                                       FOR i IN lt_issues WHERE ( msgno = '186' ) ( i ) ) )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '186' ]-v1 exp = 'B' ).
  ENDMETHOD.

  METHOD branch_without_error_edge.
    DATA(ls_graph) = sys_graph( iv_kind = 'sap'
                                iv_settings = `{"func":"Z_DH_ON","onError":"branch","in":[{"param":"ORDER_NO","expr":"1"}]}` ).
    cl_abap_unit_assert=>assert_true( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '187' iv_step = 'n7' ) ).
    APPEND VALUE #( src = 'n7' tgt = 'n8' is_error = abap_true ) TO ls_graph-edges.
    cl_abap_unit_assert=>assert_false( has( it_issues = zcl_dh_wf_validate=>check( ls_graph ) iv_msgno = '187' ) ).
  ENDMETHOD.

  METHOD in_expr_and_out_var.
    DATA(ls_graph) = sys_graph(
      iv_kind = 'sap'
      iv_settings = `{"func":"Z_DH_ON","returnVar":"RC","in":[{"param":"ORDER_NO","expr":"FOO + 1"},` &&
                    `{"param":"NOTE","expr":"1 +"}],"out":[{"param":"RESULT","var":"SONUC"}]}` ).
    ls_graph-vars = VALUE #( ( name = 'SONUC' vtype = 'S' ) ).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    " FOO tanımsız, "1 +" sözdizimi hatası, RC tanımsız çıktı değişkeni.
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '179' iv_step = 'n7' ) ).
    cl_abap_unit_assert=>assert_true( has( it_issues = lt_issues iv_msgno = '178' iv_step = 'n7' ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_issues[ msgno = '179' v1 = 'RC' ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_issues[ msgno = '179' v1 = 'SONUC' ] ) ) ).
  ENDMETHOD.

  METHOD assign_line_syntax.
    DATA(ls_graph) = sys_graph( iv_kind = 'assign' iv_settings = `{"lines":["TUTAR 5","TUTAR = 1 +"]}` ).
    ls_graph-vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    " İlk satırda = yok, ikincide ifade bozuk: ikisi de 178.
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_validate=>tt_issue(
                                                       FOR i IN lt_issues WHERE ( msgno = '178' AND step_id = 'n7' ) ( i ) ) )
                                        exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ msgno = '178' ]-severity exp = 'E' ).
  ENDMETHOD.

  METHOD assign_unknown_target.
    DATA(ls_graph) = sys_graph( iv_kind = 'assign' iv_settings = `{"lines":["YOK = 1","1X = 2","TUTAR = TUTAR + 1"]}` ).
    ls_graph-vars = VALUE #( ( name = 'TUTAR' vtype = 'N' ) ).
    DATA(lt_issues) = zcl_dh_wf_validate=>check( ls_graph ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_issues[ msgno = '179' v1 = 'YOK' ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_issues[ msgno = '180' v1 = '1X' ] ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( VALUE zcl_dh_wf_validate=>tt_issue(
                                                       FOR i IN lt_issues WHERE ( severity = 'E' ) ( i ) ) )
                                        exp = 2 ).
  ENDMETHOD.

  METHOD legacy_sap_empty_func_ok.
    " func'sız sap adımı eskisi gibi atlanır: hata yok, yalnız 086 uyarısı.
    DATA(lt_issues) = zcl_dh_wf_validate=>check( sys_graph( iv_kind = 'sap' iv_settings = `` ) ).
    cl_abap_unit_assert=>assert_false( has( it_issues = lt_issues iv_msgno = '184' ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_issues[ severity = 'E' ] ) ) ).
  ENDMETHOD.
ENDCLASS.
