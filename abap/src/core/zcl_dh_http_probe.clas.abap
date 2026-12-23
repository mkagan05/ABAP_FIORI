"! <p class="shorttext synchronized">DocHub HTTP probe (ICM)</p>
"! GET isteği; süre ve durum kodu. Yalnız gerçek sistemde çalışır (kurulum kabul testi).
CLASS zcl_dh_http_probe DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_http_probe.
    "! Yanıt bekleme sınırı (sn). Sunucular sırayla tek OData isteğinde yoklanır; sessizce düşen bir sunucu
    "! ağ geçidi zaman aşımını doldurmasın, Çevrimdışı (F) sayılsın.
    CONSTANTS gc_timeout TYPE i VALUE 5.
ENDCLASS.

CLASS zcl_dh_http_probe IMPLEMENTATION.
  METHOD zif_dh_http_probe~get.
    DATA lo_client TYPE REF TO if_http_client.
    DATA(lv_start) = zcl_dh_int_log=>start( ).
    IF iv_dest IS NOT INITIAL.
      cl_http_client=>create_by_destination( EXPORTING destination = CONV rfcdest( iv_dest )
                                             IMPORTING client      = lo_client
                                             EXCEPTIONS OTHERS     = 1 ).
    ELSE.
      cl_http_client=>create_by_url( EXPORTING url    = CONV string( iv_url )
                                     IMPORTING client = lo_client
                                     EXCEPTIONS OTHERS = 1 ).
    ENDIF.
    IF sy-subrc <> 0 OR lo_client IS INITIAL.
      rs-error = `CLIENT`.
      RETURN.
    ENDIF.
    lo_client->request->set_method( if_http_request=>co_request_method_get ).
    IF iv_dest IS NOT INITIAL AND iv_url IS NOT INITIAL.
      cl_http_utility=>set_request_uri( request = lo_client->request uri = CONV string( iv_url ) ).
    ENDIF.
    lo_client->send( EXPORTING timeout = gc_timeout EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      lo_client->receive( EXCEPTIONS OTHERS = 2 ).
    ENDIF.
    IF sy-subrc <> 0.
      lo_client->get_last_error( IMPORTING message = rs-error ).
      IF rs-error IS INITIAL.
        rs-error = `HTTP_COMMUNICATION_FAILURE`.
      ENDIF.
    ELSE.
      lo_client->response->get_status( IMPORTING code = rs-code ).
      rs-body = lo_client->response->get_cdata( ).
    ENDIF.
    rs-ms = zcl_dh_int_log=>elapsed( lv_start ).
    lo_client->close( EXCEPTIONS OTHERS = 0 ).
  ENDMETHOD.
ENDCLASS.
