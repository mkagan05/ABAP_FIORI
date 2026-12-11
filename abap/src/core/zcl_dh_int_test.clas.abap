"! <p class="shorttext synchronized">DocHub integration connection test</p>
"! Plan M7b Ruling 6: Entegrasyonlar ekranındaki "Test et". Sonuç S (başarılı), E (hata), P (planlı);
"! ileti kodu istemcide çevrilir (PROVIDER, NOSERVER, MAIL_SENDER, NOCLASS, NODEST, RFC_DEST, HTTP, CONFIG, CS:<ok>/<uyarı>/<hata>).
CLASS zcl_dh_int_test DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_test,
             result  TYPE char1,
             ms      TYPE i,
             message TYPE string,
           END OF ty_test.
    CLASS-METHODS run
      IMPORTING iv_code   TYPE csequence
      RETURNING VALUE(rs) TYPE ty_test.
    "! Birim testi için HTTP yoklayıcı; boş verilirse gerçek yoklayıcıya döner.
    CLASS-METHODS set_probe_for_test IMPORTING io_probe TYPE REF TO zif_dh_http_probe.
  PRIVATE SECTION.
    CLASS-DATA go_probe TYPE REF TO zif_dh_http_probe.
    CLASS-METHODS check
      IMPORTING is_cfg    TYPE zdh_int_cfg
      RETURNING VALUE(rs) TYPE ty_test.
ENDCLASS.

CLASS zcl_dh_int_test IMPLEMENTATION.
  METHOD set_probe_for_test.
    go_probe = io_probe.
  ENDMETHOD.

  METHOD run.
    SELECT SINGLE * FROM zdh_int_cfg WHERE code = @iv_code INTO @DATA(ls_cfg).
    IF sy-subrc <> 0 OR ls_cfg-status = 'P'.
      rs = VALUE #( result = 'P' message = `PROVIDER` ).
      RETURN.
    ENDIF.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    rs = check( ls_cfg ).
    IF rs-ms = 0.
      rs-ms = zcl_dh_int_log=>elapsed( lv_start ).
    ENDIF.
    zcl_dh_int_log=>add( iv_code = ls_cfg-code iv_op = `test` iv_ms = rs-ms iv_result = rs-result
                         iv_msg = rs-message ).
  ENDMETHOD.

  METHOD check.
    CASE is_cfg-code.
      WHEN 'CS'.
        SELECT COUNT(*) FROM zdh_server INTO @DATA(lv_servers).
        IF lv_servers = 0.
          rs = VALUE #( result = 'E' message = `NOSERVER` ).
          RETURN.
        ENDIF.
        " RAP eylemi içinden: sunucu satırları yazılmaz (Depolar ekranının testAll'u yazar).
        DATA(ls_sum) = zcl_dh_server=>test_all( iv_store = abap_false ).
        rs = VALUE #( result  = COND #( WHEN ls_sum-fail > 0 THEN 'E' ELSE 'S' )
                      message = |CS:{ ls_sum-ok }/{ ls_sum-warn }/{ ls_sum-fail }| ).
      WHEN 'MAIL'.
        IF zcl_dh_config=>get_instance( )->get_value( 'MAIL_SENDER' ) IS INITIAL.
          rs = VALUE #( result = 'E' message = `MAIL_SENDER` ).
        ELSE.
          rs = VALUE #( result = 'S' message = `CONFIG` ).
        ENDIF.
      WHEN 'HR'.
        cl_abap_typedescr=>describe_by_name( EXPORTING p_name = 'ZCL_DH_ORG_SYNC' EXCEPTIONS type_not_found = 1 OTHERS = 2 ).
        rs = COND #( WHEN sy-subrc = 0 THEN VALUE #( result = 'S' message = `CONFIG` )
                     ELSE VALUE #( result = 'E' message = `NOCLASS` ) ).
      WHEN OTHERS.
        IF is_cfg-dest IS INITIAL.
          rs = VALUE #( result = 'S' message = `CONFIG` ).
          RETURN.
        ENDIF.
        " SM59 hedefi. ABAP RFC (tür 3) burada yoklanmaz: eşzamanlı RFC çağıranda örtük veritabanı
        " onayı yapar, RAP eylemi içinde yasak. Hedef tanımlıysa S/RFC_DEST; bağlantıyı SM59 sınar.
        SELECT SINGLE rfctype FROM rfcdes WHERE rfcdest = @is_cfg-dest INTO @DATA(lv_type).
        IF sy-subrc <> 0.
          rs = VALUE #( result = 'E' message = `NODEST` ).
          RETURN.
        ELSEIF lv_type <> 'G' AND lv_type <> 'H'.
          rs = VALUE #( result = 'S' message = `RFC_DEST` ).
          RETURN.
        ENDIF.
        DATA(lo_probe) = COND #( WHEN go_probe IS BOUND THEN go_probe
                                 ELSE CAST zif_dh_http_probe( NEW zcl_dh_http_probe( ) ) ).
        DATA(ls_resp) = lo_probe->get( iv_dest = is_cfg-dest iv_url = `` ).
        " Yalnız 2xx/3xx başarı: 401/404 hedefin yanlış ya da yetkisiz olduğunu gösterir.
        rs = VALUE #( result  = COND #( WHEN ls_resp-error IS INITIAL AND ls_resp-code >= 200 AND ls_resp-code < 400
                                        THEN 'S' ELSE 'E' )
                      ms      = ls_resp-ms
                      message = COND #( WHEN ls_resp-error IS INITIAL THEN |HTTP { ls_resp-code }| ELSE ls_resp-error ) ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
