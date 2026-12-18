"! <p class="shorttext synchronized">DocHub cabinet folder opening</p>
"! Şablondan kabinet ve klasör açma (M7d Ruling 9). plan_* yöntemleri yazmaz; Folder iş nesnesinin
"! newCabinet / openChild eylemleri planı MODIFY ENTITIES ile uygular.
"! Klasör META'sı JSON nesnesidir ve üst düzeylerin değerlerini de taşır ({"Müşteri adı":"Acme","Proje":"Depo"}).
CLASS zcl_dh_cab_open DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Dinamik yetkili düzeyde kurum birimini belirleyen üst veri alanı (değeri ZDH_ORG-CODE).
    CONSTANTS c_org_field TYPE string VALUE `Sorumlu birim`.
    TYPES: BEGIN OF ty_meta,
             name  TYPE string,
             value TYPE string,
           END OF ty_meta,
           tt_meta TYPE STANDARD TABLE OF ty_meta WITH EMPTY KEY.
    TYPES: BEGIN OF ty_plan,
             parent_id TYPE zdh_uuid,
             tpl_id    TYPE zdh_uuid,
             lvl_seq   TYPE i,
             name      TYPE string,
             meta      TYPE string,
             org_id    TYPE zdh_uuid,
             "! Otomatik alt klasör adları; sub_seq düzeyinde açılır.
             subs      TYPE string_table,
             sub_seq   TYPE i,
           END OF ty_plan.

    "! {Alan} yer tutucularını META değerleriyle doldurur; boş ya da eksik alan 168 (&1 = alan).
    CLASS-METHODS fill_pattern
      IMPORTING iv_pattern TYPE string
                iv_meta    TYPE string
      RETURNING VALUE(rv)  TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS meta_value
      IMPORTING iv_meta   TYPE string
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS meta_parse
      IMPORTING iv_meta   TYPE string
      RETURNING VALUE(rt) TYPE tt_meta.
    CLASS-METHODS meta_json
      IMPORTING it_meta   TYPE tt_meta
      RETURNING VALUE(rv) TYPE string.
    "! Yalnız yönetici; şablon yayınlanmış olmalı (167).
    CLASS-METHODS plan_cabinet
      IMPORTING iv_tpl        TYPE zdh_uuid
                iv_name       TYPE string
                iv_uname      TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rs)     TYPE ty_plan
      RAISING   zcx_dh.
    "! Üst klasörde C izni gerekir (040). Şablon yeniden denetlenir; son düzeyden sonra serbest alt klasör (iv_name).
    CLASS-METHODS plan_child
      IMPORTING iv_parent     TYPE zdh_uuid
                iv_meta       TYPE string OPTIONAL
                iv_name       TYPE string OPTIONAL
                iv_uname      TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rs)     TYPE ty_plan
      RAISING   zcx_dh.
  PRIVATE SECTION.
    CLASS-METHODS levels
      IMPORTING iv_tpl    TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE zcl_dh_cab_tpl=>tt_level.
    CLASS-METHODS json_unescape
      IMPORTING iv        TYPE string
      RETURNING VALUE(rv) TYPE string.
    CLASS-METHODS json_escape
      IMPORTING iv        TYPE string
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_cab_open IMPLEMENTATION.
  METHOD fill_pattern.
    rv = iv_pattern.
    DATA(lt_meta) = meta_parse( iv_meta ).
    FIND ALL OCCURRENCES OF REGEX `\{([^{}]+)\}` IN iv_pattern RESULTS DATA(lt_hits).
    " Sağdan sola değiştir: öndeki konumlar kaymaz.
    SORT lt_hits BY offset DESCENDING.
    LOOP AT lt_hits INTO DATA(ls_hit).
      DATA(ls_sub) = ls_hit-submatches[ 1 ].
      DATA(lv_field) = condense( substring( val = iv_pattern off = ls_sub-offset len = ls_sub-length ) ).
      READ TABLE lt_meta INTO DATA(ls_meta) WITH KEY name = lv_field.
      IF sy-subrc <> 0 OR condense( ls_meta-value ) = ``.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = lv_field ).
      ENDIF.
      rv = replace( val = rv off = ls_hit-offset len = ls_hit-length with = condense( ls_meta-value ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD meta_value.
    DATA(lt_meta) = meta_parse( iv_meta ).
    READ TABLE lt_meta INTO DATA(ls_meta) WITH KEY name = iv_name.
    IF sy-subrc = 0.
      rv = ls_meta-value.
    ENDIF.
  ENDMETHOD.

  METHOD meta_parse.
    FIND ALL OCCURRENCES OF REGEX `"((?:[^"\\]|\\.)*)"\s*:\s*"((?:[^"\\]|\\.)*)"` IN iv_meta RESULTS DATA(lt_hits).
    LOOP AT lt_hits INTO DATA(ls_hit).
      DATA(ls_n) = ls_hit-submatches[ 1 ].
      DATA(ls_v) = ls_hit-submatches[ 2 ].
      APPEND VALUE #( name  = json_unescape( substring( val = iv_meta off = ls_n-offset len = ls_n-length ) )
                      value = json_unescape( substring( val = iv_meta off = ls_v-offset len = ls_v-length ) ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD meta_json.
    DATA lt_parts TYPE string_table.
    LOOP AT it_meta INTO DATA(ls_meta).
      APPEND |"{ json_escape( ls_meta-name ) }":"{ json_escape( ls_meta-value ) }"| TO lt_parts.
    ENDLOOP.
    rv = |\{{ concat_lines_of( table = lt_parts sep = `,` ) }\}|.
  ENDMETHOD.

  METHOD plan_cabinet.
    IF zcl_dh_auth=>get( iv_uname )->is_admin( ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    SELECT SINGLE published_at FROM zdh_cab_tpl WHERE tpl_id = @iv_tpl INTO @DATA(lv_published).
    IF sy-subrc <> 0 OR lv_published IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '167' ).
    ENDIF.
    rs-name = condense( iv_name ).
    IF rs-name = ``.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Ad' ).
    ENDIF.
    rs-tpl_id = iv_tpl.
    rs-meta = `{}`.
  ENDMETHOD.

  METHOD plan_child.
    DATA lt_meta TYPE tt_meta.
    DATA lt_own TYPE string_table.

    IF zcl_dh_cab_auth=>allowed( iv_folder = iv_parent iv_code = 'C' iv_uname = iv_uname ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    SELECT SINGLE tpl_id, lvl_seq, meta, org_id FROM zdh_folder WHERE folder_id = @iv_parent INTO @DATA(ls_par).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    rs-parent_id = iv_parent.
    rs-tpl_id = ls_par-tpl_id.
    rs-org_id = ls_par-org_id.
    rs-meta = COND #( WHEN ls_par-meta IS INITIAL THEN `{}` ELSE ls_par-meta ).

    DATA(lt_levels) = COND zcl_dh_cab_tpl=>tt_level( WHEN ls_par-tpl_id IS NOT INITIAL THEN levels( ls_par-tpl_id ) ).
    IF lt_levels IS NOT INITIAL.
      " Yayından sonra düzey ya da belge türü değişmiş olabilir: açılışta yeniden denetle.
      DATA(lt_issues) = zcl_dh_cab_tpl=>check( lt_levels ).
      IF lt_issues IS NOT INITIAL.
        DATA(ls_issue) = lt_issues[ 1 ].
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = ls_issue-msgno iv_v1 = ls_issue-v1 iv_v2 = |{ ls_issue-level }| ).
      ENDIF.
    ENDIF.

    " Düzey sıraları ardışık olmayabilir (silinen düzeyin sırası yeniden verilmez):
    " sonraki düzey, sırası üst klasörünkinden büyük ilk düzeydir (lt_levels sıraya göre dizilidir).
    DATA ls_level TYPE zcl_dh_cab_tpl=>ty_level.
    DATA(lv_max) = 0.
    LOOP AT lt_levels INTO DATA(ls_next).
      IF ls_level IS INITIAL AND ls_next-seq > ls_par-lvl_seq.
        ls_level = ls_next.
      ENDIF.
      lv_max = nmax( val1 = lv_max val2 = ls_next-seq ).
    ENDLOOP.
    IF ls_level IS INITIAL.
      " Son düzeyden sonra (ya da şablonsuz klasörde) serbest alt klasör: üst verisi üstten gelir.
      rs-lvl_seq = ls_par-lvl_seq + 1.
      rs-name = condense( iv_name ).
      IF rs-name = ``.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Ad' ).
      ENDIF.
      RETURN.
    ENDIF.

    rs-lvl_seq = ls_level-seq.

    " Düzeyin kendi alanları girilen değerlerle üst klasörün değerlerine eklenir.
    lt_meta = meta_parse( rs-meta ).
    DATA(lt_input) = meta_parse( iv_meta ).
    SPLIT ls_level-meta AT `;` INTO TABLE lt_own.
    LOOP AT lt_own INTO DATA(lv_field).
      lv_field = condense( lv_field ).
      IF lv_field = ``.
        CONTINUE.
      ENDIF.
      READ TABLE lt_input INTO DATA(ls_in) WITH KEY name = lv_field.
      DATA(lv_value) = COND string( WHEN sy-subrc = 0 THEN condense( ls_in-value ) ).
      READ TABLE lt_meta ASSIGNING FIELD-SYMBOL(<ls_meta>) WITH KEY name = lv_field.
      IF sy-subrc = 0.
        <ls_meta>-value = lv_value.
      ELSE.
        APPEND VALUE #( name = lv_field value = lv_value ) TO lt_meta.
      ENDIF.
    ENDLOOP.
    rs-meta = meta_json( lt_meta ).

    IF ls_level-pattern IS INITIAL.
      rs-name = condense( iv_name ).
      IF rs-name = ``.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = ls_level-name ).
      ENDIF.
    ELSE.
      rs-name = fill_pattern( iv_pattern = ls_level-pattern iv_meta = rs-meta ).
    ENDIF.

    SELECT SINGLE dyn_auth FROM zdh_cab_lvl
      WHERE tpl_id = @ls_par-tpl_id AND seq = @rs-lvl_seq INTO @DATA(lv_dyn).
    IF lv_dyn = abap_true.
      DATA(lv_code) = CONV zdh_org-code( to_upper( meta_value( iv_meta = rs-meta iv_name = c_org_field ) ) ).
      IF lv_code IS NOT INITIAL.
        SELECT SINGLE org_id FROM zdh_org WHERE code = @lv_code INTO @DATA(lv_org).
        IF sy-subrc = 0.
          rs-org_id = lv_org.
        ENDIF.
      ENDIF.
    ENDIF.

    LOOP AT zcl_dh_cab_tpl=>parse_subs( ls_level-auto_sub ) INTO DATA(ls_sub).
      APPEND condense( ls_sub-name ) TO rs-subs.
    ENDLOOP.
    " Otomatik alt klasörler hiçbir düzeye denk gelmemeli: en büyük düzey sırasından büyük sıra alır.
    rs-sub_seq = lv_max + 1.
  ENDMETHOD.

  METHOD levels.
    SELECT seq, lvl_name, name_pattern, meta, auto_sub FROM zdh_cab_lvl
      WHERE tpl_id = @iv_tpl ORDER BY seq INTO TABLE @DATA(lt_lvl).
    rt = VALUE #( FOR l IN lt_lvl ( seq = l-seq name = condense( CONV string( l-lvl_name ) )
                                    pattern = condense( CONV string( l-name_pattern ) ) meta = l-meta
                                    auto_sub = l-auto_sub ) ).
  ENDMETHOD.

  METHOD json_unescape.
    rv = iv.
    REPLACE ALL OCCURRENCES OF `\"` IN rv WITH `"`.
    REPLACE ALL OCCURRENCES OF `\\` IN rv WITH `\`.
  ENDMETHOD.

  METHOD json_escape.
    rv = iv.
    REPLACE ALL OCCURRENCES OF `\` IN rv WITH `\\`.
    REPLACE ALL OCCURRENCES OF `"` IN rv WITH `\"`.
  ENDMETHOD.
ENDCLASS.
