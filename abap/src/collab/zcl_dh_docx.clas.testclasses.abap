"! DOCX değişiklik izleme (plan M4 Ruling 8). Örnek belge prototipteki c1–c6 değişikliklerini taşır.
CLASS ltcl_docx DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS docx
      IMPORTING iv_body   TYPE string
      RETURNING VALUE(rv) TYPE xstring.
    METHODS contract RETURNING VALUE(rv) TYPE xstring.
    METHODS xml
      IMPORTING iv_file   TYPE xstring
      RETURNING VALUE(rv) TYPE string.
    METHODS ids IMPORTING iv_csv TYPE string RETURNING VALUE(rt) TYPE string_table.
    METHODS lists_ins_and_del_in_order FOR TESTING.
    METHODS accept_insert_unwraps FOR TESTING RAISING zcx_dh.
    METHODS reject_insert_removes FOR TESTING RAISING zcx_dh.
    METHODS accept_delete_removes FOR TESTING RAISING zcx_dh.
    METHODS reject_delete_restores_text FOR TESTING RAISING zcx_dh.
    METHODS accept_all_clears_tracks FOR TESTING RAISING zcx_dh.
    METHODS reject_all_keeps_original FOR TESTING RAISING zcx_dh.
    METHODS unknown_id_133 FOR TESTING.
    METHODS not_a_zip_empty FOR TESTING.
    METHODS no_revisions_zero FOR TESTING.
    METHODS paragraphs_accepted_view FOR TESTING.
    METHODS entities_unescaped FOR TESTING.
    METHODS numbered_matches_revision_para FOR TESTING.
ENDCLASS.

