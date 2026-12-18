"! <p class="shorttext synchronized">DocHub cabinet template check</p>
"! Kabinet şablonu doğrulaması (plan M7c Ruling 6). Düzey listesi taslaktan ya da etkin kayıttan gelir.
"! 160 düzey yok · 161 düzey adı boş · 162 kalıptaki {alan} bu ya da üst düzeylerin üst verisinde yok ·
"! 163 otomatik alt klasörde bilinmeyen belge türü · 164 aynı adlı iki alt klasör.
CLASS zcl_dh_cab_tpl DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_level,
             seq      TYPE i,
             name     TYPE string,
             pattern  TYPE string,
             meta     TYPE string,
             auto_sub TYPE string,
           END OF ty_level,
           tt_level TYPE STANDARD TABLE OF ty_level WITH EMPTY KEY.
    TYPES: BEGIN OF ty_issue,
             level TYPE i,
             msgno TYPE symsgno,
             v1    TYPE string,
           END OF ty_issue,
           tt_issue TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY.
    TYPES: BEGIN OF ty_sub,
             name  TYPE string,
             types TYPE string_table,
           END OF ty_sub,
           tt_sub TYPE STANDARD TABLE OF ty_sub WITH EMPTY KEY.
    "! @parameter it_levels | sırasıyla (seq) düzeyler
    CLASS-METHODS check
      IMPORTING it_levels TYPE tt_level
      RETURNING VALUE(rt) TYPE tt_issue.
    "! Sorunun oturum dilinde metni (ZDH ileti sınıfı; &1 = v1, &2 = düzey).
    CLASS-METHODS text
      IMPORTING is_issue  TYPE ty_issue
      RETURNING VALUE(rv) TYPE string.
    "! Otomatik alt klasörler JSON'u: [{"name":"Faturalar","types":["ZFI_INV"]}]; bozuk JSON boş liste.
    CLASS-METHODS parse_subs
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE tt_sub.
    "! Kalıptaki {alan} yer tutucuları, sırasıyla.
    CLASS-METHODS placeholders
      IMPORTING iv_pattern TYPE string
      RETURNING VALUE(rt)  TYPE string_table.
ENDCLASS.

CLASS zcl_dh_cab_tpl IMPLEMENTATION.
  METHOD check.
    DATA lt_meta TYPE string_table.
    DATA lt_own TYPE string_table.
    DATA lt_names TYPE string_table.
    IF it_levels IS INITIAL.
      rt = VALUE #( ( level = 0 msgno = '160' ) ).
      RETURN.
    ENDIF.
    LOOP AT it_levels INTO DATA(ls_level).
      IF condense( ls_level-name ) = ``.
        APPEND VALUE #( level = ls_level-seq msgno = '161' ) TO rt.
      ENDIF.
      " Üst veri bu düzeyde ve üst düzeylerde birikir.
      SPLIT ls_level-meta AT `;` INTO TABLE lt_own.
      LOOP AT lt_own INTO DATA(lv_meta).
        APPEND condense( lv_meta ) TO lt_meta.
      ENDLOOP.
      LOOP AT placeholders( ls_level-pattern ) INTO DATA(lv_ph).
        IF NOT line_exists( lt_meta[ table_line = lv_ph ] ).
          APPEND VALUE #( level = ls_level-seq msgno = '162' v1 = lv_ph ) TO rt.
        ENDIF.
      ENDLOOP.
      CLEAR lt_names.
      LOOP AT parse_subs( ls_level-auto_sub ) INTO DATA(ls_sub).
        DATA(lv_name) = condense( ls_sub-name ).
        IF line_exists( lt_names[ table_line = lv_name ] ).
          APPEND VALUE #( level = ls_level-seq msgno = '164' v1 = lv_name ) TO rt.
        ENDIF.
        APPEND lv_name TO lt_names.
        LOOP AT ls_sub-types INTO DATA(lv_type).
          DATA(lv_doctype) = CONV zdh_doctype( to_upper( condense( lv_type ) ) ).
          SELECT SINGLE @abap_true FROM zdh_dtype WHERE doctype = @lv_doctype INTO @DATA(lv_known).
          IF lv_known = abap_false.
            APPEND VALUE #( level = ls_level-seq msgno = '163' v1 = lv_type ) TO rt.
          ENDIF.
          CLEAR lv_known.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD text.
    DATA(lv_level) = |{ is_issue-level }|.
    MESSAGE ID 'ZDH' TYPE 'E' NUMBER is_issue-msgno WITH is_issue-v1 lv_level INTO rv.
  ENDMETHOD.

  METHOD parse_subs.
    IF iv_json IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        /ui2/cl_json=>deserialize( EXPORTING json = iv_json CHANGING data = rt ).
      CATCH cx_root.
        CLEAR rt.
    ENDTRY.
  ENDMETHOD.

  METHOD placeholders.
    FIND ALL OCCURRENCES OF REGEX `\{([^{}]+)\}` IN iv_pattern RESULTS DATA(lt_hits).
    LOOP AT lt_hits INTO DATA(ls_hit).
      DATA(ls_sub) = ls_hit-submatches[ 1 ].
      APPEND condense( substring( val = iv_pattern off = ls_sub-offset len = ls_sub-length ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
