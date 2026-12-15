"! <p class="shorttext synchronized">DocHub PDF watermark stamp (incremental update)</p>
"! Dış paylaşımda PDF'e sunucu tarafı filigran (karar C9). Dış kütüphane yok: özgün baytlara dokunulmaz,
"! dosyanın sonuna artımlı güncelleme (incremental update) eklenir. Her sayfanın içeriği q … Q ile sarılır ve
"! ardından yarı saydam, çapraz yazılı bir form XObject çizilir (Helvetica, ExtGState). Sayfa sözlüğü yeni
"! sürümüyle aynı nesne numarasında yeniden yazılır; yeni xref bölümü /Prev ile eskisine bağlanır.
"! Desteklenmeyen dosyada (xref akışı / nesne akışı, şifreli, bozuk) damgalamaz: reason doludur, pdf boştur.
CLASS zcl_dh_pdf_stamp DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES ty_reason TYPE c LENGTH 12.
    CONSTANTS:
      BEGIN OF gc_reason,
        not_pdf     TYPE ty_reason VALUE 'NOT_PDF',
        no_xref     TYPE ty_reason VALUE 'NO_XREF',
        xref_stream TYPE ty_reason VALUE 'XREF_STREAM',
        encrypted   TYPE ty_reason VALUE 'ENCRYPTED',
        no_pages    TYPE ty_reason VALUE 'NO_PAGES',
        bad_object  TYPE ty_reason VALUE 'BAD_OBJECT',
      END OF gc_reason.
    "! Filigran metninde en çok bu kadar karakter kullanılır.
    CONSTANTS gc_max_text TYPE i VALUE 120.

    TYPES: BEGIN OF ty_result,
             "! Damgalı PDF (özgün baytlar + artımlı güncelleme); reason doluysa boş.
             pdf    TYPE xstring,
             pages  TYPE i,
             "! Boşsa damgalandı; değilse GC_REASON değerlerinden biri.
             reason TYPE ty_reason,
           END OF ty_result.

    CLASS-METHODS stamp
      IMPORTING iv_pdf    TYPE xstring
                iv_text   TYPE string
      RETURNING VALUE(rs) TYPE ty_result.
    "! PDF metin dizesi: \ ( ) kaçışlı, Latin-1 yazdırılabilir dışı karakterler '?'.
    CLASS-METHODS pdf_text
      IMPORTING iv_text   TYPE string
      RETURNING VALUE(rv) TYPE string.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_xref,
             num    TYPE i,
             gen    TYPE i,
             "! -1: serbest (f) kayıt
             offset TYPE i,
           END OF ty_xref.
    TYPES ty_xrefs TYPE HASHED TABLE OF ty_xref WITH UNIQUE KEY num.
    TYPES ty_new TYPE STANDARD TABLE OF ty_xref WITH EMPTY KEY.
    TYPES: BEGIN OF ty_page,
             num  TYPE i,
             gen  TYPE i,
             dict TYPE string,
             res  TYPE string,
             box  TYPE string,
           END OF ty_page.
    TYPES ty_pages TYPE STANDARD TABLE OF ty_page WITH EMPTY KEY.
    TYPES: BEGIN OF ty_entry,
             key    TYPE string,
             vstart TYPE i,
             vend   TYPE i,
           END OF ty_entry.
    TYPES ty_entries TYPE STANDARD TABLE OF ty_entry WITH EMPTY KEY.
    TYPES: BEGIN OF ty_box,
             x0 TYPE f,
             y0 TYPE f,
             x1 TYPE f,
             y1 TYPE f,
           END OF ty_box.

    DATA mv_src TYPE string.
    DATA mv_ws TYPE string.
    DATA mv_delim TYPE string.
    DATA mv_lf TYPE string.
    DATA mv_cr TYPE string.
    DATA mt_xref TYPE ty_xrefs.
    DATA mt_seen TYPE HASHED TABLE OF i WITH UNIQUE KEY table_line.
    DATA mt_pages TYPE ty_pages.
    DATA mt_new TYPE ty_new.
    DATA mv_root TYPE string.
    DATA mv_info TYPE string.
    DATA mv_id TYPE string.
    DATA mv_size TYPE i.
    DATA mv_prev TYPE i.
    DATA mv_next TYPE i.
    DATA mv_base TYPE i.
    DATA mv_out TYPE string.

    METHODS constructor.
    METHODS run
      IMPORTING iv_pdf    TYPE xstring
                iv_text   TYPE string
      RETURNING VALUE(rv) TYPE xstring
      RAISING   lcx_pdf.
    METHODS read_trailers
      RAISING lcx_pdf.
    METHODS startxref
      RETURNING VALUE(rv) TYPE i
      RAISING   lcx_pdf.
    "! Klasik xref tablosunu okur (yeni kayıt eskisini ezmez); trailer sözlüğünü döner.
    METHODS read_xref
      IMPORTING iv_off    TYPE i
      RETURNING VALUE(rv) TYPE string
      RAISING   lcx_pdf.
    METHODS int_token
      CHANGING  cv_pos    TYPE i
      RETURNING VALUE(rv) TYPE i
      RAISING   lcx_pdf.
    METHODS collect
      IMPORTING iv_ref   TYPE string
                iv_res   TYPE string
                iv_box   TYPE string
                iv_depth TYPE i
      RAISING   lcx_pdf.
    METHODS build
      IMPORTING iv_text TYPE string
      RAISING   lcx_pdf.
    METHODS content_refs
      IMPORTING iv_contents TYPE string
      RETURNING VALUE(rv)   TYPE string
      RAISING   lcx_pdf.
    METHODS box
      IMPORTING iv_box    TYPE string
      RETURNING VALUE(rs) TYPE ty_box
      RAISING   lcx_pdf.
    METHODS overlay
      IMPORTING is_box    TYPE ty_box
                iv_text   TYPE string
                iv_chars  TYPE i
      RETURNING VALUE(rv) TYPE string.
    METHODS write_xref.
    METHODS put_obj
      IMPORTING iv_num  TYPE i
                iv_gen  TYPE i
                iv_body TYPE string.
    METHODS add_obj
      IMPORTING iv_body   TYPE string
      RETURNING VALUE(rv) TYPE i.
    METHODS add_stream
      IMPORTING iv_dict   TYPE string
                iv_data   TYPE string
      RETURNING VALUE(rv) TYPE i.
    "! Nesnenin değeri (sözlük, dizi …); akışın yalnız sözlüğü.
    METHODS obj_value
      IMPORTING iv_num    TYPE i
      RETURNING VALUE(rv) TYPE string
      RAISING   lcx_pdf.
    METHODS resolve
      IMPORTING iv_value  TYPE string
      RETURNING VALUE(rv) TYPE string
      RAISING   lcx_pdf.
    METHODS ref_num
      IMPORTING iv_value  TYPE string
      RETURNING VALUE(rv) TYPE i.
    METHODS entries
      IMPORTING iv_dict   TYPE string
      EXPORTING et        TYPE ty_entries
                ev_close  TYPE i
      RAISING   lcx_pdf.
    METHODS dict_get
      IMPORTING iv_dict   TYPE string
                iv_key    TYPE string
      RETURNING VALUE(rv) TYPE string
      RAISING   lcx_pdf.
    METHODS dict_set
      IMPORTING iv_dict   TYPE string
                iv_key    TYPE string
                iv_value  TYPE string
      RETURNING VALUE(rv) TYPE string
      RAISING   lcx_pdf.
    METHODS value_end
      IMPORTING iv_text   TYPE string
                iv_pos    TYPE i
      RETURNING VALUE(rv) TYPE i
      RAISING   lcx_pdf.
    METHODS skip_ws
      IMPORTING iv_text   TYPE string
                iv_pos    TYPE i
      RETURNING VALUE(rv) TYPE i.
    METHODS token_end
      IMPORTING iv_text   TYPE string
                iv_pos    TYPE i
      RETURNING VALUE(rv) TYPE i.
    METHODS at
      IMPORTING iv_text   TYPE string
                iv_pos    TYPE i
      RETURNING VALUE(rv) TYPE string.
    METHODS starts
      IMPORTING iv_text   TYPE string
                iv_pos    TYPE i
                iv_prefix TYPE string
      RETURNING VALUE(rv) TYPE abap_bool.
    METHODS num
      IMPORTING iv_value  TYPE f
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.


