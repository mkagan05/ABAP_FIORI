"! Sunucu tarafı PDF filigranı (karar C9). Küçük PDF'ler testte elle kurulur; xref konumları hesaplanır.
CLASS ltcl_stamp DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_text TYPE string VALUE `legal@example.uz · 0A1B2C3D · 2026-12-16`.
    DATA mv_lf TYPE string.
    METHODS setup.
    "! Nesneler 1'den numaralanır; klasik xref tablosu ve trailer eklenir.
    METHODS pdf
      IMPORTING it_objs    TYPE string_table
                iv_trailer TYPE string OPTIONAL
      RETURNING VALUE(rv)  TYPE xstring.
    METHODS stream
      IMPORTING iv_data   TYPE string
      RETURNING VALUE(rv) TYPE string.
    METHODS text
      IMPORTING iv_pdf    TYPE xstring
      RETURNING VALUE(rv) TYPE string.
    "! Eklenen kuyruk (özgün baytlardan sonrası).
    METHODS tail
      IMPORTING iv_orig   TYPE xstring
                iv_new    TYPE xstring
      RETURNING VALUE(rv) TYPE string.
    "! Son startxref "xref"i, son xref bölümündeki her kayıt da "num gen obj"yi göstermeli.
    METHODS assert_xref
      IMPORTING iv_pdf TYPE xstring.
    METHODS one_page FOR TESTING.
    METHODS two_pages_inherited FOR TESTING.
    METHODS stamped_twice_chains_prev FOR TESTING.
    METHODS xref_stream_not_stamped FOR TESTING.
    METHODS encrypted_not_stamped FOR TESTING.
    METHODS not_pdf FOR TESTING.
    METHODS text_escaped FOR TESTING.
ENDCLASS.

