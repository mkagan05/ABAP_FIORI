"! E-posta kuyruğu (plan M8 Task 6, tasarım §4): kural eşleme, alım, içe aktarıldı / yok sayıldı.
CLASS ltcl_mail_store DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES tt_rule TYPE STANDARD TABLE OF zdh_mail_rule WITH EMPTY KEY.
    TYPES tt_mail TYPE STANDARD TABLE OF zdh_mail_in WITH EMPTY KEY.
    CONSTANTS: c_rule     TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_inactive TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_new      TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_done     TYPE zdh_uuid VALUE '000000000000000000000000000000B2'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS rule RETURNING VALUE(rs) TYPE zdh_mail_rule.
    METHODS log_count
      IMPORTING iv_result TYPE char1
      RETURNING VALUE(rv) TYPE i.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS match_cc_case_insensitive FOR TESTING.
    METHODS inactive_rule_ignored FOR TESTING.
    METHODS no_rule_logs_warning FOR TESTING.
    METHODS body_when_no_attachment FOR TESTING.
    METHODS bad_extension_skipped FOR TESTING.
    METHODS mark_imported_sets_status FOR TESTING.
    METHODS mark_twice_fails FOR TESTING.
    METHODS discard_new_only FOR TESTING.
ENDCLASS.

CLASS ltcl_mail_store IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_MAIL_RULE' ) ( 'ZDH_MAIL_IN' ) ( 'ZDH_MAIL_ATT' ) ( 'ZDH_INT_LOG' ) ( 'ZDH_CONFIG' ) ( 'ZDH_DTYPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_rule TYPE tt_rule.
    DATA lt_mail TYPE tt_mail.
    go_env->clear_doubles( ).
    lt_rule = VALUE #( ( rule_id = c_rule address = 'arsiv@firma.uz' doctype = 'ZFI_INV' active = abap_true )
                       ( rule_id = c_inactive address = 'eski@firma.uz' doctype = 'ZFI_INV' active = abap_false ) ).
    lt_mail = VALUE #( rule_id = c_rule from_addr = 'tedarikci@ornek.uz'
                       ( mail_id = c_new subject = 'Fatura 4711' status = 'N' )
                       ( mail_id = c_done subject = 'Fatura 4710' status = 'I' ) ).
    go_env->insert_test_data( lt_rule ).
    go_env->insert_test_data( lt_mail ).
    zcl_dh_int_log=>set_inline_for_test( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_int_log=>set_inline_for_test( abap_false ).
  ENDMETHOD.

  METHOD rule.
    SELECT SINGLE * FROM zdh_mail_rule WHERE rule_id = @c_rule INTO @rs.
  ENDMETHOD.

  METHOD log_count.
    SELECT COUNT(*) FROM zdh_int_log WHERE code = 'MAILIN' AND log_result = @iv_result INTO @rv.
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD match_cc_case_insensitive.
    " Kural adresi ikinci alıcıda (CC), görünen adla ve büyük harfle.
    DATA(ls_rule) = zcl_dh_mail_store=>match_rule( VALUE #( ( `mudur@firma.uz` ) ( `Arşiv <ARSIV@Firma.UZ>` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_rule-rule_id exp = c_rule ).
  ENDMETHOD.

  METHOD inactive_rule_ignored.
    DATA(ls_rule) = zcl_dh_mail_store=>match_rule( VALUE #( ( `eski@firma.uz` ) ) ).
    cl_abap_unit_assert=>assert_initial( ls_rule ).
  ENDMETHOD.

  METHOD no_rule_logs_warning.
    DATA(lv_mail) = zcl_dh_mail_store=>receive( it_recipients = VALUE #( ( `kimse@firma.uz` ) )
                                                iv_from = `a@b.uz` iv_subject = `Merhaba`
                                                it_att = VALUE #( ) iv_body = `Merhaba` iv_body_type = 'RAW' ).
    cl_abap_unit_assert=>assert_initial( lv_mail ).
    SELECT COUNT(*) FROM zdh_mail_in INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 2 msg = 'kuyruğa yazılmaz' ).
    cl_abap_unit_assert=>assert_equals( act = log_count( 'W' ) exp = 1 ).
  ENDMETHOD.

  METHOD body_when_no_attachment.
    DATA(lv_mail) = zcl_dh_mail_store=>store( is_rule = rule( ) iv_from = `tedarikci@ornek.uz`
                                              iv_subject = `Teklif: 2026/5` it_att = VALUE #( )
                                              iv_body = `<p>Merhaba</p>` iv_body_type = 'HTM' ).
    cl_abap_unit_assert=>assert_not_initial( lv_mail ).
    SELECT SINGLE * FROM zdh_mail_in WHERE mail_id = @lv_mail INTO @DATA(ls_mail).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-status exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-rule_id exp = c_rule ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-from_addr exp = 'tedarikci@ornek.uz' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mail-subject exp = 'Teklif: 2026/5' ).
    cl_abap_unit_assert=>assert_not_initial( ls_mail-received_at ).
    SELECT * FROM zdh_mail_att WHERE mail_id = @lv_mail INTO TABLE @DATA(lt_att).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_att ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_att[ 1 ]-file_name exp = 'Teklif- 2026-5.html' ).
    cl_abap_unit_assert=>assert_equals( act = lt_att[ 1 ]-mime exp = 'text/html' ).
    cl_abap_unit_assert=>assert_equals( act = lt_att[ 1 ]-file_size exp = xstrlen( lt_att[ 1 ]-content ) ).
    cl_abap_unit_assert=>assert_equals( act = log_count( 'S' ) exp = 1 ).
  ENDMETHOD.

  METHOD bad_extension_skipped.
    DATA(lv_mail) = zcl_dh_mail_store=>store(
      is_rule = rule( ) iv_from = `tedarikci@ornek.uz` iv_subject = `Fatura`
      it_att = VALUE #( ( file_name = `fatura.pdf` mime = `application/pdf` content = '255044462D' )
                        ( file_name = `kurulum.exe` mime = `application/octet-stream` content = '4D5A' ) )
      iv_body = `ekte` iv_body_type = 'RAW' ).
    SELECT * FROM zdh_mail_att WHERE mail_id = @lv_mail ORDER BY att_no INTO TABLE @DATA(lt_att).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_att ) exp = 1 msg = 'exe atlanır, gövde eklenmez' ).
    cl_abap_unit_assert=>assert_equals( act = lt_att[ 1 ]-file_name exp = 'fatura.pdf' ).
    cl_abap_unit_assert=>assert_equals( act = lt_att[ 1 ]-att_no exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = log_count( 'W' ) exp = 1 ).
  ENDMETHOD.

  METHOD mark_imported_sets_status.
    TRY.
        DATA(ls_done) = zcl_dh_mail_store=>mark_imported( iv_mail = c_new iv_doc_ids = `D1,D2` ).
      CATCH zcx_dh.
        cl_abap_unit_assert=>fail( 'yeni posta içe aktarılır' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = ls_done-status exp = 'I' ).
    cl_abap_unit_assert=>assert_equals( act = ls_done-doc_ids exp = `D1,D2` ).
    cl_abap_unit_assert=>assert_equals( act = ls_done-done_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_not_initial( ls_done-done_at ).
  ENDMETHOD.

  METHOD mark_twice_fails.
    TRY.
        zcl_dh_mail_store=>mark_imported( iv_mail = c_done iv_doc_ids = `D3` ).
        cl_abap_unit_assert=>fail( 'içe aktarılmış posta ikinci kez alınamaz' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '175' ).
    ENDTRY.
  ENDMETHOD.

  METHOD discard_new_only.
    TRY.
        zcl_dh_mail_store=>discard( c_done ).
        cl_abap_unit_assert=>fail( 'yalnız yeni posta yok sayılır' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '175' ).
    ENDTRY.
    TRY.
        DATA(ls_done) = zcl_dh_mail_store=>discard( c_new ).
        cl_abap_unit_assert=>assert_equals( act = ls_done-status exp = 'X' ).
        cl_abap_unit_assert=>assert_initial( ls_done-doc_ids ).
      CATCH zcx_dh.
        cl_abap_unit_assert=>fail( 'yeni posta yok sayılır' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
