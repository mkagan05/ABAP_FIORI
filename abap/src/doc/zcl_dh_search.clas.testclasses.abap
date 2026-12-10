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
    METHODS folder_includes_subfolders FOR TESTING.
    METHODS parse_index_filter_json FOR TESTING.
    "! M7a: maskeli ya da gizli alanın değeri facet'te görünmez, aramada ve filtrede eşleşmez.
    METHODS masked_field_not_in_facets FOR TESTING.
    METHODS masked_field_not_searchable FOR TESTING.
    METHODS masked_field_not_filterable FOR TESTING.
    METHODS given_masked IMPORTING iv_field TYPE zdh_techname.
ENDCLASS.

CLASS ltcl_search IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_DTFLD' ) ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDER_DOC' )
      ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_DOCTYPETEXT' ) ( 'ZI_DH_ORGTEXT' ) ( 'ZI_DH_USERMASKEDFIELD' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_fld = VALUE #( doctype = 'INVOICE'
      ( fieldname = 'CITY' ftype = 'C' flen = 60 searchable = abap_true facet = abap_true seq = 1 )
      ( fieldname = 'AMOUNT' ftype = 'N' flen = 15 seq = 2 ) ).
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
ENDCLASS.
