"! <p class="shorttext synchronized">DocHub flow expression language</p>
"! Akış ifade dili (spec 6.2): koşullar (C_EXPR) ve atama adımı kullanır.
"! Ayrıştırma: elle yazılmış tokenizer → özyinelemeli iniş → AST düğüm tablosu (indeksli, REF yok).
"! Her değerlendirmede yeniden ayrıştırılır; önbellek yok.
"! Değerler: sayı (12, 3.5), 'metin' ('' kaçış), TRUE/FALSE, NULL (boş metin), değişken,
"! DOC.DOCTYPE|SECTOR|UNIT|DECISION|TITLE|BOTYPE|BOKEY, IDX.<alan>.
"! Öncelik (düşükten yükseğe): OR, AND, NOT, = <> < <= > >= (zincirlenmez), &, + -, * /, tekli -, ().
"! Karşılaştırma zcl_dh_wf_cond ile aynı: iki taraf sayıya dönüşürse sayısal, değilse harf duyarsız metin.
"! AND/OR kısa devre yapar; IF(c,a,b) yalnız seçilen dalı değerlendirir.
"! CONTAINS/STARTS harf duyarsızdır; boş aranan metin doğrudur. SUBSTR başlangıcı 1'den sayar.
"! TODAY D (YYYYMMDD), NOW S (YYYYMMDDhhmmss) döner; ikisi de motorun now( ) dikişini kullanır, saat dilimi UTC.
"! Hatalar: 178 sözdizimi/tip (konum, belirteç ya da işleç), 179 değişken (ortamdan), 181 sıfıra bölme,
"! 182 uzunluk > 1000 ya da iç içe parantez/fonksiyon derinliği > 20, 193 bilinmeyen fonksiyon.
CLASS zcl_dh_wf_expr DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! kind: S metin, N sayı, D tarih (s = YYYYMMDD), B mantıksal.
    TYPES ty_val TYPE zif_dh_wf_expr_env=>ty_val.

    CONSTANTS gc_max_len TYPE i VALUE 1000.
    CONSTANTS gc_max_depth TYPE i VALUE 20.

    CLASS-METHODS eval
      IMPORTING iv_expr   TYPE string
                io_env    TYPE REF TO zif_dh_wf_expr_env
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.
    "! Sonuç B değilse (metin/sayı doğruluğu yok) ZCX_DH 178.
    CLASS-METHODS eval_bool
      IMPORTING iv_expr      TYPE string
                io_env       TYPE REF TO zif_dh_wf_expr_env
      RETURNING VALUE(rv_ok) TYPE abap_bool
      RAISING   zcx_dh.
    "! Denetim hatası: ileti numarası, değişkenleri (&1..&4) ve metni.
    TYPES: BEGIN OF ty_msg,
             msgno TYPE symsgno,
             v1    TYPE symsgv,
             v2    TYPE symsgv,
             v3    TYPE symsgv,
             v4    TYPE symsgv,
             text  TYPE string,
           END OF ty_msg,
           tt_msg TYPE STANDARD TABLE OF ty_msg WITH EMPTY KEY.

    "! Değerlendirmeden denetler: sözdizimi, bilinmeyen değişken, bilinmeyen fonksiyon (ileti metinleri).
    CLASS-METHODS check
      IMPORTING iv_expr       TYPE string
                it_vars       TYPE zcl_dh_wf_graph=>tt_var
      RETURNING VALUE(rt_err) TYPE string_table.
    "! CHECK ile aynı; her hata ileti numarasıyla (178/182 ayrıştırma, 179, 193).
    CLASS-METHODS check_msgs
      IMPORTING iv_expr       TYPE string
                it_vars       TYPE zcl_dh_wf_graph=>tt_var
      RETURNING VALUE(rt_err) TYPE tt_msg.
    "! İfade DOC.<iv_field> belge alanına başvuruyor mu? Belirteçlere bakar (metin sabitleri ve benzer adlar,
    "! ör. DECISION_LIMIT, sayılmaz); ayrıştırılamayan ifadede o ana kadarki belirteçler taranır.
    CLASS-METHODS refs_doc_field
      IMPORTING iv_expr      TYPE string
                iv_field     TYPE csequence
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    "! N: ondalık nokta, sondaki sıfır yok; D: YYYYMMDD; B: TRUE/FALSE; S: olduğu gibi.
    CLASS-METHODS to_text
      IMPORTING is_val        TYPE ty_val
      RETURNING VALUE(rv_text) TYPE string.

  PRIVATE SECTION.
    "! kind: N sayı, S metin, I ad/anahtar sözcük (büyük harf), O işleç, E son.
    TYPES: BEGIN OF ty_tok,
             kind TYPE c LENGTH 1,
             text TYPE string,
             pos  TYPE i,
           END OF ty_tok,
           tt_tok TYPE STANDARD TABLE OF ty_tok WITH EMPTY KEY.
    TYPES tt_kid TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    "! kind: L sabit, V değişken, D belge alanı, X indeks alanı, U tekli eksi, T NOT, B ikili işleç, F fonksiyon.
    "! kids: çocuk düğümlerin MT_NODE indeksleri.
    TYPES: BEGIN OF ty_node,
             kind TYPE c LENGTH 1,
             name TYPE string,
             val  TYPE ty_val,
             pos  TYPE i,
             kids TYPE tt_kid,
           END OF ty_node,
           tt_node TYPE STANDARD TABLE OF ty_node WITH EMPTY KEY.

    DATA mt_tok TYPE tt_tok.
    DATA mv_tok TYPE i.
    DATA mv_depth TYPE i.
    DATA mt_node TYPE tt_node.
    DATA mv_root TYPE i.
    DATA mo_env TYPE REF TO zif_dh_wf_expr_env.

    METHODS parse
      IMPORTING iv_expr TYPE string
      RAISING   zcx_dh.
    METHODS tokenize
      IMPORTING iv_expr TYPE string
      RAISING   zcx_dh.
    "! İkili düzey: 1 OR, 2 AND, 4 karşılaştırma, 5 &, 6 + -, 7 * /.
    METHODS parse_bin
      IMPORTING iv_level   TYPE i
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS parse_next
      IMPORTING iv_level   TYPE i
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS parse_not
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS parse_unary
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS parse_primary
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS parse_name
      IMPORTING is_tok     TYPE ty_tok
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS enter
      RAISING zcx_dh.
    METHODS peek
      RETURNING VALUE(rs) TYPE ty_tok.
    METHODS accept
      IMPORTING iv_text      TYPE csequence
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS expect
      IMPORTING iv_text TYPE csequence
      RAISING   zcx_dh.
    METHODS add_node
      IMPORTING is_node   TYPE ty_node
      RETURNING VALUE(rv) TYPE i.
    "! İlk bilinmeyen fonksiyon adı (yoksa boş).
    METHODS unknown_func
      RETURNING VALUE(rv_name) TYPE string.
    METHODS node_eval
      IMPORTING iv_node   TYPE i
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.
    METHODS binary
      IMPORTING is_node   TYPE ty_node
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.
    METHODS call_func
      IMPORTING is_node   TYPE ty_node
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.
    METHODS arg
      IMPORTING is_node   TYPE ty_node
                iv_no     TYPE i
      RETURNING VALUE(rs) TYPE ty_val
      RAISING   zcx_dh.

    CLASS-METHODS msg_of
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rs) TYPE ty_msg.
    CLASS-METHODS ops
      IMPORTING iv_level   TYPE i
      RETURNING VALUE(rt) TYPE string_table.
    "! Fonksiyonun bağımsız değişken sayısı; bilinmeyen ad -1.
    CLASS-METHODS func_arity
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv) TYPE i.
    CLASS-METHODS syntax_error
      IMPORTING is_tok     TYPE ty_tok
      RETURNING VALUE(ro) TYPE REF TO zcx_dh.
    CLASS-METHODS type_error
      IMPORTING iv_pos     TYPE i
                iv_what    TYPE string
      RETURNING VALUE(ro) TYPE REF TO zcx_dh.
    CLASS-METHODS to_number
      IMPORTING is_val       TYPE ty_val
      EXPORTING ev_n         TYPE decfloat34
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS as_number
      IMPORTING is_val     TYPE ty_val
                iv_pos     TYPE i
                iv_what    TYPE string
      RETURNING VALUE(rv) TYPE decfloat34
      RAISING   zcx_dh.
    CLASS-METHODS as_int
      IMPORTING is_val     TYPE ty_val
                iv_pos     TYPE i
                iv_what    TYPE string
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    CLASS-METHODS as_bool
      IMPORTING is_val     TYPE ty_val
                iv_pos     TYPE i
                iv_what    TYPE string
      RETURNING VALUE(rv) TYPE abap_bool
      RAISING   zcx_dh.
    CLASS-METHODS as_date
      IMPORTING is_val     TYPE ty_val
                iv_pos     TYPE i
                iv_what    TYPE string
      RETURNING VALUE(rv) TYPE d
      RAISING   zcx_dh.
    "! Şablonun decfloat çıktısını (matematik ya da üstel gösterim) düz ondalığa çevirir:
    "! üs yok, '.' ayırıcı, sondaki sıfır ve nokta yok, eksi işareti başta.
    CLASS-METHODS plain_number
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.
    CLASS-METHODS compare
      IMPORTING is_a       TYPE ty_val
                is_b       TYPE ty_val
                iv_op      TYPE string
      RETURNING VALUE(rv) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_wf_expr IMPLEMENTATION.
  METHOD eval.
    DATA(lo_expr) = NEW zcl_dh_wf_expr( ).
    lo_expr->parse( iv_expr ).
    DATA(lv_func) = lo_expr->unknown_func( ).
    IF lv_func IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = lv_func ).
    ENDIF.
    lo_expr->mo_env = io_env.
    rs = lo_expr->node_eval( lo_expr->mv_root ).
  ENDMETHOD.

  METHOD eval_bool.
    DATA(ls_val) = eval( iv_expr = iv_expr io_env = io_env ).
    " Değer değil, beklenen tip: ileti koşul hatası olarak günlüğe yazılır.
    rv_ok = as_bool( is_val = ls_val iv_pos = 1 iv_what = `BOOL` ).
  ENDMETHOD.

  METHOD check.
    rt_err = VALUE #( FOR m IN check_msgs( iv_expr = iv_expr it_vars = it_vars ) ( m-text ) ).
  ENDMETHOD.

  METHOD check_msgs.
    DATA lt_names TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.
    DATA ls_msg TYPE ty_msg.
    DATA(lo_expr) = NEW zcl_dh_wf_expr( ).
    TRY.
        lo_expr->parse( iv_expr ).
      CATCH zcx_dh INTO DATA(lx_error).
        APPEND msg_of( lx_error ) TO rt_err.
        RETURN.
    ENDTRY.
    LOOP AT it_vars INTO DATA(ls_var).
      INSERT to_upper( condense( CONV string( ls_var-name ) ) ) INTO TABLE lt_names.
    ENDLOOP.
    LOOP AT lo_expr->mt_node INTO DATA(ls_node) WHERE kind = 'V' OR kind = 'F'.
      CLEAR ls_msg.
      IF ls_node-kind = 'V' AND NOT line_exists( lt_names[ table_line = ls_node-name ] ).
        ls_msg = msg_of( zcx_dh=>create( iv_msgno = '179' iv_v1 = ls_node-name ) ).
      ELSEIF ls_node-kind = 'F' AND func_arity( ls_node-name ) < 0.
        ls_msg = msg_of( zcx_dh=>create( iv_msgno = '193' iv_v1 = ls_node-name ) ).
      ENDIF.
      IF ls_msg IS NOT INITIAL AND NOT line_exists( rt_err[ text = ls_msg-text ] ).
        APPEND ls_msg TO rt_err.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD refs_doc_field.
    DATA(lo_expr) = NEW zcl_dh_wf_expr( ).
    TRY.
        lo_expr->tokenize( iv_expr ).
      CATCH zcx_dh ##NO_HANDLER.
        " Hatalı metin: o ana kadarki belirteçler yeterli.
    ENDTRY.
    DATA(lv_name) = |DOC.{ to_upper( condense( CONV string( iv_field ) ) ) }|.
    rv_ok = xsdbool( line_exists( lo_expr->mt_tok[ kind = 'I' text = lv_name ] ) ).
  ENDMETHOD.

  METHOD msg_of.
    rs = VALUE #( msgno = ix->if_t100_message~t100key-msgno
                  v1    = ix->if_t100_dyn_msg~msgv1
                  v2    = ix->if_t100_dyn_msg~msgv2
                  v3    = ix->if_t100_dyn_msg~msgv3
                  v4    = ix->if_t100_dyn_msg~msgv4
                  text  = ix->get_text( ) ).
  ENDMETHOD.

  METHOD to_text.
    CASE is_val-kind.
      WHEN 'N'.
        rv_text = plain_number( |{ is_val-n }| ).
      WHEN 'B'.
        rv_text = COND #( WHEN is_val-b = abap_true THEN `TRUE` ELSE `FALSE` ).
      WHEN OTHERS.
        rv_text = is_val-s.
    ENDCASE.
  ENDMETHOD.

  METHOD parse.
    IF strlen( iv_expr ) > gc_max_len.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '182' ).
    ENDIF.
    tokenize( iv_expr ).
    mv_tok = 1.
    mv_root = parse_bin( 1 ).
    IF peek( )-kind <> 'E'.
      RAISE EXCEPTION syntax_error( peek( ) ).
    ENDIF.
  ENDMETHOD.

  METHOD tokenize.
    CONSTANTS lc_space TYPE string VALUE ` `.
    CONSTANTS lc_digits TYPE string VALUE `0123456789`.
    CONSTANTS lc_letters TYPE string VALUE `ABCDEFGHIJKLMNOPQRSTUVWXYZ`.
    DATA(lv_ws) = |{ lc_space }\t\n\r|.
    DATA(lv_word) = |{ lc_letters }{ lc_digits }_|.
    DATA(lv_len) = strlen( iv_expr ).
    DATA lv_i TYPE i.
    DATA lv_j TYPE i.
    CLEAR mt_tok.
    WHILE lv_i < lv_len.
      DATA(lv_c) = substring( val = iv_expr off = lv_i len = 1 ).
      DATA(lv_next) = COND string( WHEN lv_i + 1 < lv_len THEN substring( val = iv_expr off = lv_i + 1 len = 1 ) ).
      IF find( val = lv_ws sub = lv_c ) >= 0.
        lv_i += 1.
        CONTINUE.
      ENDIF.
      DATA(ls_tok) = VALUE ty_tok( pos = lv_i + 1 ).
      lv_j = lv_i + 1.
      IF lv_c CO lc_digits.
        " Sayı: rakamlar, isteğe bağlı .rakamlar
        WHILE lv_j < lv_len AND substring( val = iv_expr off = lv_j len = 1 ) CO lc_digits.
          lv_j += 1.
        ENDWHILE.
        IF lv_j + 1 < lv_len AND substring( val = iv_expr off = lv_j len = 1 ) = `.`
           AND substring( val = iv_expr off = lv_j + 1 len = 1 ) CO lc_digits.
          lv_j += 1.
          WHILE lv_j < lv_len AND substring( val = iv_expr off = lv_j len = 1 ) CO lc_digits.
            lv_j += 1.
          ENDWHILE.
        ENDIF.
        ls_tok-kind = 'N'.
        ls_tok-text = substring( val = iv_expr off = lv_i len = lv_j - lv_i ).
      ELSEIF lv_c = `'`.
        " Metin: '' tek tırnaktır; kapanmayan metin konumu açılış tırnağıdır.
        ls_tok-kind = 'S'.
        DO.
          IF lv_j >= lv_len.
            RAISE EXCEPTION syntax_error( VALUE #( kind = 'S' text = `'` pos = lv_i + 1 ) ).
          ENDIF.
          DATA(lv_ch) = substring( val = iv_expr off = lv_j len = 1 ).
          lv_j += 1.
          IF lv_ch <> `'`.
            ls_tok-text = ls_tok-text && lv_ch.
          ELSEIF lv_j < lv_len AND substring( val = iv_expr off = lv_j len = 1 ) = `'`.
            ls_tok-text = ls_tok-text && `'`.
            lv_j += 1.
          ELSE.
            EXIT.
          ENDIF.
        ENDDO.
      ELSEIF to_upper( lv_c ) CO lc_letters.
        " Ad: harf, harf/rakam/_ ; DOC.X ve IDX.X için tek nokta.
        WHILE lv_j < lv_len AND to_upper( substring( val = iv_expr off = lv_j len = 1 ) ) CO lv_word.
          lv_j += 1.
        ENDWHILE.
        IF lv_j + 1 < lv_len AND substring( val = iv_expr off = lv_j len = 1 ) = `.`
           AND to_upper( substring( val = iv_expr off = lv_j + 1 len = 1 ) ) CO lv_word.
          lv_j += 1.
          WHILE lv_j < lv_len AND to_upper( substring( val = iv_expr off = lv_j len = 1 ) ) CO lv_word.
            lv_j += 1.
          ENDWHILE.
        ENDIF.
        ls_tok-kind = 'I'.
        ls_tok-text = to_upper( substring( val = iv_expr off = lv_i len = lv_j - lv_i ) ).
      ELSEIF ( lv_c = `<` AND ( lv_next = `>` OR lv_next = `=` ) ) OR ( lv_c = `>` AND lv_next = `=` ).
        ls_tok-kind = 'O'.
        ls_tok-text = lv_c && lv_next.
        lv_j += 1.
      ELSEIF find( val = `+-*/&=<>(),` sub = lv_c ) >= 0.
        ls_tok-kind = 'O'.
        ls_tok-text = lv_c.
      ELSE.
        RAISE EXCEPTION syntax_error( VALUE #( kind = 'O' text = lv_c pos = lv_i + 1 ) ).
      ENDIF.
      APPEND ls_tok TO mt_tok.
      lv_i = lv_j.
    ENDWHILE.
    APPEND VALUE #( kind = 'E' pos = lv_len + 1 ) TO mt_tok.
  ENDMETHOD.

  METHOD parse_bin.
    DATA(lt_ops) = ops( iv_level ).
    rv = parse_next( iv_level ).
    DO.
      DATA(ls_tok) = peek( ).
      IF ( ls_tok-kind <> 'O' AND ls_tok-kind <> 'I' ) OR NOT line_exists( lt_ops[ table_line = ls_tok-text ] ).
        EXIT.
      ENDIF.
      mv_tok += 1.
      DATA(lv_right) = parse_next( iv_level ).
      rv = add_node( VALUE #( kind = 'B' name = ls_tok-text pos = ls_tok-pos kids = VALUE #( ( rv ) ( lv_right ) ) ) ).
      " Karşılaştırma zincirlenmez (1 < 2 < 3 sözdizimi hatası).
      IF iv_level = 4.
        EXIT.
      ENDIF.
    ENDDO.
  ENDMETHOD.

  METHOD parse_next.
    CASE iv_level + 1.
      WHEN 3.
        rv = parse_not( ).
      WHEN 8.
        rv = parse_unary( ).
      WHEN OTHERS.
        rv = parse_bin( iv_level + 1 ).
    ENDCASE.
  ENDMETHOD.

  METHOD parse_not.
    " Ardışık NOT'lar döngüyle toplanır (özyineleme yok).
    DATA lt_pos TYPE tt_kid.
    WHILE peek( )-kind = 'I' AND peek( )-text = `NOT`.
      APPEND peek( )-pos TO lt_pos.
      mv_tok += 1.
    ENDWHILE.
    rv = parse_bin( 4 ).
    LOOP AT lt_pos INTO DATA(lv_pos).
      rv = add_node( VALUE #( kind = 'T' name = `NOT` pos = lv_pos kids = VALUE #( ( rv ) ) ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD parse_unary.
    DATA lt_pos TYPE tt_kid.
    WHILE peek( )-kind = 'O' AND peek( )-text = `-`.
      APPEND peek( )-pos TO lt_pos.
      mv_tok += 1.
    ENDWHILE.
    rv = parse_primary( ).
    LOOP AT lt_pos INTO DATA(lv_pos).
      rv = add_node( VALUE #( kind = 'U' name = `-` pos = lv_pos kids = VALUE #( ( rv ) ) ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD parse_primary.
    DATA(ls_tok) = peek( ).
    CASE ls_tok-kind.
      WHEN 'N'.
        mv_tok += 1.
        rv = add_node( VALUE #( kind = 'L' pos = ls_tok-pos val = VALUE #( kind = 'N' n = CONV decfloat34( ls_tok-text ) ) ) ).
      WHEN 'S'.
        mv_tok += 1.
        rv = add_node( VALUE #( kind = 'L' pos = ls_tok-pos val = VALUE #( kind = 'S' s = ls_tok-text ) ) ).
      WHEN 'I'.
        mv_tok += 1.
        rv = parse_name( ls_tok ).
      WHEN 'O'.
        IF ls_tok-text <> `(`.
          RAISE EXCEPTION syntax_error( ls_tok ).
        ENDIF.
        mv_tok += 1.
        enter( ).
        rv = parse_bin( 1 ).
        expect( `)` ).
        mv_depth -= 1.
      WHEN OTHERS.
        RAISE EXCEPTION syntax_error( ls_tok ).
    ENDCASE.
  ENDMETHOD.

  METHOD parse_name.
    DATA ls_node TYPE ty_node.
    ls_node-pos = is_tok-pos.
    CASE is_tok-text.
      WHEN `TRUE` OR `FALSE`.
        ls_node-kind = 'L'.
        ls_node-val = VALUE #( kind = 'B' b = xsdbool( is_tok-text = `TRUE` ) ).
        rv = add_node( ls_node ).
        RETURN.
      WHEN `NULL`.
        ls_node-kind = 'L'.
        ls_node-val = VALUE #( kind = 'S' ).
        rv = add_node( ls_node ).
        RETURN.
      WHEN `AND` OR `OR` OR `NOT` OR `DOC` OR `IDX`.
        RAISE EXCEPTION syntax_error( is_tok ).
    ENDCASE.
    IF peek( )-kind = 'O' AND peek( )-text = `(`.
      " Fonksiyon çağrısı; ad denetimi (193) değerlendirmede/check'te.
      mv_tok += 1.
      enter( ).
      ls_node-kind = 'F'.
      ls_node-name = is_tok-text.
      IF accept( `)` ) = abap_false.
        DO.
          APPEND parse_bin( 1 ) TO ls_node-kids.
          IF accept( `,` ) = abap_false.
            EXIT.
          ENDIF.
        ENDDO.
        expect( `)` ).
      ENDIF.
      mv_depth -= 1.
      DATA(lv_arity) = func_arity( ls_node-name ).
      IF lv_arity >= 0 AND lines( ls_node-kids ) <> lv_arity.
        RAISE EXCEPTION type_error( iv_pos = is_tok-pos iv_what = is_tok-text ).
      ENDIF.
    ELSEIF is_tok-text CS '.'.
      SPLIT is_tok-text AT '.' INTO DATA(lv_head) DATA(lv_field).
      IF lv_head = `DOC`
         AND ( lv_field = `DOCTYPE` OR lv_field = `SECTOR` OR lv_field = `UNIT` OR lv_field = `DECISION`
               OR lv_field = `TITLE` OR lv_field = `BOTYPE` OR lv_field = `BOKEY` ).
        ls_node-kind = 'D'.
      ELSEIF lv_head = `IDX`.
        ls_node-kind = 'X'.
      ELSE.
        RAISE EXCEPTION syntax_error( is_tok ).
      ENDIF.
      ls_node-name = lv_field.
    ELSE.
      ls_node-kind = 'V'.
      ls_node-name = is_tok-text.
    ENDIF.
    rv = add_node( ls_node ).
  ENDMETHOD.

  METHOD enter.
    mv_depth += 1.
    IF mv_depth > gc_max_depth.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '182' ).
    ENDIF.
  ENDMETHOD.

  METHOD peek.
    rs = mt_tok[ mv_tok ].
  ENDMETHOD.

  METHOD accept.
    DATA(ls_tok) = peek( ).
    IF ls_tok-kind = 'O' AND ls_tok-text = iv_text.
      mv_tok += 1.
      rv_ok = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD expect.
    IF accept( iv_text ) = abap_false.
      RAISE EXCEPTION syntax_error( peek( ) ).
    ENDIF.
  ENDMETHOD.

  METHOD add_node.
    APPEND is_node TO mt_node.
    rv = lines( mt_node ).
  ENDMETHOD.

  METHOD unknown_func.
    LOOP AT mt_node INTO DATA(ls_node) WHERE kind = 'F'.
      IF func_arity( ls_node-name ) < 0.
        rv_name = ls_node-name.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD node_eval.
    ASSIGN mt_node[ iv_node ] TO FIELD-SYMBOL(<ls_node>).
    CASE <ls_node>-kind.
      WHEN 'L'.
        rs = <ls_node>-val.
      WHEN 'V'.
        rs = mo_env->get_var( <ls_node>-name ).
      WHEN 'D'.
        rs = mo_env->doc( <ls_node>-name ).
      WHEN 'X'.
        rs = mo_env->idx( <ls_node>-name ).
      WHEN 'U'.
        DATA(lv_n) = as_number( is_val = arg( is_node = <ls_node> iv_no = 1 ) iv_pos = <ls_node>-pos iv_what = `-` ).
        rs = VALUE #( kind = 'N' n = 0 - lv_n ).
      WHEN 'T'.
        DATA(lv_b) = as_bool( is_val = arg( is_node = <ls_node> iv_no = 1 ) iv_pos = <ls_node>-pos iv_what = `NOT` ).
        rs = VALUE #( kind = 'B' b = xsdbool( lv_b = abap_false ) ).
      WHEN 'B'.
        rs = binary( <ls_node> ).
      WHEN 'F'.
        rs = call_func( <ls_node> ).
    ENDCASE.
  ENDMETHOD.

  METHOD binary.
    DATA lv_r TYPE decfloat34.
    DATA(ls_a) = arg( is_node = is_node iv_no = 1 ).
    IF is_node-name = `AND` OR is_node-name = `OR`.
      " Kısa devre: AND'de yanlış, OR'da doğru sol taraf sağı değerlendirmez.
      DATA(lv_left) = as_bool( is_val = ls_a iv_pos = is_node-pos iv_what = is_node-name ).
      IF ( is_node-name = `AND` AND lv_left = abap_false ) OR ( is_node-name = `OR` AND lv_left = abap_true ).
        rs = VALUE #( kind = 'B' b = lv_left ).
        RETURN.
      ENDIF.
      rs = VALUE #( kind = 'B'
                    b    = as_bool( is_val = arg( is_node = is_node iv_no = 2 ) iv_pos = is_node-pos iv_what = is_node-name ) ).
      RETURN.
    ENDIF.
    DATA(ls_b) = arg( is_node = is_node iv_no = 2 ).
    CASE is_node-name.
      WHEN `&`.
        rs = VALUE #( kind = 'S' s = to_text( ls_a ) && to_text( ls_b ) ).
      WHEN `=` OR `<>` OR `<` OR `<=` OR `>` OR `>=`.
        rs = VALUE #( kind = 'B' b = compare( is_a = ls_a is_b = ls_b iv_op = is_node-name ) ).
      WHEN OTHERS.
        DATA(lv_a) = as_number( is_val = ls_a iv_pos = is_node-pos iv_what = is_node-name ).
        DATA(lv_b) = as_number( is_val = ls_b iv_pos = is_node-pos iv_what = is_node-name ).
        IF is_node-name = `/` AND lv_b = 0.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '181' ).
        ENDIF.
        TRY.
            CASE is_node-name.
              WHEN `+`.
                lv_r = lv_a + lv_b.
              WHEN `-`.
                lv_r = lv_a - lv_b.
              WHEN `*`.
                lv_r = lv_a * lv_b.
              WHEN `/`.
                lv_r = lv_a / lv_b.
            ENDCASE.
          CATCH cx_sy_arithmetic_error.
            RAISE EXCEPTION type_error( iv_pos = is_node-pos iv_what = is_node-name ).
        ENDTRY.
        rs = VALUE #( kind = 'N' n = lv_r ).
    ENDCASE.
  ENDMETHOD.

  METHOD call_func.
    DATA lv_ts TYPE timestampl.
    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA(lv_pos) = is_node-pos.
    DATA(lv_name) = is_node-name.
    CASE lv_name.
      WHEN `IF`.
        " Yalnız seçilen dal değerlendirilir.
        DATA(lv_cond) = as_bool( is_val = arg( is_node = is_node iv_no = 1 ) iv_pos = lv_pos iv_what = lv_name ).
        rs = arg( is_node = is_node iv_no = COND #( WHEN lv_cond = abap_true THEN 2 ELSE 3 ) ).
      WHEN `UPPER`.
        rs = VALUE #( kind = 'S' s = to_upper( to_text( arg( is_node = is_node iv_no = 1 ) ) ) ).
      WHEN `LOWER`.
        rs = VALUE #( kind = 'S' s = to_lower( to_text( arg( is_node = is_node iv_no = 1 ) ) ) ).
      WHEN `TRIM`.
        rs = VALUE #( kind = 'S' s = shift_left( shift_right( to_text( arg( is_node = is_node iv_no = 1 ) ) ) ) ).
      WHEN `LEN`.
        rs = VALUE #( kind = 'N' n = strlen( to_text( arg( is_node = is_node iv_no = 1 ) ) ) ).
      WHEN `SUBSTR`.
        DATA(lv_text) = to_text( arg( is_node = is_node iv_no = 1 ) ).
        DATA(lv_off) = as_int( is_val = arg( is_node = is_node iv_no = 2 ) iv_pos = lv_pos iv_what = lv_name ) - 1.
        DATA(lv_cnt) = as_int( is_val = arg( is_node = is_node iv_no = 3 ) iv_pos = lv_pos iv_what = lv_name ).
        lv_off = nmax( val1 = lv_off val2 = 0 ).
        rs = VALUE #( kind = 'S' ).
        IF lv_off < strlen( lv_text ) AND lv_cnt > 0.
          rs-s = substring( val = lv_text off = lv_off len = nmin( val1 = lv_cnt val2 = strlen( lv_text ) - lv_off ) ).
        ENDIF.
      WHEN `CONTAINS` OR `STARTS`.
        DATA(lv_in) = to_text( arg( is_node = is_node iv_no = 1 ) ).
        DATA(lv_sub) = to_text( arg( is_node = is_node iv_no = 2 ) ).
        rs = VALUE #( kind = 'B' ).
        IF lv_sub IS INITIAL.
          rs-b = abap_true.
        ELSEIF lv_name = `CONTAINS`.
          rs-b = xsdbool( contains( val = lv_in sub = lv_sub case = abap_false ) ).
        ELSE.
          rs-b = xsdbool( contains( val = lv_in start = lv_sub case = abap_false ) ).
        ENDIF.
      WHEN `TODAY` OR `NOW`.
        lv_ts = zcl_dh_wf_engine=>now( ).
        CONVERT TIME STAMP lv_ts TIME ZONE 'UTC' INTO DATE lv_date TIME lv_time.
        rs = COND #( WHEN lv_name = `TODAY` THEN VALUE #( kind = 'D' s = lv_date )
                     ELSE VALUE #( kind = 'S' s = lv_date && lv_time ) ).
      WHEN `ADDDAYS`.
        lv_date = as_date( is_val = arg( is_node = is_node iv_no = 1 ) iv_pos = lv_pos iv_what = lv_name ).
        DATA(lv_days) = as_int( is_val = arg( is_node = is_node iv_no = 2 ) iv_pos = lv_pos iv_what = lv_name ).
        TRY.
            lv_date = lv_date + lv_days.
          CATCH cx_sy_arithmetic_error cx_sy_conversion_error.
            CLEAR lv_date.
        ENDTRY.
        " Geçersiz tarih (aralık dışı) gün sayısına 0 olarak dönüşür.
        IF CONV i( lv_date ) = 0.
          RAISE EXCEPTION type_error( iv_pos = lv_pos iv_what = lv_name ).
        ENDIF.
        rs = VALUE #( kind = 'D' s = lv_date ).
      WHEN `NUM`.
        rs = VALUE #( kind = 'N' n = as_number( is_val = arg( is_node = is_node iv_no = 1 ) iv_pos = lv_pos iv_what = lv_name ) ).
      WHEN `STR`.
        rs = VALUE #( kind = 'S' s = to_text( arg( is_node = is_node iv_no = 1 ) ) ).
      WHEN `ISEMPTY`.
        DATA(ls_val) = arg( is_node = is_node iv_no = 1 ).
        rs = VALUE #( kind = 'B'
                      b    = xsdbool( ls_val-kind <> 'N' AND ls_val-kind <> 'B' AND condense( ls_val-s ) = `` ) ).
      WHEN `ROUND`.
        DATA(lv_x) = as_number( is_val = arg( is_node = is_node iv_no = 1 ) iv_pos = lv_pos iv_what = lv_name ).
        DATA(lv_dec) = as_int( is_val = arg( is_node = is_node iv_no = 2 ) iv_pos = lv_pos iv_what = lv_name ).
        rs = VALUE #( kind = 'N' ).
        TRY.
            rs-n = round( val = lv_x dec = lv_dec ).
          CATCH cx_sy_arithmetic_error.
            RAISE EXCEPTION type_error( iv_pos = lv_pos iv_what = lv_name ).
        ENDTRY.
      WHEN OTHERS.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '193' iv_v1 = lv_name ).
    ENDCASE.
  ENDMETHOD.

  METHOD arg.
    rs = node_eval( is_node-kids[ iv_no ] ).
  ENDMETHOD.

  METHOD ops.
    rt = SWITCH #( iv_level
                   WHEN 1 THEN VALUE #( ( `OR` ) )
                   WHEN 2 THEN VALUE #( ( `AND` ) )
                   WHEN 4 THEN VALUE #( ( `=` ) ( `<>` ) ( `<` ) ( `<=` ) ( `>` ) ( `>=` ) )
                   WHEN 5 THEN VALUE #( ( `&` ) )
                   WHEN 6 THEN VALUE #( ( `+` ) ( `-` ) )
                   WHEN 7 THEN VALUE #( ( `*` ) ( `/` ) ) ).
  ENDMETHOD.

  METHOD func_arity.
    rv = SWITCH #( iv_name
                   WHEN `TODAY` OR `NOW` THEN 0
                   WHEN `UPPER` OR `LOWER` OR `TRIM` OR `LEN` OR `NUM` OR `STR` OR `ISEMPTY` THEN 1
                   WHEN `CONTAINS` OR `STARTS` OR `ADDDAYS` OR `ROUND` THEN 2
                   WHEN `SUBSTR` OR `IF` THEN 3
                   ELSE -1 ).
  ENDMETHOD.

  METHOD syntax_error.
    ro = zcx_dh=>create( iv_msgno = '178'
                         iv_v1    = is_tok-pos
                         iv_v2    = COND string( WHEN is_tok-kind = 'E' THEN `END` ELSE is_tok-text ) ).
  ENDMETHOD.

  METHOD type_error.
    ro = zcx_dh=>create( iv_msgno = '178' iv_v1 = iv_pos iv_v2 = iv_what ).
  ENDMETHOD.

  METHOD to_number.
    CLEAR ev_n.
    CASE is_val-kind.
      WHEN 'N'.
        ev_n = is_val-n.
        rv_ok = abap_true.
      WHEN 'B'.
        RETURN.
      WHEN OTHERS.
        IF condense( is_val-s ) = ``.
          RETURN.
        ENDIF.
        TRY.
            ev_n = CONV decfloat34( is_val-s ).
            rv_ok = abap_true.
          CATCH cx_sy_conversion_error.
            CLEAR ev_n.
        ENDTRY.
    ENDCASE.
  ENDMETHOD.

  METHOD as_number.
    IF to_number( EXPORTING is_val = is_val IMPORTING ev_n = rv ) = abap_false.
      RAISE EXCEPTION type_error( iv_pos = iv_pos iv_what = iv_what ).
    ENDIF.
  ENDMETHOD.

  METHOD as_int.
    DATA(lv_n) = as_number( is_val = is_val iv_pos = iv_pos iv_what = iv_what ).
    TRY.
        rv = trunc( lv_n ).
      CATCH cx_sy_conversion_error cx_sy_arithmetic_error.
        RAISE EXCEPTION type_error( iv_pos = iv_pos iv_what = iv_what ).
    ENDTRY.
  ENDMETHOD.

  METHOD as_bool.
    IF is_val-kind <> 'B'.
      RAISE EXCEPTION type_error( iv_pos = iv_pos iv_what = iv_what ).
    ENDIF.
    rv = is_val-b.
  ENDMETHOD.

  METHOD as_date.
    DATA(lv_text) = condense( to_text( is_val ) ).
    IF strlen( lv_text ) <> 8 OR lv_text CN '0123456789'.
      RAISE EXCEPTION type_error( iv_pos = iv_pos iv_what = iv_what ).
    ENDIF.
    rv = lv_text.
    " Geçersiz tarih (20261332 gibi) gün sayısına 0 olarak dönüşür.
    IF CONV i( rv ) = 0.
      RAISE EXCEPTION type_error( iv_pos = iv_pos iv_what = iv_what ).
    ENDIF.
  ENDMETHOD.

  METHOD plain_number.
    DATA lv_mant TYPE string.
    DATA lv_exp TYPE string.
    DATA lv_int TYPE string.
    DATA lv_frac TYPE string.
    DATA(lv_text) = condense( iv_text ).
    DATA(lv_neg) = xsdbool( find( val = lv_text sub = `-` ) = 0 ).
    IF lv_neg = abap_true.
      lv_text = substring( val = lv_text off = 1 ).
    ENDIF.
    " Üstel biçim: d.dddE±x → basamaklar + ondalık noktanın yeri.
    SPLIT to_upper( lv_text ) AT 'E' INTO lv_mant lv_exp.
    lv_exp = replace( val = lv_exp sub = `+` with = `` ).
    SPLIT lv_mant AT '.' INTO lv_int lv_frac.
    DATA(lv_digits) = lv_int && lv_frac.
    DATA(lv_point) = strlen( lv_int ) + COND i( WHEN lv_exp IS INITIAL THEN 0 ELSE CONV i( lv_exp ) ).
    IF lv_point <= 0.
      lv_int = `0`.
      lv_frac = repeat( val = `0` occ = 0 - lv_point ) && lv_digits.
    ELSEIF lv_point >= strlen( lv_digits ).
      lv_int = lv_digits && repeat( val = `0` occ = lv_point - strlen( lv_digits ) ).
      CLEAR lv_frac.
    ELSE.
      lv_int = substring( val = lv_digits len = lv_point ).
      lv_frac = substring( val = lv_digits off = lv_point ).
    ENDIF.
    lv_int = shift_left( val = lv_int sub = `0` ).
    IF lv_int IS INITIAL.
      lv_int = `0`.
    ENDIF.
    lv_frac = shift_right( val = lv_frac sub = `0` ).
    rv_text = COND #( WHEN lv_frac IS INITIAL THEN lv_int ELSE |{ lv_int }.{ lv_frac }| ).
    IF lv_neg = abap_true AND rv_text <> `0`.
      rv_text = |-{ rv_text }|.
    ENDIF.
  ENDMETHOD.

  METHOD compare.
    DATA lv_a TYPE decfloat34.
    DATA lv_b TYPE decfloat34.
    IF to_number( EXPORTING is_val = is_a IMPORTING ev_n = lv_a ) = abap_true
       AND to_number( EXPORTING is_val = is_b IMPORTING ev_n = lv_b ) = abap_true.
      rv = SWITCH #( iv_op
                     WHEN `=`  THEN xsdbool( lv_a = lv_b )
                     WHEN `<>` THEN xsdbool( lv_a <> lv_b )
                     WHEN `<`  THEN xsdbool( lv_a < lv_b )
                     WHEN `<=` THEN xsdbool( lv_a <= lv_b )
                     WHEN `>`  THEN xsdbool( lv_a > lv_b )
                     WHEN `>=` THEN xsdbool( lv_a >= lv_b ) ).
      RETURN.
    ENDIF.
    DATA(lv_x) = to_upper( to_text( is_a ) ).
    DATA(lv_y) = to_upper( to_text( is_b ) ).
    rv = SWITCH #( iv_op
                   WHEN `=`  THEN xsdbool( lv_x = lv_y )
                   WHEN `<>` THEN xsdbool( lv_x <> lv_y )
                   WHEN `<`  THEN xsdbool( lv_x < lv_y )
                   WHEN `<=` THEN xsdbool( lv_x <= lv_y )
                   WHEN `>`  THEN xsdbool( lv_x > lv_y )
                   WHEN `>=` THEN xsdbool( lv_x >= lv_y ) ).
  ENDMETHOD.
ENDCLASS.