CLASS zcl_dh_pdf_stamp IMPLEMENTATION.

  METHOD stamp.
    DATA(lo) = NEW zcl_dh_pdf_stamp( ).
    TRY.
        rs-pdf = lo->run( iv_pdf = iv_pdf iv_text = iv_text ).
        rs-pages = lines( lo->mt_pages ).
      CATCH lcx_pdf INTO DATA(lx).
        rs-reason = lx->reason.
      CATCH cx_sy_conversion_error cx_sy_range_out_of_bounds cx_sy_arithmetic_error
            cx_sy_strg_par_val cx_sy_itab_line_not_found.
        rs-reason = gc_reason-bad_object.
    ENDTRY.
    IF rs-reason IS NOT INITIAL.
      CLEAR: rs-pdf, rs-pages.
    ENDIF.
  ENDMETHOD.

  METHOD pdf_text.
    " Latin-1 ile WinAnsi 0x20-0x7E ve · (0xB7) aynıdır; çıktı ISO-8859-1 yazılır.
    CONSTANTS lc_print TYPE string
      VALUE ` !"#$%&'*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[]^_``abcdefghijklmnopqrstuvwxyz{|}~·`.
    DATA(lv_len) = nmin( val1 = strlen( iv_text ) val2 = gc_max_text ).
    DO lv_len TIMES.
      DATA(lv_c) = substring( val = iv_text off = sy-index - 1 len = 1 ).
      IF lv_c = `\` OR lv_c = `(` OR lv_c = `)`.
        rv = |{ rv }\\{ lv_c }|.
      ELSEIF lv_c CO lc_print.
        rv = rv && lv_c.
      ELSE.
        rv = rv && `?`.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD constructor.
    mv_lf = cl_abap_char_utilities=>newline.
    mv_cr = cl_abap_char_utilities=>cr_lf(1).
    mv_ws = ` ` && cl_abap_char_utilities=>horizontal_tab && mv_lf && mv_cr && cl_abap_char_utilities=>form_feed.
    mv_delim = `()<>[]{}/%`.
  ENDMETHOD.

  METHOD run.
    " ISO-8859-1: her bayt tek karakter, konumlar bayt konumlarıyla aynı.
    mv_src = cl_abap_codepage=>convert_from( source = iv_pdf codepage = `ISO-8859-1` ).
    IF starts( iv_text = mv_src iv_pos = 0 iv_prefix = `%PDF-` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-not_pdf ).
    ENDIF.
    mv_base = xstrlen( iv_pdf ).
    read_trailers( ).
    DATA(lv_pages) = dict_get( iv_dict = resolve( mv_root ) iv_key = `Pages` ).
    collect( iv_ref = lv_pages iv_res = `` iv_box = `` iv_depth = 0 ).
    IF mt_pages IS INITIAL.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_pages ).
    ENDIF.
    build( iv_text ).
    DATA(lv_tail) = cl_abap_codepage=>convert_to( source = mv_out codepage = `ISO-8859-1` ).
    CONCATENATE iv_pdf lv_tail INTO rv IN BYTE MODE.
  ENDMETHOD.

  METHOD read_trailers.
    DATA lt_seen TYPE HASHED TABLE OF i WITH UNIQUE KEY table_line.
    DATA(lv_off) = startxref( ).
    DATA(lv_first) = abap_true.
    mv_prev = lv_off.
    DO.
      IF line_exists( lt_seen[ table_line = lv_off ] ) OR lines( lt_seen ) >= 100.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
      ENDIF.
      INSERT lv_off INTO TABLE lt_seen.
      DATA(lv_trailer) = read_xref( lv_off ).
      " Karma dosya: nesnelerin bir kısmı yalnız xref akışında (nesne akışında) listelenir.
      IF dict_get( iv_dict = lv_trailer iv_key = `XRefStm` ) IS NOT INITIAL.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-xref_stream ).
      ENDIF.
      IF lv_first = abap_true.
        lv_first = abap_false.
        IF dict_get( iv_dict = lv_trailer iv_key = `Encrypt` ) IS NOT INITIAL.
          RAISE EXCEPTION NEW lcx_pdf( gc_reason-encrypted ).
        ENDIF.
        mv_root = dict_get( iv_dict = lv_trailer iv_key = `Root` ).
        mv_info = dict_get( iv_dict = lv_trailer iv_key = `Info` ).
        mv_id = dict_get( iv_dict = lv_trailer iv_key = `ID` ).
        DATA(lv_size) = dict_get( iv_dict = lv_trailer iv_key = `Size` ).
        IF mv_root IS INITIAL OR lv_size IS INITIAL OR lv_size CN '0123456789'.
          RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
        ENDIF.
        mv_size = lv_size.
      ENDIF.
      DATA(lv_prev) = dict_get( iv_dict = lv_trailer iv_key = `Prev` ).
      IF lv_prev IS INITIAL.
        EXIT.
      ENDIF.
      IF lv_prev CN '0123456789'.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
      ENDIF.
      lv_off = lv_prev.
    ENDDO.
  ENDMETHOD.

  METHOD startxref.
    DATA(lv_len) = strlen( mv_src ).
    DATA(lv_from) = nmax( val1 = 0 val2 = lv_len - 2048 ).
    FIND ALL OCCURRENCES OF `startxref` IN SECTION OFFSET lv_from OF mv_src RESULTS DATA(lt_hits).
    IF lt_hits IS INITIAL.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
    ENDIF.
    DATA(lv_pos) = lt_hits[ lines( lt_hits ) ]-offset + 9.
    rv = int_token( CHANGING cv_pos = lv_pos ).
    IF rv >= lv_len.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
    ENDIF.
  ENDMETHOD.

  METHOD read_xref.
    DATA(lv_pos) = skip_ws( iv_text = mv_src iv_pos = iv_off ).
    IF starts( iv_text = mv_src iv_pos = lv_pos iv_prefix = `xref` ) = abap_false.
      DATA(lv_head) = substring( val = mv_src off = lv_pos len = nmin( val1 = 40 val2 = strlen( mv_src ) - lv_pos ) ).
      FIND PCRE `^\d+\s+\d+\s+obj` IN lv_head.
      RAISE EXCEPTION NEW lcx_pdf( COND #( WHEN sy-subrc = 0 THEN gc_reason-xref_stream
                                            ELSE gc_reason-no_xref ) ).
    ENDIF.
    lv_pos = lv_pos + 4.
    DO.
      lv_pos = skip_ws( iv_text = mv_src iv_pos = lv_pos ).
      IF starts( iv_text = mv_src iv_pos = lv_pos iv_prefix = `trailer` ) = abap_true.
        lv_pos = lv_pos + 7.
        EXIT.
      ENDIF.
      DATA(lv_first) = int_token( CHANGING cv_pos = lv_pos ).
      DATA(lv_count) = int_token( CHANGING cv_pos = lv_pos ).
      DATA(lv_index) = 0.
      WHILE lv_index < lv_count.
        DATA(lv_offset) = int_token( CHANGING cv_pos = lv_pos ).
        DATA(lv_gen) = int_token( CHANGING cv_pos = lv_pos ).
        DATA(lv_start) = skip_ws( iv_text = mv_src iv_pos = lv_pos ).
        lv_pos = token_end( iv_text = mv_src iv_pos = lv_start ).
        DATA(lv_type) = substring( val = mv_src off = lv_start len = lv_pos - lv_start ).
        IF lv_type <> `n` AND lv_type <> `f`.
          RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
        ENDIF.
        " Sonraki (daha yeni) bölüm önce okunur: aynı numaranın eski kaydı yok sayılır.
        INSERT VALUE #( num    = lv_first + lv_index
                        gen    = lv_gen
                        offset = COND #( WHEN lv_type = `n` THEN lv_offset ELSE -1 ) ) INTO TABLE mt_xref.
        lv_index = lv_index + 1.
      ENDWHILE.
    ENDDO.
    DATA(lv_dict) = skip_ws( iv_text = mv_src iv_pos = lv_pos ).
    IF starts( iv_text = mv_src iv_pos = lv_dict iv_prefix = `<<` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
    ENDIF.
    rv = substring( val = mv_src off = lv_dict len = value_end( iv_text = mv_src iv_pos = lv_dict ) - lv_dict ).
  ENDMETHOD.

  METHOD int_token.
    DATA(lv_start) = skip_ws( iv_text = mv_src iv_pos = cv_pos ).
    cv_pos = token_end( iv_text = mv_src iv_pos = lv_start ).
    DATA(lv_token) = substring( val = mv_src off = lv_start len = cv_pos - lv_start ).
    IF lv_token IS INITIAL OR lv_token CN '0123456789' OR strlen( lv_token ) > 10
       OR ( strlen( lv_token ) = 10 AND lv_token > `2147483647` ).
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-no_xref ).
    ENDIF.
    rv = lv_token.
  ENDMETHOD.

  METHOD collect.
    DATA(lv_num) = ref_num( iv_ref ).
    IF lv_num = 0 OR iv_depth > 64 OR line_exists( mt_seen[ table_line = lv_num ] ).
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    INSERT lv_num INTO TABLE mt_seen.
    DATA(lv_dict) = obj_value( lv_num ).
    IF starts( iv_text = lv_dict iv_pos = 0 iv_prefix = `<<` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    " Kaynaklar ve MediaBox sayfa ağacında kalıtılır.
    DATA(lv_res) = dict_get( iv_dict = lv_dict iv_key = `Resources` ).
    IF lv_res IS INITIAL.
      lv_res = iv_res.
    ENDIF.
    DATA(lv_box) = dict_get( iv_dict = lv_dict iv_key = `MediaBox` ).
    IF lv_box IS INITIAL.
      lv_box = iv_box.
    ENDIF.
    DATA(lv_type) = dict_get( iv_dict = lv_dict iv_key = `Type` ).
    DATA(lv_kids) = dict_get( iv_dict = lv_dict iv_key = `Kids` ).
    IF lv_type = `/Page` OR ( lv_kids IS INITIAL AND lv_type <> `/Pages` ).
      APPEND VALUE #( num  = lv_num
                      gen  = mt_xref[ num = lv_num ]-gen
                      dict = lv_dict
                      res  = lv_res
                      box  = lv_box ) TO mt_pages.
      RETURN.
    ENDIF.
    DATA(lv_kids_arr) = resolve( lv_kids ).
    IF starts( iv_text = lv_kids_arr iv_pos = 0 iv_prefix = `[` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    DATA(lv_pos) = 1.
    DO.
      lv_pos = skip_ws( iv_text = lv_kids_arr iv_pos = lv_pos ).
      IF at( iv_text = lv_kids_arr iv_pos = lv_pos ) = `]` OR lv_pos >= strlen( lv_kids_arr ).
        EXIT.
      ENDIF.
      DATA(lv_end) = value_end( iv_text = lv_kids_arr iv_pos = lv_pos ).
      collect( iv_ref   = substring( val = lv_kids_arr off = lv_pos len = lv_end - lv_pos )
               iv_res   = lv_res
               iv_box   = lv_box
               iv_depth = iv_depth + 1 ).
      lv_pos = lv_end.
    ENDDO.
  ENDMETHOD.

  METHOD build.
    TYPES: BEGIN OF ty_form,
             box TYPE string,
             num TYPE i,
           END OF ty_form.
    DATA lt_forms TYPE HASHED TABLE OF ty_form WITH UNIQUE KEY box.

    mv_next = mv_size.
    " Özgün dosya satır sonuyla bitmeyebilir.
    mv_out = mv_lf.
    DATA(lv_text) = pdf_text( iv_text ).
    DATA(lv_chars) = nmin( val1 = strlen( iv_text ) val2 = gc_max_text ).
    DATA(lv_font) = add_obj( `<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>` ).
    DATA(lv_gs) = add_obj( `<< /Type /ExtGState /ca 0.18 /CA 0.18 >>` ).
    DATA(lv_q) = add_stream( iv_dict = `` iv_data = |q{ mv_lf }| ).

    LOOP AT mt_pages INTO DATA(ls_page).
      DATA(ls_box) = box( ls_page-box ).
      DATA(lv_box) = |[{ num( ls_box-x0 ) } { num( ls_box-y0 ) } { num( ls_box-x1 ) } { num( ls_box-y1 ) }]|.
      DATA(lv_form) = VALUE i( lt_forms[ box = lv_box ]-num OPTIONAL ).
      IF lv_form = 0.
        lv_form = add_stream( iv_dict = |/Type /XObject /Subtype /Form /BBox { lv_box } |
                                     && |/Resources << /Font << /F1 { lv_font } 0 R >> |
                                     && |/ExtGState << /G1 { lv_gs } 0 R >> >>|
                              iv_data = overlay( is_box = ls_box iv_text = lv_text iv_chars = lv_chars ) ).
        INSERT VALUE #( box = lv_box num = lv_form ) INTO TABLE lt_forms.
      ENDIF.

      DATA(lv_res) = resolve( ls_page-res ).
      IF starts( iv_text = lv_res iv_pos = 0 iv_prefix = `<<` ) = abap_false.
        lv_res = `<<>>`.
      ENDIF.
      DATA(lv_xobj) = resolve( dict_get( iv_dict = lv_res iv_key = `XObject` ) ).
      IF starts( iv_text = lv_xobj iv_pos = 0 iv_prefix = `<<` ) = abap_false.
        lv_xobj = `<<>>`.
      ENDIF.
      DATA(lv_name) = `ZdhWm`.
      DATA(lv_try) = 0.
      WHILE dict_get( iv_dict = lv_xobj iv_key = lv_name ) IS NOT INITIAL.
        lv_try = lv_try + 1.
        lv_name = |ZdhWm{ lv_try }|.
      ENDWHILE.
      lv_xobj = dict_set( iv_dict = lv_xobj iv_key = lv_name iv_value = |{ lv_form } 0 R| ).
      lv_res = dict_set( iv_dict = lv_res iv_key = `XObject` iv_value = lv_xobj ).

      DATA(lv_over) = add_stream( iv_dict = `` iv_data = |{ mv_lf }Q q /{ lv_name } Do Q{ mv_lf }| ).
      DATA(lv_refs) = content_refs( dict_get( iv_dict = ls_page-dict iv_key = `Contents` ) ).
      DATA(lv_page) = dict_set( iv_dict  = ls_page-dict
                                iv_key   = `Contents`
                                iv_value = |[{ lv_q } 0 R { lv_refs } { lv_over } 0 R]| ).
      lv_page = dict_set( iv_dict = lv_page iv_key = `Resources` iv_value = lv_res ).
      put_obj( iv_num = ls_page-num iv_gen = ls_page-gen iv_body = lv_page ).
    ENDLOOP.
    write_xref( ).
  ENDMETHOD.

  METHOD write_xref.
    DATA(lv_xref) = mv_base + strlen( mv_out ).
    SORT mt_new BY num.
    " 0 numaralı serbest kayıt: bazı okuyucular ilk alt bölümün 0'dan başlamasını bekler.
    mv_out = |{ mv_out }xref{ mv_lf }0 1{ mv_lf }0000000000 65535 f{ mv_cr }{ mv_lf }|.
    DATA(lv_from) = 1.
    WHILE lv_from <= lines( mt_new ).
      DATA(lv_to) = lv_from.
      WHILE lv_to < lines( mt_new ) AND mt_new[ lv_to + 1 ]-num = mt_new[ lv_to ]-num + 1.
        lv_to = lv_to + 1.
      ENDWHILE.
      mv_out = |{ mv_out }{ mt_new[ lv_from ]-num } { lv_to - lv_from + 1 }{ mv_lf }|.
      LOOP AT mt_new INTO DATA(ls_new) FROM lv_from TO lv_to.
        mv_out = |{ mv_out }{ ls_new-offset WIDTH = 10 ALIGN = RIGHT PAD = '0' } |
              && |{ ls_new-gen WIDTH = 5 ALIGN = RIGHT PAD = '0' } n{ mv_cr }{ mv_lf }|.
      ENDLOOP.
      lv_from = lv_to + 1.
    ENDWHILE.
    mv_out = |{ mv_out }trailer{ mv_lf }<< /Size { mv_next } /Root { mv_root }|
          && COND string( WHEN mv_info IS NOT INITIAL THEN | /Info { mv_info }| )
          && COND string( WHEN mv_id IS NOT INITIAL THEN | /ID { mv_id }| )
          && | /Prev { mv_prev } >>{ mv_lf }startxref{ mv_lf }{ lv_xref }{ mv_lf }%%EOF{ mv_lf }|.
  ENDMETHOD.

  METHOD content_refs.
    IF iv_contents IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_arr) = iv_contents.
    IF starts( iv_text = lv_arr iv_pos = 0 iv_prefix = `[` ) = abap_false.
      DATA(lv_num) = ref_num( iv_contents ).
      IF lv_num = 0.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
      ENDIF.
      lv_arr = obj_value( lv_num ).
      IF starts( iv_text = lv_arr iv_pos = 0 iv_prefix = `[` ) = abap_false.
        " Tek içerik akışı.
        rv = iv_contents.
        RETURN.
      ENDIF.
    ENDIF.
    rv = substring( val = lv_arr off = 1 len = strlen( lv_arr ) - 2 ).
  ENDMETHOD.

  METHOD box.
    DATA lt_num TYPE STANDARD TABLE OF f WITH EMPTY KEY.
    DATA lv_value TYPE f.
    DATA(lv_box) = COND string( WHEN iv_box IS NOT INITIAL THEN resolve( iv_box ) ).
    IF starts( iv_text = lv_box iv_pos = 0 iv_prefix = `[` ) = abap_true.
      DATA(lv_pos) = 1.
      DO 4 TIMES.
        lv_pos = skip_ws( iv_text = lv_box iv_pos = lv_pos ).
        DATA(lv_end) = token_end( iv_text = lv_box iv_pos = lv_pos ).
        DATA(lv_token) = substring( val = lv_box off = lv_pos len = lv_end - lv_pos ).
        IF lv_token IS INITIAL OR lv_token CN '0123456789.+-'.
          EXIT.
        ENDIF.
        TRY.
            lv_value = CONV decfloat34( lv_token ).
          CATCH cx_sy_conversion_error.
            EXIT.
        ENDTRY.
        APPEND lv_value TO lt_num.
        lv_pos = lv_end.
      ENDDO.
    ENDIF.
    IF lines( lt_num ) = 4.
      rs = VALUE #( x0 = nmin( val1 = lt_num[ 1 ] val2 = lt_num[ 3 ] )
                    y0 = nmin( val1 = lt_num[ 2 ] val2 = lt_num[ 4 ] )
                    x1 = nmax( val1 = lt_num[ 1 ] val2 = lt_num[ 3 ] )
                    y1 = nmax( val1 = lt_num[ 2 ] val2 = lt_num[ 4 ] ) ).
    ENDIF.
    IF rs-x1 - rs-x0 < 1 OR rs-y1 - rs-y0 < 1.
      " US Letter: MediaBox okunamadı.
      rs = VALUE #( x0 = 0 y0 = 0 x1 = 612 y1 = 792 ).
    ENDIF.
  ENDMETHOD.

  METHOD overlay.
    " Sayfa köşegeni boyunca satırlar; her satırda metin tekrarlanır (ekran katmanıyla aynı görünüm).
    DATA(lv_w) = is_box-x1 - is_box-x0.
    DATA(lv_h) = is_box-y1 - is_box-y0.
    DATA(lv_diag) = sqrt( lv_w * lv_w + lv_h * lv_h ).
    DATA(lv_cos) = lv_w / lv_diag.
    DATA(lv_sin) = lv_h / lv_diag.
    DATA(lv_size) = nmin( val1 = nmax( val1 = nmin( val1 = lv_w val2 = lv_h ) / 22 val2 = 8 ) val2 = 48 ).
    " Helvetica ortalama karakter genişliği ~0,5 em.
    DATA(lv_step) = nmax( val1 = iv_chars val2 = 1 ) * lv_size / 2 + lv_size * 3.
    DATA lv_reps TYPE i.
    DATA lv_rows TYPE i.
    lv_reps = nmin( val1 = ceil( lv_diag / lv_step ) + 1 val2 = 20 ).
    lv_rows = nmin( val1 = ceil( lv_diag / ( lv_size * 5 ) / 2 ) val2 = 20 ).
    DATA(lv_row_len) = lv_reps * lv_step.
    DATA(lv_cx) = is_box-x0 + lv_w / 2.
    DATA(lv_cy) = is_box-y0 + lv_h / 2.
    DATA(lv_matrix) = |{ num( lv_cos ) } { num( lv_sin ) } { num( 0 - lv_sin ) } { num( lv_cos ) }|.

    rv = |q /G1 gs 0.5 0.5 0.5 rg BT /F1 { num( lv_size ) } Tf{ mv_lf }|.
    DATA(lv_k) = 0 - lv_rows.
    WHILE lv_k <= lv_rows.
      DATA(lv_across) = lv_k * lv_size * 5.
      DATA(lv_j) = 0.
      WHILE lv_j < lv_reps.
        DATA(lv_along) = lv_j * lv_step - lv_row_len / 2.
        DATA(lv_x) = lv_cx + lv_along * lv_cos - lv_across * lv_sin.
        DATA(lv_y) = lv_cy + lv_along * lv_sin + lv_across * lv_cos.
        rv = |{ rv }{ lv_matrix } { num( lv_x ) } { num( lv_y ) } Tm ({ iv_text }) Tj{ mv_lf }|.
        lv_j = lv_j + 1.
      ENDWHILE.
      lv_k = lv_k + 1.
    ENDWHILE.
    rv = |{ rv }ET Q|.
  ENDMETHOD.

  METHOD put_obj.
    APPEND VALUE #( num = iv_num gen = iv_gen offset = mv_base + strlen( mv_out ) ) TO mt_new.
    mv_out = |{ mv_out }{ iv_num } { iv_gen } obj{ mv_lf }{ iv_body }{ mv_lf }endobj{ mv_lf }|.
  ENDMETHOD.

  METHOD add_obj.
    rv = mv_next.
    mv_next = mv_next + 1.
    put_obj( iv_num = rv iv_gen = 0 iv_body = iv_body ).
  ENDMETHOD.

  METHOD add_stream.
    rv = add_obj( |<< { iv_dict }/Length { strlen( iv_data ) } >>{ mv_lf }stream{ mv_lf }{ iv_data }{ mv_lf }endstream| ).
  ENDMETHOD.

  METHOD obj_value.
    DATA(ls_xref) = VALUE ty_xref( mt_xref[ num = iv_num ] OPTIONAL ).
    IF ls_xref-num = 0 OR ls_xref-offset < 0 OR ls_xref-offset >= strlen( mv_src ).
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    " "num gen obj" başlığı xref konumunu doğrular.
    DATA(lv_pos) = ls_xref-offset.
    DATA(lv_num) = int_token( CHANGING cv_pos = lv_pos ).
    int_token( CHANGING cv_pos = lv_pos ).
    lv_pos = skip_ws( iv_text = mv_src iv_pos = lv_pos ).
    IF lv_num <> iv_num OR starts( iv_text = mv_src iv_pos = lv_pos iv_prefix = `obj` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    DATA(lv_start) = skip_ws( iv_text = mv_src iv_pos = lv_pos + 3 ).
    rv = substring( val = mv_src off = lv_start len = value_end( iv_text = mv_src iv_pos = lv_start ) - lv_start ).
  ENDMETHOD.

  METHOD resolve.
    DATA(lv_num) = ref_num( iv_value ).
    rv = COND #( WHEN lv_num > 0 THEN obj_value( lv_num ) ELSE iv_value ).
  ENDMETHOD.

  METHOD ref_num.
    FIND PCRE `^\s*(\d{1,9})\s+\d+\s+R\s*$` IN iv_value SUBMATCHES DATA(lv_num).
    IF sy-subrc = 0.
      rv = lv_num.
    ENDIF.
  ENDMETHOD.

  METHOD entries.
    CLEAR: et, ev_close.
    DATA(lv_pos) = skip_ws( iv_text = iv_dict iv_pos = 0 ).
    IF starts( iv_text = iv_dict iv_pos = lv_pos iv_prefix = `<<` ) = abap_false.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    lv_pos = lv_pos + 2.
    DO.
      lv_pos = skip_ws( iv_text = iv_dict iv_pos = lv_pos ).
      IF starts( iv_text = iv_dict iv_pos = lv_pos iv_prefix = `>>` ) = abap_true.
        ev_close = lv_pos.
        RETURN.
      ENDIF.
      IF at( iv_text = iv_dict iv_pos = lv_pos ) <> `/`.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
      ENDIF.
      DATA(lv_key_end) = token_end( iv_text = iv_dict iv_pos = lv_pos + 1 ).
      DATA(lv_vstart) = skip_ws( iv_text = iv_dict iv_pos = lv_key_end ).
      DATA(lv_vend) = value_end( iv_text = iv_dict iv_pos = lv_vstart ).
      APPEND VALUE #( key    = substring( val = iv_dict off = lv_pos + 1 len = lv_key_end - lv_pos - 1 )
                      vstart = lv_vstart
                      vend   = lv_vend ) TO et.
      lv_pos = lv_vend.
    ENDDO.
  ENDMETHOD.

  METHOD dict_get.
    IF iv_dict IS INITIAL.
      RETURN.
    ENDIF.
    entries( EXPORTING iv_dict = iv_dict IMPORTING et = DATA(lt_entries) ).
    READ TABLE lt_entries INTO DATA(ls_entry) WITH KEY key = iv_key.
    IF sy-subrc = 0.
      rv = substring( val = iv_dict off = ls_entry-vstart len = ls_entry-vend - ls_entry-vstart ).
    ENDIF.
  ENDMETHOD.

  METHOD dict_set.
    entries( EXPORTING iv_dict = iv_dict IMPORTING et = DATA(lt_entries) ev_close = DATA(lv_close) ).
    READ TABLE lt_entries INTO DATA(ls_entry) WITH KEY key = iv_key.
    IF sy-subrc = 0.
      rv = substring( val = iv_dict len = ls_entry-vstart ) && iv_value && substring( val = iv_dict off = ls_entry-vend ).
    ELSE.
      DATA(lv_sep) = COND string( WHEN at( iv_text = iv_dict iv_pos = lv_close - 1 ) CA mv_ws THEN `` ELSE ` ` ).
      rv = substring( val = iv_dict len = lv_close ) && lv_sep && |/{ iv_key } { iv_value } |
        && substring( val = iv_dict off = lv_close ).
    ENDIF.
  ENDMETHOD.

  METHOD value_end.
    DATA(lv_len) = strlen( iv_text ).
    rv = skip_ws( iv_text = iv_text iv_pos = iv_pos ).
    IF rv >= lv_len.
      RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
    ENDIF.
    DATA(lv_c) = at( iv_text = iv_text iv_pos = rv ).
    CASE lv_c.
      WHEN `/`.
        rv = token_end( iv_text = iv_text iv_pos = rv + 1 ).
      WHEN `(`.
        DATA(lv_depth) = 0.
        WHILE rv < lv_len.
          lv_c = at( iv_text = iv_text iv_pos = rv ).
          IF lv_c = `\`.
            rv = rv + 2.
            CONTINUE.
          ELSEIF lv_c = `(`.
            lv_depth = lv_depth + 1.
          ELSEIF lv_c = `)`.
            lv_depth = lv_depth - 1.
            IF lv_depth = 0.
              rv = rv + 1.
              RETURN.
            ENDIF.
          ENDIF.
          rv = rv + 1.
        ENDWHILE.
        RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
      WHEN `<`.
        IF starts( iv_text = iv_text iv_pos = rv iv_prefix = `<<` ) = abap_true.
          rv = rv + 2.
          DO.
            rv = skip_ws( iv_text = iv_text iv_pos = rv ).
            IF starts( iv_text = iv_text iv_pos = rv iv_prefix = `>>` ) = abap_true.
              rv = rv + 2.
              RETURN.
            ENDIF.
            rv = value_end( iv_text = iv_text iv_pos = rv ).
          ENDDO.
        ENDIF.
        FIND `>` IN SECTION OFFSET rv OF iv_text MATCH OFFSET DATA(lv_gt).
        IF sy-subrc <> 0.
          RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
        ENDIF.
        rv = lv_gt + 1.
      WHEN `[`.
        rv = rv + 1.
        DO.
          rv = skip_ws( iv_text = iv_text iv_pos = rv ).
          IF at( iv_text = iv_text iv_pos = rv ) = `]`.
            rv = rv + 1.
            RETURN.
          ENDIF.
          rv = value_end( iv_text = iv_text iv_pos = rv ).
        ENDDO.
      WHEN OTHERS.
        DATA(lv_start) = rv.
        rv = token_end( iv_text = iv_text iv_pos = rv ).
        IF rv = lv_start.
          RAISE EXCEPTION NEW lcx_pdf( gc_reason-bad_object ).
        ENDIF.
        " Dolaylı başvuru: num gen R
        IF substring( val = iv_text off = lv_start len = rv - lv_start ) CO '0123456789'.
          DATA(lv_p2) = skip_ws( iv_text = iv_text iv_pos = rv ).
          DATA(lv_e2) = token_end( iv_text = iv_text iv_pos = lv_p2 ).
          IF lv_e2 > lv_p2 AND substring( val = iv_text off = lv_p2 len = lv_e2 - lv_p2 ) CO '0123456789'.
            DATA(lv_p3) = skip_ws( iv_text = iv_text iv_pos = lv_e2 ).
            IF token_end( iv_text = iv_text iv_pos = lv_p3 ) = lv_p3 + 1 AND at( iv_text = iv_text iv_pos = lv_p3 ) = `R`.
              rv = lv_p3 + 1.
            ENDIF.
          ENDIF.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD skip_ws.
    DATA(lv_len) = strlen( iv_text ).
    rv = iv_pos.
    WHILE rv < lv_len.
      DATA(lv_c) = substring( val = iv_text off = rv len = 1 ).
      IF lv_c CA mv_ws OR lv_c = cl_abap_char_utilities=>minchar.
        rv = rv + 1.
      ELSEIF lv_c = `%`.
        " Yorum satır sonuna dek.
        WHILE rv < lv_len AND substring( val = iv_text off = rv len = 1 ) <> mv_lf
              AND substring( val = iv_text off = rv len = 1 ) <> mv_cr.
          rv = rv + 1.
        ENDWHILE.
      ELSE.
        EXIT.
      ENDIF.
    ENDWHILE.
  ENDMETHOD.

  METHOD token_end.
    DATA(lv_len) = strlen( iv_text ).
    rv = iv_pos.
    WHILE rv < lv_len.
      DATA(lv_c) = substring( val = iv_text off = rv len = 1 ).
      IF lv_c CA mv_ws OR lv_c CA mv_delim OR lv_c = cl_abap_char_utilities=>minchar.
        EXIT.
      ENDIF.
      rv = rv + 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD at.
    IF iv_pos >= 0 AND iv_pos < strlen( iv_text ).
      rv = substring( val = iv_text off = iv_pos len = 1 ).
    ENDIF.
  ENDMETHOD.

  METHOD starts.
    DATA(lv_len) = strlen( iv_prefix ).
    IF iv_pos >= 0 AND iv_pos + lv_len <= strlen( iv_text ).
      rv = xsdbool( substring( val = iv_text off = iv_pos len = lv_len ) = iv_prefix ).
    ENDIF.
  ENDMETHOD.

  METHOD num.
    DATA lv_p TYPE p LENGTH 16 DECIMALS 3.
    lv_p = iv_value.
    rv = |{ lv_p }|.
  ENDMETHOD.

ENDCLASS.
