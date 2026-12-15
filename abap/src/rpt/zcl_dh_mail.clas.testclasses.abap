CLASS ltcl_mail DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS volume_rows
      IMPORTING iv_count  TYPE i
      RETURNING VALUE(rt) TYPE zcl_dh_report=>tt_volume.
    METHODS subject_has_report_title FOR TESTING.
    METHODS body_lists_at_most_20_rows FOR TESTING.
    METHODS body_has_link FOR TESTING.
    METHODS html_escapes_values FOR TESTING.
    METHODS due_subs_match_weekday_hour FOR TESTING.
    METHODS filter_string_parsed FOR TESTING.
    METHODS filter_hyphen_guid FOR TESTING.
ENDCLASS.

CLASS ltcl_mail IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_RPT_SUB' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD volume_rows.
    DO iv_count TIMES.
      APPEND VALUE #( month = '202611' repo_id = 'Z1' doctype = |T{ sy-index }| doc_count = sy-index ) TO rt.
    ENDDO.
  ENDMETHOD.

  METHOD subject_has_report_title.
    DATA(ls_mail) = zcl_dh_mail=>build_report_mail( is_sub   = VALUE #( report = 'VOLUME' )
                                                    it_data  = volume_rows( 1 )
                                                    iv_link  = `https://dochub.example/#reports?r=VOLUME`
                                                    iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = `DocHub report: Monthly document intake` ).
  ENDMETHOD.

  METHOD body_lists_at_most_20_rows.
    " Başlık satırı + en çok 20 veri satırı; kalan sayısı belirtilir.
    DATA(ls_mail) = zcl_dh_mail=>build_report_mail( is_sub   = VALUE #( report = 'VOLUME' )
                                                    it_data  = volume_rows( 25 )
                                                    iv_link  = `https://dochub.example/`
                                                    iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = count( val = ls_mail-body sub = `<tr>` ) exp = 21 ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_mail-body exp = `*First 20 of 25 rows*` ).
  ENDMETHOD.

  METHOD body_has_link.
    DATA(ls_mail) = zcl_dh_mail=>build_report_mail( is_sub   = VALUE #( report = 'VOLUME' )
                                                    it_data  = volume_rows( 1 )
                                                    iv_link  = `https://dochub.example/#reports?r=VOLUME`
                                                    iv_langu = 'E' ).
    " CP kalıbında # kaçış karakteri olduğundan contains.
    cl_abap_unit_assert=>assert_true(
      xsdbool( contains( val = ls_mail-body sub = `href="https://dochub.example/#reports?r=VOLUME"` ) ) ).
  ENDMETHOD.

  METHOD html_escapes_values.
    DATA(lt_rows) = volume_rows( 1 ).
    lt_rows[ 1 ]-doctype = '<script>'.
    DATA(ls_mail) = zcl_dh_mail=>build_report_mail( is_sub   = VALUE #( report = 'VOLUME' )
                                                    it_data  = lt_rows
                                                    iv_link  = `https://dochub.example/`
                                                    iv_langu = 'E' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_mail-body exp = `*&lt;script&gt;*` ).
    cl_abap_unit_assert=>assert_char_np( act = ls_mail-body exp = `*<script>*` ).
  ENDMETHOD.

  METHOD due_subs_match_weekday_hour.
    DATA lt_sub TYPE STANDARD TABLE OF zdh_rpt_sub WITH EMPTY KEY.
    lt_sub = VALUE #( ( sub_id = '000000000000000000000000000000A1' uname = 'U1' report = 'VOLUME' weekday = 1 send_hour = 9 active = abap_true )
                      ( sub_id = '000000000000000000000000000000A2' uname = 'U2' report = 'VOLUME' weekday = 1 send_hour = 9 active = abap_false )
                      ( sub_id = '000000000000000000000000000000A3' uname = 'U3' report = 'VOLUME' weekday = 2 send_hour = 9 active = abap_true )
                      ( sub_id = '000000000000000000000000000000A4' uname = 'U4' report = 'VOLUME' weekday = 1 send_hour = 10 active = abap_true ) ).
    go_env->insert_test_data( lt_sub ).
    DATA(lt_due) = zcl_dh_mail=>due( iv_weekday = 1 iv_hour = 9 ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_due ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_due[ 1 ]-uname exp = 'U1' ).
  ENDMETHOD.

  METHOD filter_string_parsed.
    " Arayüz aboneliği "ANAHTAR=değer;..." olarak saklar; bilinmeyen anahtarlar yok sayılır.
    DATA(ls_filter) = zcl_dh_mail=>sub_filter( `SECTOR=000000000000000000000000000000A1;REPO=Z1;TYPE=INVOICE;X=1` ).
    cl_abap_unit_assert=>assert_equals( act = ls_filter-sector_id exp = '000000000000000000000000000000A1' ).
    cl_abap_unit_assert=>assert_equals( act = ls_filter-repo_id exp = 'Z1' ).
    cl_abap_unit_assert=>assert_equals( act = ls_filter-doctype exp = 'INVOICE' ).
    cl_abap_unit_assert=>assert_initial( ls_filter-from_month ).
  ENDMETHOD.

  METHOD filter_hyphen_guid.
    " OData V4 Edm.Guid tireli ve küçük harfle gelir; RAW16'ya tam dönüşmeli.
    DATA(ls_filter) = zcl_dh_mail=>sub_filter( `SECTOR=005056a0-1b2c-1ed0-a1b2-c3d4e5f60718` ).
    cl_abap_unit_assert=>assert_equals( act = ls_filter-sector_id exp = '005056A01B2C1ED0A1B2C3D4E5F60718' ).
  ENDMETHOD.
ENDCLASS.
