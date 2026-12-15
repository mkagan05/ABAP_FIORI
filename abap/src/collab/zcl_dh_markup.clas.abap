"! <p class="shorttext synchronized">DocHub document markup rules</p>
"! Belge işaretleri (plan M4 Ruling 1; spec §6.5). Asıl dosya değişmez; işaret sürüme ve sayfaya bağlı,
"! koordinatlar sayfa boyutuna göre 0–1 oranı. Görme/ekleme belgeyi görme yetkisine bağlı (BO'da);
"! başkasının işaretini yalnız sahibi ya da yönetici siler.
CLASS zcl_dh_markup DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_max_per_page TYPE i VALUE 200.
    CONSTANTS gc_max_points TYPE i VALUE 500.
    CONSTANTS gc_max_geom TYPE i VALUE 20000.
    CONSTANTS gc_max_text TYPE i VALUE 500.

    TYPES tt_pt TYPE STANDARD TABLE OF f WITH EMPTY KEY.
    TYPES tt_pts TYPE STANDARD TABLE OF tt_pt WITH EMPTY KEY.
    TYPES: BEGIN OF ty_geom,
             x   TYPE f,
             y   TYPE f,
             w   TYPE f,
             h   TYPE f,
             pts TYPE tt_pts,
           END OF ty_geom.

    "! @raising zcx_dh | 130 (alan adı: PAGE KIND COLOR TEXT STAMP GEOM), 135 sayfa sınırı
    CLASS-METHODS validate
      IMPORTING is_mark TYPE zdh_markup
      RAISING   zcx_dh.
    CLASS-METHODS can_delete
      IMPORTING is_mark   TYPE zdh_markup
                iv_user   TYPE syuname
                iv_admin  TYPE abap_bool
      RETURNING VALUE(rv) TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-METHODS fail
      IMPORTING iv_field TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS geom_ok
      IMPORTING iv_kind   TYPE char1
                iv_json   TYPE string
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS has_keys
      IMPORTING iv_json   TYPE string
                it_keys   TYPE string_table
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS ratio
      IMPORTING iv_value  TYPE f
      RETURNING VALUE(rv) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_markup IMPLEMENTATION.
  METHOD validate.
    IF is_mark-page_no < 1.
      fail( `PAGE` ).
    ENDIF.
    IF NOT ( is_mark-kind = 'H' OR is_mark-kind = 'N' OR is_mark-kind = 'D' OR is_mark-kind = 'S' ).
      fail( `KIND` ).
    ENDIF.
    IF NOT matches( val = CONV string( is_mark-color ) regex = `^#[0-9A-Fa-f]{6}$` ).
      fail( `COLOR` ).
    ENDIF.
    IF strlen( is_mark-text ) > gc_max_text.
      fail( `TEXT` ).
    ENDIF.
    IF is_mark-kind = 'S' AND NOT ( is_mark-stamp = 'APPROVED' OR is_mark-stamp = 'REJECTED'
                                    OR is_mark-stamp = 'SEEN' OR is_mark-stamp = 'DRAFT' ).
      fail( `STAMP` ).
    ENDIF.
    IF geom_ok( iv_kind = is_mark-kind iv_json = is_mark-geom ) = abap_false.
      fail( `GEOM` ).
    ENDIF.
    SELECT COUNT(*) FROM zdh_markup
      WHERE doc_id = @is_mark-doc_id AND ver_no = @is_mark-ver_no AND page_no = @is_mark-page_no
        AND mark_id <> @is_mark-mark_id
      INTO @DATA(lv_count).
    IF lv_count >= gc_max_per_page.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '135' iv_v1 = gc_max_per_page ).
    ENDIF.
  ENDMETHOD.

  METHOD can_delete.
    rv = xsdbool( is_mark-created_by = iv_user OR iv_admin = abap_true ).
  ENDMETHOD.

  METHOD fail.
    RAISE EXCEPTION zcx_dh=>create( iv_msgno = '130' iv_v1 = iv_field ).
  ENDMETHOD.

  METHOD geom_ok.
    DATA ls_geom TYPE ty_geom.
    " Zorunlu anahtarlar metinde aranır: eksik sayı 0 olarak okunup geçerli sanılmasın.
    DATA(lt_keys) = SWITCH string_table( iv_kind
                      WHEN 'H' THEN VALUE #( ( `x` ) ( `y` ) ( `w` ) ( `h` ) )
                      WHEN 'D' THEN VALUE #( ( `pts` ) )
                      ELSE VALUE #( ( `x` ) ( `y` ) ) ).
    " Bilinmeyen anahtarlar ayrıştırmada yok sayılır: boyut sınırı olmadan istenildiği kadar veri saklanabilirdi.
    IF strlen( iv_json ) > gc_max_geom OR has_keys( iv_json = iv_json it_keys = lt_keys ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        /ui2/cl_json=>deserialize( EXPORTING json = iv_json CHANGING data = ls_geom ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    DATA(lv_lim) = CONV decfloat34( '1.000001' ).
    CASE iv_kind.
      WHEN 'H'.
        rv = xsdbool( ratio( ls_geom-x ) = abap_true AND ratio( ls_geom-y ) = abap_true
                      AND ls_geom-w > 0 AND ls_geom-h > 0
                      AND ls_geom-x + ls_geom-w <= lv_lim AND ls_geom-y + ls_geom-h <= lv_lim ).
      WHEN 'D'.
        IF lines( ls_geom-pts ) < 2 OR lines( ls_geom-pts ) > gc_max_points.
          RETURN.
        ENDIF.
        LOOP AT ls_geom-pts INTO DATA(lt_pt).
          IF lines( lt_pt ) <> 2 OR ratio( lt_pt[ 1 ] ) = abap_false OR ratio( lt_pt[ 2 ] ) = abap_false.
            RETURN.
          ENDIF.
        ENDLOOP.
        rv = abap_true.
      WHEN OTHERS.
        rv = xsdbool( ratio( ls_geom-x ) = abap_true AND ratio( ls_geom-y ) = abap_true ).
    ENDCASE.
  ENDMETHOD.

  METHOD has_keys.
    DATA(lv_json) = condense( iv_json ).
    IF strlen( lv_json ) < 2 OR lv_json(1) <> `{` OR substring( val = lv_json off = strlen( lv_json ) - 1 ) <> `}`.
      RETURN.
    ENDIF.
    LOOP AT it_keys INTO DATA(lv_key).
      IF find( val = lv_json regex = |"{ lv_key }"\\s*:\\s*[-0-9\\[]| ) < 0.
        RETURN.
      ENDIF.
    ENDLOOP.
    rv = abap_true.
  ENDMETHOD.

  METHOD ratio.
    rv = xsdbool( iv_value >= 0 AND iv_value <= 1 ).
  ENDMETHOD.
ENDCLASS.