CLASS ltcl_stamp IMPLEMENTATION.
  METHOD setup.
    mv_lf = cl_abap_char_utilities=>newline.
  ENDMETHOD.

  METHOD stream.
    rv = |<< /Length { strlen( iv_data ) } >>{ mv_lf }stream{ mv_lf }{ iv_data }{ mv_lf }endstream|.
  ENDMETHOD.

  METHOD pdf.
    DATA lt_off TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA(lv) = |%PDF-1.4{ mv_lf }|.
    LOOP AT it_objs INTO DATA(lv_obj).
      APPEND strlen( lv ) TO lt_off.
      lv = |{ lv }{ sy-tabix } 0 obj{ mv_lf }{ lv_obj }{ mv_lf }endobj{ mv_lf }|.
    ENDLOOP.
    DATA(lv_xref) = strlen( lv ).
    lv = |{ lv }xref{ mv_lf }0 { lines( it_objs ) + 1 }{ mv_lf }0000000000 65535 f { mv_lf }|.
    LOOP AT lt_off INTO DATA(lv_off).
      lv = |{ lv }{ lv_off WIDTH = 10 ALIGN = RIGHT PAD = '0' } 00000 n { mv_lf }|.
    ENDLOOP.
    lv = |{ lv }trailer{ mv_lf }<< /Size { lines( it_objs ) + 1 } /Root 1 0 R{ iv_trailer } >>{ mv_lf }|
      && |startxref{ mv_lf }{ lv_xref }{ mv_lf }%%EOF|.
    rv = cl_abap_codepage=>convert_to( source = lv codepage = `ISO-8859-1` ).
  ENDMETHOD.

  METHOD text.
    rv = cl_abap_codepage=>convert_from( source = iv_pdf codepage = `ISO-8859-1` ).
  ENDMETHOD.

  METHOD tail.
    DATA(lv_len) = xstrlen( iv_orig ).
    cl_abap_unit_assert=>assert_true( xsdbool( xstrlen( iv_new ) > lv_len ) ).
    " Özgün baytlar değişmeden önde durur.
    DATA(lv_head) = iv_new(lv_len).
    DATA(lv_rest) = iv_new+lv_len.
    cl_abap_unit_assert=>assert_equals( act = lv_head exp = iv_orig ).
    rv = text( lv_rest ).
  ENDMETHOD.

  METHOD assert_xref.
    DATA lt_lines TYPE string_table.
    DATA(lv) = text( iv_pdf ).
    FIND ALL OCCURRENCES OF `startxref` IN lv RESULTS DATA(lt_hits).
    DATA(lv_after) = substring( val = lv off = lt_hits[ lines( lt_hits ) ]-offset + 10 ).
    DATA(lv_xref) = CONV i( segment( val = lv_after index = 1 sep = mv_lf ) ).
    cl_abap_unit_assert=>assert_equals( act = substring( val = lv off = lv_xref len = 4 ) exp = `xref` ).
    DATA(lv_section) = substring_before( val = substring( val = lv off = lv_xref ) sub = `trailer` ).
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf(1) IN lv_section WITH ``.
    SPLIT lv_section AT mv_lf INTO TABLE lt_lines.
    DATA(lv_num) = 0.
    DATA(lv_entries) = 0.
    LOOP AT lt_lines INTO DATA(lv_line) FROM 2.
      SPLIT condense( lv_line ) AT ` ` INTO TABLE DATA(lt_parts).
      IF lines( lt_parts ) = 2.
        lv_num = lt_parts[ 1 ].
        CONTINUE.
      ELSEIF lines( lt_parts ) <> 3.
        CONTINUE.
      ENDIF.
      IF lt_parts[ 3 ] = `n`.
        DATA(lv_off) = CONV i( lt_parts[ 1 ] ).
        DATA(lv_head) = |{ lv_num } { CONV i( lt_parts[ 2 ] ) } obj|.
        cl_abap_unit_assert=>assert_equals( act = substring( val = lv off = lv_off len = strlen( lv_head ) )
                                            exp = lv_head ).
        lv_entries = lv_entries + 1.
      ENDIF.
      lv_num = lv_num + 1.
    ENDLOOP.
    cl_abap_unit_assert=>assert_true( xsdbool( lv_entries > 0 ) ).
  ENDMETHOD.

  METHOD one_page.
    DATA(lv_orig) = pdf( VALUE #(
      ( `<< /Type /Catalog /Pages 2 0 R >>` )
      ( `<< /Type /Pages /Kids [3 0 R] /Count 1 >>` )
      ( `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F9 5 0 R >> >> /Contents 4 0 R >>` )
      ( stream( `BT /F9 12 Tf 72 720 Td (Merhaba) Tj ET` ) )
      ( `<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman >>` ) ) ).

    DATA(ls) = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_orig iv_text = c_text ).

    cl_abap_unit_assert=>assert_initial( ls-reason ).
    cl_abap_unit_assert=>assert_equals( act = ls-pages exp = 1 ).
    DATA(lv_tail) = tail( iv_orig = lv_orig iv_new = ls-pdf ).
    " Yeni nesneler /Size'dan (6) başlar: yazı tipi, saydamlık, q akışı, form, kaplama akışı.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*6 0 obj*/BaseFont /Helvetica*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/ExtGState*/ca 0.18*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/Subtype /Form /BBox [0.000 0.000 595.000 842.000]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = |*(legal@example.uz · 0A1B2C3D · 2026-12-16) Tj*| ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*Q q /ZdhWm Do Q*' ).
    " Sayfa aynı numarayla yeniden yazılır: özgün içerik q … Q arasında, kaynaklar birleşik.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*3 0 obj*/Contents [8 0 R 4 0 R 10 0 R]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/Font << /F9 5 0 R >>*/XObject << /ZdhWm 9 0 R >>*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/Parent 2 0 R*' ).
    " Yeni xref bölümü ve eskisine bağlanan trailer.
    DATA(lv_old_xref) = find( val = text( lv_orig ) sub = |{ mv_lf }xref{ mv_lf }| ) + 1.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = |*trailer*/Size 11 /Root 1 0 R /Prev { lv_old_xref } >>*%%EOF*| ).
    assert_xref( ls-pdf ).
  ENDMETHOD.

  METHOD two_pages_inherited.
    " Kaynak ve MediaBox üst düğümden kalıtılır; ikinci sayfanın içerik dizisi ve kendi ZdhWm adı var.
    DATA(lv_orig) = pdf( VALUE #(
      ( `<< /Type /Catalog /Pages 2 0 R >>` )
      ( `<< /Type /Pages /Kids [3 0 R 6 0 R] /Count 2 /MediaBox [0 0 612 792] /Resources 5 0 R >>` )
      ( `<< /Type /Page /Parent 2 0 R /Contents 4 0 R >>` )
      ( stream( `BT /F9 12 Tf 72 720 Td (Bir) Tj ET` ) )
      ( `<< /Font << /F9 9 0 R >> >>` )
      ( `<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Contents [7 0 R 8 0 R] /Resources << /XObject << /ZdhWm 10 0 R >> >> >>` )
      ( stream( `BT /F9 12 Tf 72 500 Td (Iki) Tj ET` ) )
      ( stream( `0 0 m 100 100 l S` ) )
      ( `<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman >>` )
      ( |<< /Type /XObject /Subtype /Form /BBox [0 0 1 1] /Length 0 >>{ mv_lf }stream{ mv_lf }{ mv_lf }endstream| ) ) ).

    DATA(ls) = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_orig iv_text = c_text ).

    cl_abap_unit_assert=>assert_initial( ls-reason ).
    cl_abap_unit_assert=>assert_equals( act = ls-pages exp = 2 ).
    DATA(lv_tail) = tail( iv_orig = lv_orig iv_new = ls-pdf ).
    " Sayfa 3: kalıtılan kaynak (5 0 R) sayfaya açık sözlük olarak yazılır.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*3 0 obj*/Contents [13 0 R 4 0 R 15 0 R]*/Font << /F9 9 0 R >>*/XObject << /ZdhWm 14 0 R >>*' ).
    " Sayfa 6: içerik dizisi korunur; ad çakışmasında ZdhWm1; yatay sayfa için ayrı form.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*6 0 obj*/Contents [13 0 R 7 0 R 8 0 R 17 0 R]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/XObject << /ZdhWm 10 0 R /ZdhWm1 16 0 R >>*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/BBox [0.000 0.000 612.000 792.000]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/BBox [0.000 0.000 842.000 595.000]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*Q q /ZdhWm1 Do Q*' ).
    assert_xref( ls-pdf ).
  ENDMETHOD.

  METHOD stamped_twice_chains_prev.
    " Artımlı güncellemenin üstüne yeniden damgalama: /Prev zinciri izlenir, en yeni sayfa sürümü okunur.
    DATA(lv_orig) = pdf( VALUE #(
      ( `<< /Type /Catalog /Pages 2 0 R >>` )
      ( `<< /Type /Pages /Kids [3 0 R] /Count 1 >>` )
      ( `<< /Type /Page /Parent 2 0 R /Contents 4 0 R >>` )
      ( stream( `0 0 m 10 10 l S` ) ) ) ).
    DATA(lv_once) = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_orig iv_text = `A` )-pdf.
    DATA(ls) = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_once iv_text = `B` ).
    cl_abap_unit_assert=>assert_initial( ls-reason ).
    DATA(lv_tail) = tail( iv_orig = lv_once iv_new = ls-pdf ).
    DATA(lv_first_xref) = find( val = text( lv_once ) sub = |{ mv_lf }xref{ mv_lf }| occ = -1 ) + 1.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = |*/Size 15 /Root 1 0 R /Prev { lv_first_xref } >>*| ).
    " İlk damganın içeriği ikinci damganın q … Q'su içinde kalır.
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/Contents [12 0 R 7 0 R 4 0 R 9 0 R 14 0 R]*' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_tail exp = '*/ZdhWm 8 0 R /ZdhWm1 13 0 R*' ).
    assert_xref( ls-pdf ).
  ENDMETHOD.

  METHOD xref_stream_not_stamped.
    " PDF 1.5 xref akışı: sayfalar nesne akışında olabilir; damgalanmaz, çağıran geri dönüş yolunu seçer.
    DATA(lv) = |%PDF-1.5{ mv_lf }1 0 obj{ mv_lf }<< /Type /Catalog /Pages 2 0 R >>{ mv_lf }endobj{ mv_lf }|.
    DATA(lv_xref) = strlen( lv ).
    lv = |{ lv }5 0 obj{ mv_lf }<< /Type /XRef /Size 6 /W [1 2 1] /Root 1 0 R /Length 0 >>{ mv_lf }|
      && |stream{ mv_lf }{ mv_lf }endstream{ mv_lf }endobj{ mv_lf }startxref{ mv_lf }{ lv_xref }{ mv_lf }%%EOF|.
    DATA(ls) = zcl_dh_pdf_stamp=>stamp( iv_pdf = cl_abap_codepage=>convert_to( lv ) iv_text = c_text ).
    cl_abap_unit_assert=>assert_equals( act = ls-reason exp = zcl_dh_pdf_stamp=>gc_reason-xref_stream ).
    cl_abap_unit_assert=>assert_initial( ls-pdf ).
    cl_abap_unit_assert=>assert_equals( act = ls-pages exp = 0 ).

    " Karma dosya (/XRefStm) da aynı yoldan.
    DATA(lv_hybrid) = pdf( it_objs    = VALUE #( ( `<< /Type /Catalog /Pages 2 0 R >>` )
                                                 ( `<< /Type /Pages /Kids [] /Count 0 >>` ) )
                           iv_trailer = ` /XRefStm 9` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_hybrid iv_text = c_text )-reason
                                        exp = zcl_dh_pdf_stamp=>gc_reason-xref_stream ).
  ENDMETHOD.

  METHOD encrypted_not_stamped.
    DATA(lv_pdf) = pdf( it_objs    = VALUE #( ( `<< /Type /Catalog /Pages 2 0 R >>` )
                                              ( `<< /Type /Pages /Kids [] /Count 0 >>` )
                                              ( `<< /Filter /Standard /V 2 >>` ) )
                        iv_trailer = ` /Encrypt 3 0 R` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_pdf iv_text = c_text )-reason
                                        exp = zcl_dh_pdf_stamp=>gc_reason-encrypted ).
    " Sayfasız belge.
    DATA(lv_empty) = pdf( VALUE #( ( `<< /Type /Catalog /Pages 2 0 R >>` )
                                   ( `<< /Type /Pages /Kids [] /Count 0 >>` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_empty iv_text = c_text )-reason
                                        exp = zcl_dh_pdf_stamp=>gc_reason-no_pages ).
  ENDMETHOD.

  METHOD not_pdf.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_pdf_stamp=>stamp( iv_pdf = CONV xstring( '504B0304' ) iv_text = c_text )-reason
      exp = zcl_dh_pdf_stamp=>gc_reason-not_pdf ).
    " startxref yanlış yeri gösteriyor.
    DATA(lv_bad) = cl_abap_codepage=>convert_to( |%PDF-1.4{ mv_lf }startxref{ mv_lf }3{ mv_lf }%%EOF| ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_pdf_stamp=>stamp( iv_pdf = lv_bad iv_text = c_text )-reason
                                        exp = zcl_dh_pdf_stamp=>gc_reason-no_xref ).
  ENDMETHOD.

  METHOD text_escaped.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_pdf_stamp=>pdf_text( `a(b)\c · ş` ) exp = `a\(b\)\\c · ?` ).
  ENDMETHOD.
ENDCLASS.
