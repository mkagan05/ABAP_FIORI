CLASS ltcl_search DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: tt_doc   TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY,
           tt_index TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY,
           tt_vis   TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY,
           tt_mask  TYPE STANDARD TABLE OF zi_dh_usermaskedfield WITH EMPTY KEY.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS id IMPORTING iv_n TYPE i RETURNING VALUE(rv) TYPE zdh_uuid.
    "! iv_n belgesini oluşturur; iv_visible ise kullanıcıya görünür yapar.
    METHODS given_doc
      IMPORTING iv_n       TYPE i
                iv_visible TYPE abap_bool DEFAULT abap_true
                iv_title   TYPE string DEFAULT `Doc`
                iv_status  TYPE zdh_doc_status DEFAULT 'A'.
    METHODS given_index
      IMPORTING iv_n     TYPE i
                iv_field TYPE zdh_techname
                iv_value TYPE string.
    METHODS search
      IMPORTING is_request TYPE zcl_dh_search=>ty_request
      RETURNING VALUE(rt)  TYPE zcl_dh_search=>tt_results.
    METHODS no_role_returns_empty FOR TESTING.
    METHODS facet_counts_exclude_invisible FOR TESTING.
    METHODS search_turkish_case FOR TESTING.
    METHODS title_search_turkish_i FOR TESTING.
    METHODS index_filter_bt_numeric FOR TESTING.
    METHODS index_filter_injection_quoted FOR TESTING.
    METHODS trashed_excluded_by_default FOR TESTING.
    METHODS status_ranges FOR TESTING.
    METHODS no_match_is_empty FOR TESTING.
    METHODS long_number_no_dump FOR TESTING.
    METHODS folder_includes_subfolders FOR TESTING.
    METHODS parse_index_filter_json FOR TESTING.
    "! M7a: maskeli ya da gizli alanın değeri facet'te görünmez, aramada ve filtrede eşleşmez.
    METHODS masked_field_not_in_facets FOR TESTING.
    METHODS masked_field_not_searchable FOR TESTING.
    METHODS masked_field_not_filterable FOR TESTING.
    METHODS given_masked IMPORTING iv_field TYPE zdh_techname.
    "! M7d Ruling 2, 3, 10: işleçler, görüntü durumu, depo/sektör süzgeci, otomatik bağlantı, kaynak.
    METHODS filter_ne_gt_lt FOR TESTING.
    METHODS filter_bt_dates FOR TESTING.
    METHODS disp_status_order FOR TESTING.
    METHODS filter_repo_sector FOR TESTING.
    METHODS auto_link_by_meta FOR TESTING.
    METHODS source_sap_or_hub FOR TESTING.
    METHODS folder_without_v_empty FOR TESTING.
    METHODS order_by_created FOR TESTING.
    METHODS teardown.
    METHODS ids
      IMPORTING it        TYPE zcl_dh_search=>tt_results
      RETURNING VALUE(rt) TYPE string_table.
ENDCLASS.

