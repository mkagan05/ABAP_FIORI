"! OnlyOffice çağrıları SM59 hedefi ZDH_ONLYOFFICE üzerinden (sunucu, TLS ve vekil orada;
"! kodda adres yok). Hedefin yolu boş bırakılır: istek yolu çağrının kendisinden gelir.
CLASS zcl_dh_oo_fetch DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_oo_fetch.
    CONSTANTS gc_destination TYPE rfcdest VALUE 'ZDH_ONLYOFFICE'.
  PRIVATE SECTION.
    METHODS call
      IMPORTING iv_method TYPE string
                iv_path   TYPE string
                iv_body   TYPE string OPTIONAL
                iv_auth   TYPE string OPTIONAL
                iv_accept TYPE string OPTIONAL
      RETURNING VALUE(rv) TYPE xstring
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_oo_fetch IMPLEMENTATION.
  METHOD zif_dh_oo_fetch~get.
    " Yalnız yol ve sorgu kullanılır; sunucu SM59'dandır (adres zcl_dh_oo'da OO_URL ile denetlendi).
    FIND PCRE `^https?://[^/]+(/.*)?$` IN iv_url SUBMATCHES DATA(lv_path).
    rv = call( iv_method = `GET` iv_path = COND #( WHEN lv_path IS INITIAL THEN `/` ELSE lv_path ) ).
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~command.
    rv = cl_abap_codepage=>convert_from( call( iv_method = `POST` iv_path = `/coauthoring/CommandService.ashx`
                                               iv_body = iv_body iv_auth = iv_auth ) ).
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~convert.
    rv = cl_abap_codepage=>convert_from( call( iv_method = `POST` iv_path = `/ConvertService.ashx`
                                               iv_body = iv_body iv_auth = iv_auth
                                               iv_accept = `application/json` ) ).
  ENDMETHOD.

  METHOD call.
    DATA lo_client TYPE REF TO if_http_client.
    DATA lv_code TYPE i.
    cl_http_client=>create_by_destination( EXPORTING  destination = gc_destination
                                           IMPORTING  client      = lo_client
                                           EXCEPTIONS OTHERS      = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '126' ).
    ENDIF.
    lo_client->request->set_method( iv_method ).
    cl_http_utility=>set_request_uri( request = lo_client->request uri = iv_path ).
    IF iv_body IS NOT INITIAL.
      lo_client->request->set_content_type( `application/json` ).
      lo_client->request->set_cdata( iv_body ).
    ENDIF.
    IF iv_accept IS NOT INITIAL.
      lo_client->request->set_header_field( name = `Accept` value = iv_accept ).
    ENDIF.
    IF iv_auth IS NOT INITIAL.
      lo_client->request->set_header_field( name = `Authorization` value = iv_auth ).
    ENDIF.
    lo_client->send( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc = 0.
      lo_client->receive( EXCEPTIONS OTHERS = 1 ).
    ENDIF.
    IF sy-subrc <> 0.
      lo_client->close( ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = `http` ).
    ENDIF.
    lo_client->response->get_status( IMPORTING code = lv_code ).
    rv = lo_client->response->get_data( ).
    lo_client->close( ).
    IF lv_code <> 200.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '136' iv_v1 = |http { lv_code }| ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
