CLASS ltcl_design DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS valid_json RETURNING VALUE(rv) TYPE string.
    METHODS version
      IMPORTING iv_flow   TYPE zdh_wf_id
                iv_ver    TYPE i
      RETURNING VALUE(rs) TYPE zdh_wf.
    METHODS step_count
      IMPORTING iv_flow   TYPE zdh_wf_id
                iv_ver    TYPE i
      RETURNING VALUE(rv) TYPE i.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS create_opens_draft_v1 FOR TESTING RAISING zcx_dh.
    METHODS create_existing_fails_094 FOR TESTING RAISING zcx_dh.
    METHODS save_graph_updates_draft FOR TESTING RAISING zcx_dh.
    METHODS save_graph_new_version_after_p FOR TESTING RAISING zcx_dh.
    METHODS publish_moves_old_to_o FOR TESTING RAISING zcx_dh.
    METHODS publish_with_errors_fails FOR TESTING RAISING zcx_dh.
    METHODS publish_without_draft_095 FOR TESTING RAISING zcx_dh.
    METHODS copy_creates_draft_v1 FOR TESTING RAISING zcx_dh.
    METHODS header_updates_latest FOR TESTING RAISING zcx_dh.
    METHODS vars_saved_and_copied FOR TESTING RAISING zcx_dh.
    METHODS publish_unknown_var_names_it FOR TESTING RAISING zcx_dh.
    METHODS teardown.
    "! valid_json'daki görev adımının yerine verilen adım (n2).
    METHODS json_with
      IMPORTING iv_step   TYPE string
      RETURNING VALUE(rv) TYPE string.
    METHODS publish_sap_needs_admin FOR TESTING RAISING zcx_dh.
    METHODS publish_assign_only_ok FOR TESTING RAISING zcx_dh.
    METHODS needs_admin_by_kind FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_design IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_WF' ) ( 'ZDH_WFT' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_VARDEF' ) ( 'ZDH_USER_PREF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_pref TYPE STANDARD TABLE OF zdh_user_pref WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_pref = VALUE #( ( uname = 'DESIGNER' lang = 'tr' ) ).
    go_env->insert_test_data( lt_pref ).
  ENDMETHOD.

  METHOD valid_json.
    rv = `{"steps":[{"id":"n1","kind":"start","name":"Başla"},` &&
         `{"id":"n2","kind":"task","name":"Onay","assign":"user","user":"CHECKER","sla":8},` &&
         `{"id":"n3","kind":"end","name":"Bitti"}],` &&
         `"edges":[{"src":"n1","tgt":"n2"},{"src":"n2","tgt":"n3"}]}`.
  ENDMETHOD.

  METHOD version.
    SELECT SINGLE * FROM zdh_wf WHERE flow_id = @iv_flow AND ver = @iv_ver INTO @rs.
  ENDMETHOD.

  METHOD step_count.
    SELECT COUNT(*) FROM zdh_wf_step WHERE flow_id = @iv_flow AND ver = @iv_ver INTO @rv.
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD create_opens_draft_v1.
    " Yeni akış: v1 taslak, kullanıcının dilinde ad, başlangıç → bitiş iskeleti.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'Sözleşme onayı' iv_doctypes = 'ZLG_CTR' iv_user = 'DESIGNER' ).
    DATA(ls_wf) = version( iv_flow = 'NEW1' iv_ver = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-owner exp = 'DESIGNER' ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-doctypes exp = 'ZLG_CTR' ).
    SELECT SINGLE name FROM zdh_wft WHERE flow_id = 'NEW1' AND lang = 'tr' INTO @DATA(lv_name).
    cl_abap_unit_assert=>assert_equals( act = lv_name exp = 'Sözleşme onayı' ).
    SELECT SINGLE name FROM zdh_wft WHERE flow_id = 'NEW1' AND lang = 'en' INTO @DATA(lv_en).
    cl_abap_unit_assert=>assert_equals( act = lv_en exp = 'Sözleşme onayı' msg = 'İngilizce yedek ad' ).
    cl_abap_unit_assert=>assert_equals( act = step_count( iv_flow = 'NEW1' iv_ver = 1 ) exp = 2 ).
  ENDMETHOD.

  METHOD create_existing_fails_094.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    TRY.
        zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'B' iv_user = 'DESIGNER' ).
        cl_abap_unit_assert=>fail( 'aynı kimlik ikinci kez oluşturuldu' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '094' ).
    ENDTRY.
  ENDMETHOD.

  METHOD save_graph_updates_draft.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    DATA(lv_ver) = zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'EDITOR' ).
    cl_abap_unit_assert=>assert_equals( act = lv_ver exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = step_count( iv_flow = 'NEW1' iv_ver = 1 ) exp = 3 ).
    SELECT COUNT(*) FROM zdh_wf_edge WHERE flow_id = 'NEW1' AND ver = 1 INTO @DATA(lv_edges).
    cl_abap_unit_assert=>assert_equals( act = lv_edges exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-changed_by exp = 'EDITOR' ).
  ENDMETHOD.

  METHOD save_graph_new_version_after_p.
    " Yayınlanmış sürüm değişmez: kayıt v2 taslağını açar, v1 adımları aynen kalır.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
    DATA(lv_ver) = zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1'
      iv_json = replace( val = valid_json( ) sub = `"name":"Onay"` with = `"name":"Müdür onayı"` )
      iv_user = 'DESIGNER' ).
    cl_abap_unit_assert=>assert_equals( act = lv_ver exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-status exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 2 )-status exp = 'D' ).
    SELECT SINGLE name FROM zdh_wf_step WHERE flow_id = 'NEW1' AND ver = 1 AND step_id = 'n2' INTO @DATA(lv_v1).
    cl_abap_unit_assert=>assert_equals( act = lv_v1 exp = 'Onay' ).
    SELECT SINGLE name FROM zdh_wf_step WHERE flow_id = 'NEW1' AND ver = 2 AND step_id = 'n2' INTO @DATA(lv_v2).
    cl_abap_unit_assert=>assert_equals( act = lv_v2 exp = 'Müdür onayı' ).
  ENDMETHOD.

  METHOD publish_moves_old_to_o.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-status exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 2 )-status exp = 'P' ).
  ENDMETHOD.

  METHOD publish_with_errors_fails.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_user = 'DESIGNER'
                                  iv_json = `{"steps":[{"id":"n1","kind":"start"},{"id":"n2","kind":"task",` &&
                                            `"assign":"user","user":"X"}],"edges":[{"src":"n1","tgt":"n2"}]}` ).
    TRY.
        zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
        cl_abap_unit_assert=>fail( 'hatalı akış yayınlandı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '080' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-status exp = 'D' ).
  ENDMETHOD.

  METHOD publish_without_draft_095.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
    TRY.
        zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
        cl_abap_unit_assert=>fail( 'taslaksız yayın kabul edildi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '095' ).
    ENDTRY.
  ENDMETHOD.

  METHOD copy_creates_draft_v1.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_doctypes = 'ZFI_INV' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>copy( iv_flow = 'NEW1' iv_new = 'NEW2' iv_name = 'Kopya' iv_user = 'OTHER' ).
    DATA(ls_wf) = version( iv_flow = 'NEW2' iv_ver = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-owner exp = 'OTHER' ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf-doctypes exp = 'ZFI_INV' ).
    cl_abap_unit_assert=>assert_equals( act = step_count( iv_flow = 'NEW2' iv_ver = 1 ) exp = 3 ).
    TRY.
        zcl_dh_wf_design=>copy( iv_flow = 'NONE' iv_new = 'NEW3' iv_name = 'X' iv_user = 'OTHER' ).
        cl_abap_unit_assert=>fail( 'olmayan akış kopyalandı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '096' ).
    ENDTRY.
  ENDMETHOD.

  METHOD header_updates_latest.
    " Ad tüm sürümler için ortak (ZDH_WFT); belge türleri son sürümde değişir.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>set_header( iv_flow = 'NEW1' iv_name = 'Yeni ad' iv_doctypes = 'ZFI_INV,ZFI_CRN' iv_user = 'DESIGNER' ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-doctypes exp = 'ZFI_INV,ZFI_CRN' ).
    SELECT SINGLE name FROM zdh_wft WHERE flow_id = 'NEW1' AND lang = 'tr' INTO @DATA(lv_name).
    cl_abap_unit_assert=>assert_equals( act = lv_name exp = 'Yeni ad' ).
  ENDMETHOD.
  METHOD vars_saved_and_copied.
    " Değişken tanımları sürümle yazılır, yeniden kaydedilince değişir, kopyada taşınır.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1' iv_user = 'DESIGNER'
      iv_json = replace( val = valid_json( ) sub = `"edges"`
                         with = `"vars":[{"name":"TUTAR","type":"N","init":"0"},{"name":"ISIM","type":"S"}],"edges"` ) ).
    SELECT COUNT(*) FROM zdh_wf_vardef WHERE flow_id = 'NEW1' AND ver = 1 INTO @DATA(lv_n).
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 2 ).
    zcl_dh_wf_design=>copy( iv_flow = 'NEW1' iv_new = 'COPY1' iv_name = 'C' iv_user = 'DESIGNER' ).
    SELECT COUNT(*) FROM zdh_wf_vardef WHERE flow_id = 'COPY1' AND ver = 1 INTO @lv_n.
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 2 ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_json = valid_json( ) iv_user = 'DESIGNER' ).
    SELECT COUNT(*) FROM zdh_wf_vardef WHERE flow_id = 'NEW1' AND ver = 1 INTO @lv_n.
    cl_abap_unit_assert=>assert_equals( act = lv_n exp = 0 ).
  ENDMETHOD.

  METHOD publish_unknown_var_names_it.
    " Yayın engeli iletisi değişken adını taşır (adım kimliğini değil).
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1' iv_user = 'DESIGNER'
      iv_json = replace( val = valid_json( ) sub = `{"src":"n1","tgt":"n2"}`
                         with = `{"src":"n1","tgt":"n2","cond":{"expr":"FOO > 1"}}` ) ).
    TRY.
        zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
        cl_abap_unit_assert=>fail( 'bilinmeyen değişkenli akış yayınlandı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '179' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = 'FOO' ).
    ENDTRY.
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD json_with.
    rv = replace( val  = valid_json( )
                  sub  = `{"id":"n2","kind":"task","name":"Onay","assign":"user","user":"CHECKER","sla":8}`
                  with = iv_step ).
  ENDMETHOD.

  METHOD publish_sap_needs_admin.
    " Buton atlatılıp doğrudan OData ile: yönetici olmayan sap (func dolu) adımlı taslağı yayınlayamaz (188).
    zcl_dh_auth=>set_admin_double( abap_false ).
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1' iv_user = 'DESIGNER'
      iv_json = json_with( `{"id":"n2","kind":"sap","name":"Kaydet","settings":"{\"func\":\"BAPI_X\"}"}` ) ).
    TRY.
        zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' ).
        cl_abap_unit_assert=>fail( 'yönetici olmayan sap adımlı akışı yayınladı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '188' ).
    ENDTRY.
    TRY.
        zcl_dh_wf_design=>check_publish( 'NEW1' ).
        cl_abap_unit_assert=>fail( 'eylem denetimi 188 vermedi' ).
      CATCH zcx_dh INTO lx.
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '188' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-status exp = 'D' ).
  ENDMETHOD.

  METHOD publish_assign_only_ok.
    " Atama ve ifadeli koşul serbest: yönetici olmayan yayınlar.
    zcl_dh_auth=>set_admin_double( abap_false ).
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1' iv_user = 'DESIGNER'
      iv_json = replace( val  = json_with( `{"id":"n2","kind":"assign","name":"Ata",` &&
                                           `"settings":"{\"lines\":[\"TUTAR = 5\"]}"}` )
                         sub  = `"edges"`
                         with = `"vars":[{"name":"TUTAR","type":"N","init":"0"}],"edges"` ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_design=>publish( iv_flow = 'NEW1' iv_user = 'DESIGNER' )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = version( iv_flow = 'NEW1' iv_ver = 1 )-status exp = 'P' ).
  ENDMETHOD.

  METHOD needs_admin_by_kind.
    " func'sız (eski) sap adımı atlanır: yönetici gerekmez; func dolu sap ve kod adımı gerekir.
    zcl_dh_wf_design=>create( iv_flow = 'NEW1' iv_name = 'A' iv_user = 'DESIGNER' ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_design=>needs_admin( 'NEW1' ) ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_user = 'DESIGNER'
                                  iv_json = json_with( `{"id":"n2","kind":"sap","settings":"{\"op\":\"inv\"}"}` ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_design=>needs_admin( 'NEW1' ) ).
    zcl_dh_wf_design=>save_graph( iv_flow = 'NEW1' iv_user = 'DESIGNER'
                                  iv_json = json_with( `{"id":"n2","kind":"sap","settings":"{\"func\":\"BAPI_X\"}"}` ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_design=>needs_admin( 'NEW1' ) ).
    zcl_dh_wf_design=>save_graph(
      iv_flow = 'NEW1' iv_user = 'DESIGNER'
      iv_json = json_with( `{"id":"n2","kind":"code","settings":"{\"class\":\"ZCL_DH_WF_ACT_SAMPLE\"}"}` ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_design=>needs_admin( 'NEW1' ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_design=>needs_admin( iv_flow = 'NEW1' iv_ver = 1 ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_design=>needs_admin( 'NONE' ) ).
  ENDMETHOD.
ENDCLASS.