CLASS ltcl_search IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_DTFLD' ) ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDER_DOC' )
      ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_DOCTYPETEXT' ) ( 'ZI_DH_ORGTEXT' ) ( 'ZI_DH_USERMASKEDFIELD' )
      ( 'ZDH_DOC_VER' ) ( 'ZDH_DOC_OBJ' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_WF_INST' ) ( 'ZDH_CAB_LVL' )
      ( 'ZDH_DTFLDT' ) ( 'ZI_DH_FOLDERTEXT' )
      ( 'ZDH_FOLDER_EFF' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_ROLE' ) ( 'ZDH_ROLE_APP' ) ( 'ZI_DH_ROLECOVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    go_env->clear_doubles( ).
    " Klasör testleri kabinet izni olmadan yönetici gibi çalışır (V denetimi: folder_without_v_empty).
    zcl_dh_auth=>set_admin_double( abap_true ).
    lt_fld = VALUE #( doctype = 'INVOICE'
      ( fieldname = 'CITY' ftype = 'C' flen = 60 searchable = abap_true facet = abap_true seq = 1 )
      ( fieldname = 'AMOUNT' ftype = 'N' flen = 15 seq = 2 )
      ( fieldname = 'DUE' ftype = 'D' flen = 8 seq = 3 )
      ( fieldname = 'CONTRACT' ftype = 'C' flen = 20 seq = 4 ) ).
    go_env->insert_test_data( lt_fld ).
  ENDMETHOD.

  METHOD id.
    rv = |{ iv_n WIDTH = 32 ALIGN = RIGHT PAD = '0' }|.
  ENDMETHOD.

  METHOD given_doc.
    DATA(lt_doc) = VALUE tt_doc( ( doc_id = id( iv_n ) doctype = 'INVOICE' title = iv_title
                                   title_s = zcl_dh_index_validator=>normalize_for_search( iv_title )
                                   status = iv_status cur_ver = 1 ) ).
    go_env->insert_test_data( lt_doc ).
    IF iv_visible = abap_true.
      DATA(lt_vis) = VALUE tt_vis( ( docid = id( iv_n ) uname = sy-uname ) ).
      go_env->insert_test_data( lt_vis ).
    ENDIF.
  ENDMETHOD.

  METHOD given_index.
    DATA(lt_index) = VALUE tt_index( ( doc_id = id( iv_n ) fieldname = iv_field value_c = iv_value
                                       value_s = zcl_dh_index_validator=>normalize_for_search( iv_value ) ) ).
    IF iv_field = 'AMOUNT'.
      lt_index[ 1 ]-value_n = iv_value.
    ELSEIF iv_field = 'DUE'.
      lt_index[ 1 ]-value_d = iv_value.
    ENDIF.
    go_env->insert_test_data( lt_index ).
  ENDMETHOD.

  METHOD search.
    rt = NEW zcl_dh_search( is_request )->find( ).
  ENDMETHOD.

  METHOD no_role_returns_empty.
    given_doc( iv_n = 1 iv_visible = abap_false ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_initial( NEW zcl_dh_search( VALUE #( ) )->facets( ) ).
  ENDMETHOD.

  METHOD facet_counts_exclude_invisible.
    DO 5 TIMES.
      given_doc( iv_n = sy-index iv_visible = xsdbool( sy-index <= 2 ) ).
      given_index( iv_n = sy-index iv_field = 'CITY' iv_value = `Taşkent` ).
    ENDDO.
    DATA(lt_facets) = NEW zcl_dh_search( VALUE #( ) )->facets( ).
    cl_abap_unit_assert=>assert_equals( act = lt_facets[ field = 'DOCTYPE' value = `INVOICE` ]-cnt exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_facets[ field = 'CITY' value = `TAŞKENT` ]-cnt exp = 2 ).
  ENDMETHOD.

  METHOD search_turkish_case.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'CITY' iv_value = `İstanbul` ).
    given_doc( 2 ).
    given_index( iv_n = 2 iv_field = 'CITY' iv_value = `Ankara` ).
    DATA(lt_hits) = search( VALUE #( search = `istanbul` ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
  ENDMETHOD.

  METHOD title_search_turkish_i.
    " Başlık veritabanının upper( ) işleviyle değil, indeksle aynı Türkçe kurala göre aranır:
    " küçük 'istanbul' başlığı 'İstanbul' aramasıyla bulunmalı.
    given_doc( iv_n = 1 iv_title = `istanbul ofisi kira sözleşmesi` ).
    given_doc( iv_n = 2 iv_title = `Ankara` ).
    DATA(lt_hits) = search( VALUE #( search = `İstanbul` ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
  ENDMETHOD.

  METHOD index_filter_bt_numeric.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'AMOUNT' iv_value = `50` ).
    given_doc( 2 ).
    given_index( iv_n = 2 iv_field = 'AMOUNT' iv_value = `150` ).
    given_doc( 3 ).
    given_index( iv_n = 3 iv_field = 'AMOUNT' iv_value = `1500` ).
    DATA(lt_hits) = search( VALUE #( index_filters = VALUE #(
                              ( field = 'AMOUNT' op = `BT` low = `100` high = `1000` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 2 ) ).
  ENDMETHOD.

  METHOD index_filter_injection_quoted.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'CITY' iv_value = `Ankara` ).
    DATA(lt_hits) = search( VALUE #( index_filters = VALUE #(
                              ( field = 'CITY' op = `EQ` low = `x' OR '1'='1` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
    " Bilinmeyen işleç de hiçbir şey döndürmez (kısa devre yok).
    lt_hits = search( VALUE #( index_filters = VALUE #( ( field = 'CITY' op = `OR 1=1` low = `x` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
    " Arama metnindeki joker ve tırnak karakterleri de veri olarak kalır.
    lt_hits = search( VALUE #( search = `%' OR '1'='1` ) ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
  ENDMETHOD.

  METHOD trashed_excluded_by_default.
    given_doc( 1 ).
    given_doc( iv_n = 2 iv_status = 'T' ).
    DATA(lt_hits) = search( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    lt_hits = search( VALUE #( status = 'T' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 2 ) ).
  ENDMETHOD.

  METHOD status_ranges.
    given_doc( 1 ).
    given_doc( iv_n = 2 iv_status = 'D' ).
    given_doc( iv_n = 3 iv_status = 'T' ).
    " Birden çok durum: hepsi aranır.
    DATA(lt_hits) = search( VALUE #( statuses = VALUE #( sign = 'I' option = 'EQ' ( low = 'A' ) ( low = 'T' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 2 ).
    " Yalnız hariç tutma: varsayılan kümeden (A, D) çıkarılır; çöp kutusu açılmaz.
    lt_hits = search( VALUE #( statuses = VALUE #( ( sign = 'E' option = 'EQ' low = 'D' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
    " Birden çok tür.
    lt_hits = search( VALUE #( doctypes = VALUE #( sign = 'I' option = 'EQ' ( low = 'INVOICE' ) ( low = 'CONTRACT' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 2 ).
    lt_hits = search( VALUE #( doctypes = VALUE #( ( sign = 'E' option = 'EQ' low = 'INVOICE' ) ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
  ENDMETHOD.

  METHOD no_match_is_empty.
    given_doc( 1 ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( no_match = abap_true ) ) ).
  ENDMETHOD.

  METHOD long_number_no_dump.
    given_doc( 1 ).
    " 21 haneden uzun sayı dönüştürülmeden elenir (taşma yok), sonuç boş.
    DATA(lt_hits) = search( VALUE #( index_filters = VALUE #(
      ( field = 'AMOUNT' op = `GT` low = `1234567890123456789012345` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
  ENDMETHOD.

  METHOD folder_includes_subfolders.
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_fd TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY.
    lt_folder = VALUE #( ( folder_id = id( 101 ) code = 'ROOT' )
                         ( folder_id = id( 102 ) parent_id = id( 101 ) code = 'SUB' )
                         ( folder_id = id( 103 ) code = 'OTHER' ) ).
    lt_fd = VALUE #( ( folder_id = id( 102 ) doc_id = id( 1 ) ) ( folder_id = id( 103 ) doc_id = id( 2 ) ) ).
    go_env->insert_test_data( lt_folder ).
    go_env->insert_test_data( lt_fd ).
    given_doc( 1 ).
    given_doc( 2 ).
    DATA(lt_hits) = search( VALUE #( folder_id = id( 101 ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
  ENDMETHOD.

  METHOD folder_without_v_empty.
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_fd TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY.
    lt_folder = VALUE #( ( folder_id = id( 101 ) code = 'ROOT' )
                         ( folder_id = id( 102 ) parent_id = id( 101 ) code = 'SUB' )
                         ( folder_id = id( 103 ) code = 'OTHER' ) ).
    lt_fd = VALUE #( ( folder_id = id( 102 ) doc_id = id( 1 ) ) ( folder_id = id( 103 ) doc_id = id( 2 ) ) ).
    go_env->insert_test_data( lt_folder ).
    go_env->insert_test_data( lt_fd ).
    given_doc( 1 ).
    given_doc( 2 ).
    " Kabinette V izni olmayan (yönetici değil, rol yok): kök ve alt klasör araması boş.
    zcl_dh_auth=>set_admin_double( abap_false ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( folder_id = id( 101 ) ) ) ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( folder_id = id( 102 ) ) ) ).
  ENDMETHOD.

  METHOD parse_index_filter_json.
    DATA(lt_filters) = zcl_dh_search=>parse_index_filter(
      `[{"field":"AMOUNT","op":"BT","low":"1","high":"9"}]` ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_filters ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_filters[ 1 ]-field exp = 'AMOUNT' ).
    cl_abap_unit_assert=>assert_equals( act = lt_filters[ 1 ]-high exp = `9` ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_search=>parse_index_filter( `not json` ) ).
  ENDMETHOD.
  METHOD given_masked.
    DATA(lt_mask) = VALUE tt_mask( ( uname = sy-uname doctype = 'INVOICE' fieldname = iv_field ) ).
    go_env->insert_test_data( lt_mask ).
  ENDMETHOD.

  METHOD masked_field_not_in_facets.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'CITY' iv_value = `Taşkent` ).
    given_masked( 'CITY' ).
    DATA(lt_facets) = NEW zcl_dh_search( VALUE #( ) )->facets( ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_facets[ field = 'CITY' ] ) ) ).
  ENDMETHOD.

  METHOD masked_field_not_searchable.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'CITY' iv_value = `Taşkent` ).
    given_masked( 'CITY' ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( search = `taşkent` ) ) ).
  ENDMETHOD.

  METHOD masked_field_not_filterable.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'AMOUNT' iv_value = `150` ).
    given_masked( 'AMOUNT' ).
    cl_abap_unit_assert=>assert_initial( search( VALUE #( index_filters = VALUE #(
                                           ( field = 'AMOUNT' op = `BT` low = `100` high = `1000` ) ) ) ) ).
  ENDMETHOD.

  METHOD order_by_created.
    " 1: önce oluşturuldu, en son değişti; 2: sonra oluşturuldu, daha önce değişti.
    DATA(lt_doc) = VALUE tt_doc( ( doc_id = id( 1 ) doctype = 'INVOICE' title = `A` status = 'A' cur_ver = 1
                                   created_at = 20260101000000 changed_at = 20260301000000 )
                                 ( doc_id = id( 2 ) doctype = 'INVOICE' title = `B` status = 'A' cur_ver = 1
                                   created_at = 20260201000000 changed_at = 20260201000000 ) ).
    go_env->insert_test_data( lt_doc ).
    DATA(lt_vis) = VALUE tt_vis( ( docid = id( 1 ) uname = sy-uname ) ( docid = id( 2 ) uname = sy-uname ) ).
    go_env->insert_test_data( lt_vis ).
    " Varsayılan: son değişiklik, yeniden eskiye.
    DATA(lt_hits) = search( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
    " $orderby=CreatedAt desc: oluşturma tarihi, yeniden eskiye.
    lt_hits = search( VALUE #( sort_by = 'C' ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 2 ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 2 ]-doc_id exp = id( 1 ) ).
    " $orderby=CreatedAt asc.
    lt_hits = search( VALUE #( sort_by = 'C' sort_asc = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = id( 1 ) ).
  ENDMETHOD.

  METHOD ids.
    LOOP AT it INTO DATA(ls).
      APPEND |{ ls-doc_id }| TO rt.
    ENDLOOP.
    SORT rt.
  ENDMETHOD.

  METHOD filter_ne_gt_lt.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'AMOUNT' iv_value = `100` ).
    given_doc( 2 ).
    given_index( iv_n = 2 iv_field = 'AMOUNT' iv_value = `200` ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
      act = ids( search( VALUE #( index_filters = VALUE #( ( field = 'AMOUNT' op = `GT` low = `150` ) ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 1 ) }| ) )
      act = ids( search( VALUE #( index_filters = VALUE #( ( field = 'AMOUNT' op = `LT` low = `150` ) ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
      act = ids( search( VALUE #( index_filters = VALUE #( ( field = 'AMOUNT' op = `NE` low = `100` ) ) ) ) ) ).
  ENDMETHOD.

  METHOD filter_bt_dates.
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'DUE' iv_value = `20261201` ).
    given_doc( 2 ).
    given_index( iv_n = 2 iv_field = 'DUE' iv_value = `20261215` ).
    " İstemci YYYYMMDD gönderir; eski YYYY-AA-GG biçimi de kabul edilir.
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
      act = ids( search( VALUE #( index_filters = VALUE #(
                   ( field = 'DUE' op = `BT` low = `20261205` high = `20261231` ) ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
      act = ids( search( VALUE #( index_filters = VALUE #(
                   ( field = 'DUE' op = `GE` low = `2026-12-05` ) ) ) ) ) ).
  ENDMETHOD.

  METHOD disp_status_order.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    given_doc( iv_n = 1 iv_status = 'D' ).
    given_doc( 2 ).
    given_doc( 3 ).
    given_doc( 4 ).
    " 2: çalışan örnek; 3: son örnek reddedildi; 4: eski ret, sonra tamamlandı.
    lt_inst = VALUE #( ( inst_id = id( 201 ) doc_id = id( 2 ) status = 'R' started_at = 2 )
                       ( inst_id = id( 301 ) doc_id = id( 3 ) status = 'C' started_at = 1 )
                       ( inst_id = id( 302 ) doc_id = id( 3 ) status = 'J' started_at = 2 )
                       ( inst_id = id( 401 ) doc_id = id( 4 ) status = 'J' started_at = 1 )
                       ( inst_id = id( 402 ) doc_id = id( 4 ) status = 'C' started_at = 2 ) ).
    go_env->insert_test_data( lt_inst ).
    " Varsayılan süzgeç taslağı da getirir (etkin + taslak).
    DATA(lt_hits) = search( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 1 ) ]-disp_status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 2 ) ]-disp_status exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 3 ) ]-disp_status exp = 'J' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 4 ) ]-disp_status exp = 'A' ).
    " DispStatus süzgeci sunucuda.
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 3 ) }| ) )
                                        act = ids( search( VALUE #( disp_status = 'J' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
                                        act = ids( search( VALUE #( disp_status = 'F' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 4 ) }| ) )
                                        act = ids( search( VALUE #( disp_status = 'A' ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 1 ) }| ) )
                                        act = ids( search( VALUE #( disp_status = 'D' ) ) ) ).
  ENDMETHOD.

  METHOD filter_repo_sector.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_doc TYPE tt_doc.
    DATA lt_vis TYPE tt_vis.
    " S1 > U1, S2 > U2; belge 1 U1'de (depo CS), belge 2 U2'de (depo AR).
    lt_org = VALUE #( ( org_id = id( 901 ) code = 'S1' kind = 'S' ) ( org_id = id( 911 ) parent_id = id( 901 ) code = 'U1' kind = 'U' )
                      ( org_id = id( 902 ) code = 'S2' kind = 'S' ) ( org_id = id( 912 ) parent_id = id( 902 ) code = 'U2' kind = 'U' ) ).
    lt_flat = VALUE #( ( ancestor_id = id( 901 ) org_id = id( 901 ) depth = 0 ) ( ancestor_id = id( 901 ) org_id = id( 911 ) depth = 1 )
                       ( ancestor_id = id( 911 ) org_id = id( 911 ) depth = 0 )
                       ( ancestor_id = id( 902 ) org_id = id( 902 ) depth = 0 ) ( ancestor_id = id( 902 ) org_id = id( 912 ) depth = 1 )
                       ( ancestor_id = id( 912 ) org_id = id( 912 ) depth = 0 ) ).
    lt_doc = VALUE #( doctype = 'INVOICE' status = 'A' cur_ver = 1
                      ( doc_id = id( 1 ) title = 'A' org_id = id( 911 ) ) ( doc_id = id( 2 ) title = 'B' org_id = id( 912 ) ) ).
    lt_vis = VALUE #( ( docid = id( 1 ) uname = sy-uname ) ( docid = id( 2 ) uname = sy-uname ) ).
    lt_ver = VALUE #( ver_no = 1 ( doc_id = id( 1 ) repo_id = 'CS' file_name = 'a.pdf' file_size = 2048 )
                                 ( doc_id = id( 2 ) repo_id = 'AR' file_name = 'b.docx' file_size = 10 ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_ver ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 2 ) }| ) )
                                        act = ids( search( VALUE #( sector_id = id( 902 ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 1 ) }| ) )
                                        act = ids( search( VALUE #( repo_id = 'CS' ) ) ) ).
    DATA(lt_cs) = search( VALUE #( repo_id = 'CS' ) ).
    DATA(ls_hit) = lt_cs[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_hit-sector_id exp = id( 901 ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_hit-file_format exp = `PDF` ).
    cl_abap_unit_assert=>assert_equals( act = ls_hit-file_size exp = 2048 ).
    cl_abap_unit_assert=>assert_equals( act = ls_hit-repo_id exp = 'CS' ).
  ENDMETHOD.

  METHOD auto_link_by_meta.
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_lvl TYPE STANDARD TABLE OF zdh_cab_lvl WITH EMPTY KEY.
    DATA lt_txt TYPE STANDARD TABLE OF zdh_dtfldt WITH EMPTY KEY.
    DATA lt_ftext TYPE STANDARD TABLE OF zi_dh_foldertext WITH EMPTY KEY.
    lt_lvl = VALUE #( ( tpl_id = id( 800 ) seq = 1 lvl_name = 'Sözleşme' meta = `Sözleşme no;Karşı taraf`
                        sap_match = abap_true ) ).
    lt_folder = VALUE #( ( folder_id = id( 101 ) tpl_id = id( 800 ) lvl_seq = 0 code = 'K' )
                         ( folder_id = id( 102 ) parent_id = id( 101 ) tpl_id = id( 800 ) lvl_seq = 1 code = 'S'
                           meta = `{"Sözleşme no":"SZL-1","Karşı taraf":"Acme"}` ) ).
    lt_txt = VALUE #( ( doctype = 'INVOICE' fieldname = 'CONTRACT' lang = 'tr' text = 'Sözleşme no' ) ).
    lt_ftext = VALUE #( ( FolderId = id( 102 ) Text = 'SZL-1 Acme' ) ).
    go_env->insert_test_data( lt_lvl ).
    go_env->insert_test_data( lt_folder ).
    go_env->insert_test_data( lt_txt ).
    go_env->insert_test_data( lt_ftext ).
    given_doc( 1 ).
    given_index( iv_n = 1 iv_field = 'CONTRACT' iv_value = `szl-1` ).
    given_doc( 2 ).
    given_index( iv_n = 2 iv_field = 'CONTRACT' iv_value = `SZL-2` ).
    DATA(lt_hits) = search( VALUE #( folder_id = id( 101 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( |{ id( 1 ) }| ) ) act = ids( lt_hits ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-folder_text exp = `SZL-1 Acme` ).
  ENDMETHOD.

  METHOD source_sap_or_hub.
    DATA lt_obj TYPE STANDARD TABLE OF zdh_doc_obj WITH EMPTY KEY.
    given_doc( 1 ).
    given_doc( 2 ).
    lt_obj = VALUE #( ( doc_id = id( 1 ) bo_type = 'BUS2081' bo_key = '5100000123 2026' ) ).
    go_env->insert_test_data( lt_obj ).
    DATA(lt_hits) = search( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 1 ) ]-source exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 1 ) ]-sap_obj exp = 'BUS2081' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 1 ) ]-obj_key exp = '5100000123 2026' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ doc_id = id( 2 ) ]-source exp = 'H' ).
  ENDMETHOD.
ENDCLASS.
