"! DOCX değişiklik izleme (plan M4 Ruling 8): word/document.xml'deki w:ins / w:del öğelerini
"! listeler, kabul ya da ret uygular. Word ve OnlyOffice "w" önekini kullanır; metin kutusu
"! içindeki iç içe paragraflar ayrı paragraf sayılmaz.
CLASS zcl_dh_docx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_rev,
             id     TYPE string,
             kind   TYPE c LENGTH 1,
             author TYPE string,
             date   TYPE timestampl,
             text   TYPE string,
             para   TYPE i,
           END OF ty_rev,
           tt_rev TYPE STANDARD TABLE OF ty_rev WITH EMPTY KEY,
           BEGIN OF ty_para,
             no   TYPE i,
             text TYPE string,
           END OF ty_para,
           tt_para TYPE STANDARD TABLE OF ty_para WITH EMPTY KEY.
    "! Bekleyen değişiklikler belge sırasıyla; ZIP/DOCX değilse boş.
    CLASS-METHODS revisions
      IMPORTING iv_file   TYPE xstring
      RETURNING VALUE(rt) TYPE tt_rev.
    "! it_ids boşsa tümü; tümünü kabulde biçim değişiklikleri de kabul edilir.
    CLASS-METHODS decide
      IMPORTING iv_file   TYPE xstring
                it_ids    TYPE string_table
                iv_accept TYPE abap_bool
      RETURNING VALUE(rv) TYPE xstring
      RAISING   zcx_dh.
    "! Kabul edilmiş görünüm: eklemeler var, silmeler yok; boş paragraflar atlanır.
    CLASS-METHODS paragraphs
      IMPORTING iv_file   TYPE xstring
      RETURNING VALUE(rt) TYPE string_table.
    "! paragraphs gibi, ama her satır belgedeki paragraf sırasını (boşlar dahil sayılır) taşır:
    "! revisions'daki para ile aynı numaralama.
    CLASS-METHODS numbered
      IMPORTING iv_file   TYPE xstring
      RETURNING VALUE(rt) TYPE tt_para.
    CLASS-METHODS count
      IMPORTING iv_file   TYPE xstring
      RETURNING VALUE(rv) TYPE i.
  PRIVATE SECTION.
    CONSTANTS c_part TYPE string VALUE `word/document.xml`.
    CONSTANTS c_rev TYPE string VALUE `(?s)<w:(ins|del)(\s[^>]*)?(?<!/)>(.*?)</w:\1>`.
    CONSTANTS c_para_open TYPE string VALUE `<w:p(?:\s[^>]*)?(?<!/)>`.
    CONSTANTS c_para TYPE string VALUE `(?s)<w:p(?:\s[^>]*)?(?<!/)>(.*?)</w:p>`.
    CONSTANTS c_text TYPE string VALUE `(?s)<w:(?:t|delText)(?:\s[^>]*)?(?<!/)>(.*?)</w:(?:t|delText)>`.
    CLASS-METHODS read_xml
      IMPORTING iv_file   TYPE xstring
      EXPORTING eo_zip    TYPE REF TO cl_abap_zip
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS revs_of
      IMPORTING iv_xml    TYPE string
      RETURNING VALUE(rt) TYPE tt_rev.
    CLASS-METHODS decide_xml
      IMPORTING iv_xml    TYPE string
                it_ids    TYPE string_table
                iv_accept TYPE abap_bool
      RETURNING VALUE(rv) TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS attr
      IMPORTING iv_attrs  TYPE string
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS text_of
      IMPORTING iv_xml    TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS unescape
      IMPORTING iv        TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS sub
      IMPORTING iv_text   TYPE string
                is_sub    TYPE submatch_result
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_docx IMPLEMENTATION.
  METHOD revisions.
    rt = revs_of( read_xml( iv_file ) ).
  ENDMETHOD.

  METHOD count.
    rv = lines( revisions( iv_file ) ).
  ENDMETHOD.

  METHOD paragraphs.
    rt = VALUE #( FOR ls_p IN numbered( iv_file ) ( ls_p-text ) ).
  ENDMETHOD.

  METHOD numbered.
    DATA(lv_xml) = read_xml( iv_file ).
    IF lv_xml IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        lv_xml = decide_xml( iv_xml = lv_xml it_ids = VALUE #( ) iv_accept = abap_true ).
      CATCH zcx_dh.
        RETURN.                                        " tümü için kimlik denetimi olmaz
    ENDTRY.
    FIND ALL OCCURRENCES OF PCRE c_para IN lv_xml RESULTS DATA(lt_para).
    LOOP AT lt_para INTO DATA(ls_para).
      DATA(lv_no) = sy-tabix.                          " text_of sy-tabix'i değiştirir
      DATA(lv_text) = text_of( sub( iv_text = lv_xml is_sub = ls_para-submatches[ 1 ] ) ).
      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( no = lv_no text = lv_text ) TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD decide.
    DATA lo_zip TYPE REF TO cl_abap_zip.
    DATA(lv_xml) = read_xml( EXPORTING iv_file = iv_file IMPORTING eo_zip = lo_zip ).
    IF lv_xml IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '134' ).
    ENDIF.
    lv_xml = decide_xml( iv_xml = lv_xml it_ids = it_ids iv_accept = iv_accept ).
    lo_zip->delete( EXPORTING name = c_part EXCEPTIONS OTHERS = 1 ).
    lo_zip->add( name = c_part content = cl_abap_codepage=>convert_to( lv_xml ) ).
    rv = lo_zip->save( ).
  ENDMETHOD.

  METHOD read_xml.
    DATA lv_x TYPE xstring.
    CLEAR eo_zip.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->load( EXPORTING zip = iv_file EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    lo_zip->get( EXPORTING name = c_part IMPORTING content = lv_x EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0 OR lv_x IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        rv = cl_abap_codepage=>convert_from( lv_x ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    eo_zip = lo_zip.
  ENDMETHOD.

  METHOD revs_of.
    IF iv_xml IS INITIAL.
      RETURN.
    ENDIF.
    FIND ALL OCCURRENCES OF PCRE c_para_open IN iv_xml RESULTS DATA(lt_open).
    FIND ALL OCCURRENCES OF PCRE c_rev IN iv_xml RESULTS DATA(lt_rev).
    LOOP AT lt_rev INTO DATA(ls_m).
      DATA(lv_attrs) = sub( iv_text = iv_xml is_sub = ls_m-submatches[ 2 ] ).
      DATA(lv_date) = attr( iv_attrs = lv_attrs iv_name = `date` ).
      REPLACE ALL OCCURRENCES OF PCRE `\D` IN lv_date WITH ``.
      DATA(ls_rev) = VALUE ty_rev(
        id     = attr( iv_attrs = lv_attrs iv_name = `id` )
        kind   = COND #( WHEN sub( iv_text = iv_xml is_sub = ls_m-submatches[ 1 ] ) = `ins` THEN 'I' ELSE 'D' )
        author = attr( iv_attrs = lv_attrs iv_name = `author` )
        text   = text_of( sub( iv_text = iv_xml is_sub = ls_m-submatches[ 3 ] ) ) ).
      IF strlen( lv_date ) >= 14.
        ls_rev-date = lv_date(14).
      ENDIF.
      LOOP AT lt_open TRANSPORTING NO FIELDS WHERE offset < ls_m-offset.
        ls_rev-para += 1.
      ENDLOOP.
      APPEND ls_rev TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD decide_xml.
    rv = iv_xml.
    FIND ALL OCCURRENCES OF PCRE c_rev IN rv RESULTS DATA(lt_rev).
    DATA(lt_known) = revs_of( rv ).
    LOOP AT it_ids INTO DATA(lv_id).
      IF NOT line_exists( lt_known[ id = lv_id ] ).
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = lv_id ).
      ENDIF.
    ENDLOOP.
    " Sondan başa: önceki konumlar geçerli kalır.
    DATA(lv_i) = lines( lt_rev ).
    WHILE lv_i > 0.
      DATA(ls_m) = lt_rev[ lv_i ].
      DATA(ls_known) = lt_known[ lv_i ].
      lv_i -= 1.
      IF it_ids IS NOT INITIAL AND NOT line_exists( it_ids[ table_line = ls_known-id ] ).
        CONTINUE.
      ENDIF.
      DATA(lv_inner) = sub( iv_text = rv is_sub = ls_m-submatches[ 3 ] ).
      " Ekleme kabul / silme ret → sarmalayıcı kalkar; ekleme ret / silme kabul → öğe gider.
      DATA(lv_keep) = xsdbool( ( ls_known-kind = 'I' AND iv_accept = abap_true )
                            OR ( ls_known-kind = 'D' AND iv_accept = abap_false ) ).
      IF lv_keep = abap_true AND ls_known-kind = 'D'.
        REPLACE ALL OCCURRENCES OF `<w:delText` IN lv_inner WITH `<w:t`.
        REPLACE ALL OCCURRENCES OF `</w:delText>` IN lv_inner WITH `</w:t>`.
      ENDIF.
      rv = substring( val = rv len = ls_m-offset ) && COND string( WHEN lv_keep = abap_true THEN lv_inner )
           && substring( val = rv off = ls_m-offset + ls_m-length ).
    ENDWHILE.
    IF it_ids IS INITIAL AND iv_accept = abap_true.
      " Biçim değişiklikleri ve paragraf işareti izleri kabulde silinir; retten etkilenmez.
      REPLACE ALL OCCURRENCES OF PCRE `(?s)<w:(rPrChange|pPrChange)(?:\s[^>]*)?(?<!/)>.*?</w:\1>` IN rv WITH ``.
      REPLACE ALL OCCURRENCES OF PCRE `<w:(?:rPrChange|pPrChange|ins|del)(?:\s[^>]*)?/>` IN rv WITH ``.
    ENDIF.
  ENDMETHOD.

  METHOD attr.
    FIND PCRE |\\bw:{ iv_name }="([^"]*)"| IN iv_attrs SUBMATCHES rv.
    rv = unescape( rv ).
  ENDMETHOD.

  METHOD text_of.
    FIND ALL OCCURRENCES OF PCRE c_text IN iv_xml RESULTS DATA(lt_t).
    LOOP AT lt_t INTO DATA(ls_t).
      rv = rv && sub( iv_text = iv_xml is_sub = ls_t-submatches[ 1 ] ).
    ENDLOOP.
    rv = unescape( rv ).
  ENDMETHOD.

  METHOD unescape.
    rv = iv.
    REPLACE ALL OCCURRENCES OF `&lt;` IN rv WITH `<`.
    REPLACE ALL OCCURRENCES OF `&gt;` IN rv WITH `>`.
    REPLACE ALL OCCURRENCES OF `&quot;` IN rv WITH `"`.
    REPLACE ALL OCCURRENCES OF `&apos;` IN rv WITH `'`.
    REPLACE ALL OCCURRENCES OF `&amp;` IN rv WITH `&`.
  ENDMETHOD.

  METHOD sub.
    IF is_sub-offset >= 0 AND is_sub-length > 0.
      rv = substring( val = iv_text off = is_sub-offset len = is_sub-length ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
