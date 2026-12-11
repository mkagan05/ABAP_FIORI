"! ICF düğümü /sap/bc/zdh_oo (plan M4 Ruling 6): Document Server'ın dosya indirmesi ve geri
"! çağırması. Anonim düğüm, ayrı sistem kullanıcısı (parolası yalnız SICF'te), yalnız HTTPS ve
"! yalnız Document Server'ın ağından erişilir; her istek Document Server JWT'si taşır.
CLASS zcl_dh_oo_http DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_extension.
    TYPES: BEGIN OF ty_response,
             status       TYPE i,
             content_type TYPE string,
             cdata        TYPE string,
             xdata        TYPE xstring,
           END OF ty_response.
    "! Saf yönlendirme (birim testli): GET /file?token=… ve POST /callback.
    CLASS-METHODS route
      IMPORTING iv_method TYPE string
                iv_path   TYPE string
                iv_token  TYPE string
                iv_body   TYPE string
                iv_auth   TYPE string
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_response.
ENDCLASS.

CLASS zcl_dh_oo_http IMPLEMENTATION.
  METHOD if_http_extension~handle_request.
    DATA lv_now TYPE timestampl.
    " Plan M7b Ruling 3: bu istekteki denetim satırları API kanalı ve istemci IP'siyle.
    zcl_dh_audit=>set_channel( iv_channel = 'A' iv_ip = server->request->get_header_field( `~remote_addr` ) ).
    GET TIME STAMP FIELD lv_now.
    DATA(ls) = route( iv_method = to_upper( server->request->get_method( ) )
                      iv_path   = server->request->get_header_field( `~path_info` )
                      iv_token  = server->request->get_form_field( `token` )
                      iv_body   = server->request->get_cdata( )
                      iv_auth   = server->request->get_header_field( `authorization` )
                      iv_now    = lv_now ).
    " Jeton kullanımı, oturum durumu, yeni sürüm ve denetim kalıcı olur.
    COMMIT WORK.
    server->response->set_status( code = ls-status reason = `` ).
    server->response->set_header_field( name = `Cache-Control` value = `no-store` ).
    server->response->set_header_field( name = `X-Content-Type-Options` value = `nosniff` ).
    server->response->set_content_type( ls-content_type ).
    IF ls-xdata IS NOT INITIAL.
      server->response->set_data( ls-xdata ).
    ELSE.
      server->response->set_cdata( ls-cdata ).
    ENDIF.
  ENDMETHOD.

  METHOD route.
    rs = VALUE #( status = 404 content_type = `text/plain` ).
    CASE iv_path.
      WHEN `/file`.
        IF iv_method <> `GET`.
          RETURN.
        ENDIF.
        TRY.
            zcl_dh_oo=>check_request( iv_auth = iv_auth iv_now = iv_now ).
          CATCH zcx_dh.
            rs-status = 403.
            RETURN.
        ENDTRY.
        DATA(ls_file) = zcl_dh_oo=>file( iv_token = iv_token iv_now = iv_now ).
        IF ls_file-found = abap_true.
          rs = VALUE #( status = 200 content_type = ls_file-mime xdata = ls_file-content ).
        ELSEIF ls_file-gone = abap_true.
          rs-status = 410.
        ENDIF.
      WHEN `/callback`.
        IF iv_method <> `POST`.
          RETURN.
        ENDIF.
        rs = VALUE #( status       = 200
                      content_type = `application/json`
                      cdata        = zcl_dh_oo=>callback( iv_body = iv_body iv_auth = iv_auth iv_now = iv_now ) ).
    ENDCASE.
  ENDMETHOD.
ENDCLASS.
