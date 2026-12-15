"! Yıl bazlı numara (plan M5 Ruling 3): sayaç ZDH_NUM (nesne × yıl), biçim ZDH_CONFIG.
"! {YYYY} yıl, {NNNNNN} sıfır dolgulu sıra (N sayısı kadar hane). Kayıt aşamasında çağrılır.
CLASS zcl_dh_number DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF gc_object,
        reg_in  TYPE char10 VALUE 'REG_IN',
        reg_out TYPE char10 VALUE 'REG_OUT',
        qcr     TYPE char10 VALUE 'QCR',
      END OF gc_object.
    "! @raising zcx_dh | 138 biçimde sıra yeri yok ya da sayaç yazılamadı
    CLASS-METHODS next
      IMPORTING iv_object TYPE char10
                iv_date   TYPE d
      RETURNING VALUE(rv) TYPE string
      RAISING   zcx_dh.
    CLASS-METHODS format
      IMPORTING iv_object TYPE char10
      RETURNING VALUE(rv) TYPE string.
    "! Kayıt eyleminde (etkileşim) çağrılır: biçim hatası kayıt aşamasına kalmasın.
    "! @raising zcx_dh | 138 biçimde sıra yeri yok
    CLASS-METHODS check_format
      IMPORTING iv_object TYPE char10
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_number IMPLEMENTATION.
  METHOD format.
    DATA(lv_key) = SWITCH zdh_config-conf_key( iv_object WHEN gc_object-reg_in THEN 'REG_IN_FMT'
                                                          WHEN gc_object-reg_out THEN 'REG_OUT_FMT'
                                                          WHEN gc_object-qcr THEN 'QCR_FMT' ).
    IF lv_key IS NOT INITIAL.
      rv = condense( zcl_dh_config=>get_instance( )->get_value( lv_key ) ).
    ENDIF.
    IF rv IS INITIAL.
      rv = SWITCH #( iv_object WHEN gc_object-reg_in THEN `GLN-{YYYY}-{NNNNNN}`
                               WHEN gc_object-reg_out THEN `GDN-{YYYY}-{NNNNNN}`
                               WHEN gc_object-qcr THEN `DDT-{YYYY}-{NNNN}` ).
    ENDIF.
  ENDMETHOD.

  METHOD check_format.
    DATA(lv_fmt) = format( iv_object ).
    FIND PCRE `\{(N+)\}` IN lv_fmt.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '138' iv_v1 = lv_fmt ).
    ENDIF.
    " Sayaç yıl başına tutulur: yıl yoksa numara her yıl yinelenir. Numara alanı 20 karakterdir
    " ({YYYY} 4 karakter, {N…} ayraçsız uzunluğunda yer tutar): uzun biçim sessizce kesilirdi.
    DATA(lv_len) = strlen( lv_fmt ) - 4.
    IF lv_fmt NS `{YYYY}` OR lv_len > 20.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '138' iv_v1 = lv_fmt ).
    ENDIF.
  ENDMETHOD.

  METHOD next.
    check_format( iv_object ).
    DATA(lv_fmt) = format( iv_object ).
    FIND PCRE `\{(N+)\}` IN lv_fmt SUBMATCHES DATA(lv_ns).
    DATA(lv_year) = CONV zdh_num-num_year( iv_date(4) ).
    DATA lv_last TYPE i.
    SELECT SINGLE FOR UPDATE last_no FROM zdh_num WHERE object = @iv_object AND num_year = @lv_year
      INTO @lv_last.
    IF sy-subrc = 0.
      lv_last = lv_last + 1.
      UPDATE zdh_num SET last_no = @lv_last WHERE object = @iv_object AND num_year = @lv_year.
    ELSE.
      lv_last = 1.
      INSERT zdh_num FROM @( VALUE #( object = iv_object num_year = lv_year last_no = lv_last ) ).
      IF sy-subrc <> 0.
        " Yılın ilk numarasını eşzamanlı başka bir oturum aldı: satır artık var, kilitleyip sürdür.
        SELECT SINGLE FOR UPDATE last_no FROM zdh_num WHERE object = @iv_object AND num_year = @lv_year
          INTO @lv_last.
        IF sy-subrc = 0.
          lv_last = lv_last + 1.
          UPDATE zdh_num SET last_no = @lv_last WHERE object = @iv_object AND num_year = @lv_year.
        ENDIF.
      ENDIF.
    ENDIF.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '138' iv_v1 = iv_object ).
    ENDIF.
    DATA(lv_width) = strlen( lv_ns ).
    DATA(lv_seq) = |{ lv_last ALIGN = RIGHT PAD = '0' WIDTH = lv_width }|.
    rv = replace( val = lv_fmt sub = `{YYYY}` with = |{ lv_year }| ).
    rv = replace( val = rv sub = |\{{ lv_ns }\}| with = lv_seq ).
  ENDMETHOD.
ENDCLASS.