CLASS ltcl_docx IMPLEMENTATION.
  METHOD docx.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->add( name    = `word/document.xml`
                 content = cl_abap_codepage=>convert_to(
                   |<?xml version="1.0" encoding="UTF-8" standalone="yes"?>| &&
                   |<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>| &&
                   iv_body && |</w:body></w:document>| ) ).
    lo_zip->add( name = `[Content_Types].xml` content = cl_abap_codepage=>convert_to( `<Types/>` ) ).
    rv = lo_zip->save( ).
  ENDMETHOD.

  METHOD contract.
    rv = docx(
      `<w:p><w:pPr><w:rPr><w:ins w:id="90" w:author="Zeynep Koç" w:date="2026-12-01T10:00:00Z"/></w:rPr></w:pPr>` &&
      `<w:r><w:t xml:space="preserve">Alıcı, faturanın tebliğinden itibaren </w:t></w:r>` &&
      `<w:del w:id="1" w:author="Zeynep Koç" w:date="2026-12-01T10:15:00Z"><w:r><w:delText>30 (otuz)</w:delText></w:r></w:del>` &&
      `<w:ins w:id="2" w:author="Zeynep Koç" w:date="2026-12-01T10:15:05Z"><w:r><w:t>45 (kırk beş)</w:t></w:r></w:ins>` &&
      `<w:r><w:t xml:space="preserve"> gün içinde ödemeyi yapar.</w:t></w:r></w:p>` &&
      `<w:p><w:r><w:rPr><w:b/><w:rPrChange w:id="91" w:author="Murat Aydın"><w:rPr/></w:rPrChange></w:rPr>` &&
      `<w:t>Gecikme halinde ceza uygulanır.</w:t></w:r>` &&
      `<w:ins w:id="3" w:author="Buxoro Invest" w:date="2026-12-02T09:00:00Z"><w:r><w:t xml:space="preserve"> Gecikme cezası, sözleşme bedelinin %10'unu aşamaz.</w:t></w:r></w:ins></w:p>` &&
      `<w:p w:rsidR="00AB12"><w:r><w:t xml:space="preserve">Uyuşmazlıklarda </w:t></w:r>` &&
      `<w:del w:id="4" w:author="Zeynep Koç" w:date="2026-12-01T11:00:00Z"><w:r><w:delText>Taşkent Ticaret Mahkemesi</w:delText></w:r></w:del>` &&
      `<w:ins w:id="5" w:author="Zeynep Koç" w:date="2026-12-01T11:00:05Z"><w:r><w:t>Taşkent Uluslararası Tahkim Merkezi (TIAC)</w:t></w:r></w:ins>` &&
      `<w:r><w:t xml:space="preserve"> yetkilidir.</w:t></w:r></w:p>` &&
      `<w:p><w:r><w:t>Taraflar gizliliğe uyar.</w:t></w:r>` &&
      `<w:ins w:id="6" w:author="Murat Aydın" w:date="2026-12-03T14:30:00Z"><w:r><w:t xml:space="preserve"> Kişisel veriler Özbekistan Kişisel Veriler Kanunu'na uygun işlenir.</w:t></w:r></w:ins></w:p>` ).
  ENDMETHOD.

  METHOD xml.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( iv_file ).
    lo_zip->get( EXPORTING name = `word/document.xml` IMPORTING content = DATA(lv_x) ).
    rv = cl_abap_codepage=>convert_from( lv_x ).
  ENDMETHOD.

  METHOD ids.
    SPLIT iv_csv AT ',' INTO TABLE rt.
  ENDMETHOD.

  METHOD lists_ins_and_del_in_order.
    DATA(lt_rev) = zcl_dh_docx=>revisions( contract( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rev ) exp = 6 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 1 ] exp = VALUE zcl_dh_docx=>ty_rev(
      id = `1` kind = 'D' author = `Zeynep Koç` date = '20261201101500' text = `30 (otuz)` para = 1 ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 2 ]-kind exp = 'I' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 2 ]-text exp = `45 (kırk beş)` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 3 ]-text exp = ` Gecikme cezası, sözleşme bedelinin %10'unu aşamaz.` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 3 ]-author exp = `Buxoro Invest` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 3 ]-para exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 4 ]-text exp = `Taşkent Ticaret Mahkemesi` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 5 ]-para exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 6 ]-id exp = `6` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 6 ]-para exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( contract( ) ) exp = 6 ).
  ENDMETHOD.

  METHOD accept_insert_unwraps.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = ids( `2` ) iv_accept = abap_true ).
    DATA(lv_xml) = xml( lv_out ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_xml exp = `*</w:del><w:r><w:t>45 (kırk beş)</w:t></w:r><w:r>*` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_out ) exp = 5 ).
    DATA(lt_rev) = zcl_dh_docx=>revisions( lv_out ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_rev[ id = `2` ] ) ) ).
  ENDMETHOD.

  METHOD reject_insert_removes.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = ids( `2` ) iv_accept = abap_false ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = xml( lv_out ) sub = `kırk beş` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_out ) exp = 5 ).
  ENDMETHOD.

  METHOD accept_delete_removes.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = ids( `1` ) iv_accept = abap_true ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = xml( lv_out ) sub = `30 (otuz)` ) ) ).
    DATA(lt_para) = zcl_dh_docx=>paragraphs( lv_out ).
    cl_abap_unit_assert=>assert_equals( act = VALUE string( lt_para[ 1 ] OPTIONAL )
                                        exp = `Alıcı, faturanın tebliğinden itibaren 45 (kırk beş) gün içinde ödemeyi yapar.` ).
  ENDMETHOD.

  METHOD reject_delete_restores_text.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = ids( `1,4` ) iv_accept = abap_false ).
    DATA(lv_xml) = xml( lv_out ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_xml exp = `*<w:r><w:t>30 (otuz)</w:t></w:r>*` ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = lv_xml sub = `delText` ) ) ).
    DATA(lt_para) = zcl_dh_docx=>paragraphs( lv_out ).
    cl_abap_unit_assert=>assert_equals( act = VALUE string( lt_para[ 3 ] OPTIONAL )
                                        exp = `Uyuşmazlıklarda Taşkent Ticaret MahkemesiTaşkent Uluslararası Tahkim Merkezi (TIAC) yetkilidir.` ).
  ENDMETHOD.

  METHOD accept_all_clears_tracks.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = VALUE #( ) iv_accept = abap_true ).
    DATA(lv_xml) = xml( lv_out ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_out ) exp = 0 ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = lv_xml sub = `<w:ins` ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = lv_xml sub = `<w:del` ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = lv_xml sub = `rPrChange` ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_xml exp = `*<w:rPr><w:b/></w:rPr>*` ).
    " Diğer parçalar korunur.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( lv_out ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lo_zip->files[ name = `[Content_Types].xml` ] ) ) ).
  ENDMETHOD.

  METHOD reject_all_keeps_original.
    DATA(lv_out) = zcl_dh_docx=>decide( iv_file = contract( ) it_ids = VALUE #( ) iv_accept = abap_false ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_out ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>paragraphs( lv_out ) exp = VALUE string_table(
      ( `Alıcı, faturanın tebliğinden itibaren 30 (otuz) gün içinde ödemeyi yapar.` )
      ( `Gecikme halinde ceza uygulanır.` )
      ( `Uyuşmazlıklarda Taşkent Ticaret Mahkemesi yetkilidir.` )
      ( `Taraflar gizliliğe uyar.` ) ) ).
  ENDMETHOD.

  METHOD unknown_id_133.
    TRY.
        zcl_dh_docx=>decide( iv_file = contract( ) it_ids = ids( `2,99` ) iv_accept = abap_true ).
        cl_abap_unit_assert=>fail( `133 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '133' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = '99' ).
    ENDTRY.
  ENDMETHOD.

  METHOD not_a_zip_empty.
    cl_abap_unit_assert=>assert_initial( zcl_dh_docx=>revisions( CONV xstring( 'CAFEBABE' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( CONV xstring( 'CAFEBABE' ) ) exp = 0 ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_docx=>paragraphs( CONV xstring( 'CAFEBABE' ) ) ).
  ENDMETHOD.

  METHOD no_revisions_zero.
    DATA(lv_file) = docx( `<w:p><w:r><w:t>Düz metin.</w:t></w:r></w:p>` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_file ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>paragraphs( lv_file ) exp = VALUE string_table( ( `Düz metin.` ) ) ).
  ENDMETHOD.

  METHOD paragraphs_accepted_view.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>paragraphs( contract( ) ) exp = VALUE string_table(
      ( `Alıcı, faturanın tebliğinden itibaren 45 (kırk beş) gün içinde ödemeyi yapar.` )
      ( `Gecikme halinde ceza uygulanır. Gecikme cezası, sözleşme bedelinin %10'unu aşamaz.` )
      ( `Uyuşmazlıklarda Taşkent Uluslararası Tahkim Merkezi (TIAC) yetkilidir.` )
      ( `Taraflar gizliliğe uyar. Kişisel veriler Özbekistan Kişisel Veriler Kanunu'na uygun işlenir.` ) ) ).
  ENDMETHOD.

  METHOD entities_unescaped.
    DATA(lv_file) = docx( `<w:p><w:ins w:id="7" w:author="A &amp; B"><w:r><w:t>x &lt; y &amp; &quot;z&quot;</w:t></w:r></w:ins></w:p>` ).
    DATA(lt_rev) = zcl_dh_docx=>revisions( lv_file ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 1 ]-author exp = `A & B` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 1 ]-text exp = `x < y & "z"` ).
    cl_abap_unit_assert=>assert_initial( lt_rev[ 1 ]-date ).
  ENDMETHOD.
  METHOD numbered_matches_revision_para.
    " Boş paragraf atlanır ama numara sayılır: değişikliğin paragrafı (para) metin satırıyla eşleşir.
    DATA(lv_file) = docx( `<w:p><w:r><w:t>A</w:t></w:r></w:p><w:p><w:pPr/></w:p>` &&
                          `<w:p><w:ins w:id="1" w:author="E"><w:r><w:t>B</w:t></w:r></w:ins></w:p>` ).
    DATA(lt_para) = zcl_dh_docx=>numbered( lv_file ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_para ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_para[ 2 ]-no exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_para[ 2 ]-text exp = `B` ).
    DATA(lt_rev) = zcl_dh_docx=>revisions( lv_file ).
    cl_abap_unit_assert=>assert_equals( act = lt_rev[ 1 ]-para exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>paragraphs( lv_file ) exp = VALUE string_table( ( `A` ) ( `B` ) ) ).
  ENDMETHOD.
ENDCLASS.
