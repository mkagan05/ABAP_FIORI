"! <p class="shorttext synchronized">DocHub in-app notifications</p>
"! Uygulama içi bildirim (zil, plan M3 Ruling 8). Metin dil bağımsız saklanır: tür + parametreler (JSON
"! dizi); istemci kullanıcının dilinde kurar. Kişinin kendi eylemi kendisine bildirilmez.
"! Kayıt aşamasından ya da kendi LUW'u olan işleyicilerden çağrılır; COMMIT çağıranındır.
CLASS zcl_dh_notif DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS add
      IMPORTING iv_user   TYPE syuname
                iv_kind   TYPE zdh_notif_kind
                it_params TYPE string_table
                iv_link   TYPE csequence
                iv_actor  TYPE syuname DEFAULT sy-uname.
ENDCLASS.

CLASS zcl_dh_notif IMPLEMENTATION.
  METHOD add.
    DATA lv_now TYPE timestampl.
    IF iv_user IS INITIAL OR iv_user = iv_actor.
      RETURN.
    ENDIF.
    GET TIME STAMP FIELD lv_now.
    TRY.
        DATA(lv_id) = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        RETURN.
    ENDTRY.
    INSERT zdh_notif FROM @( VALUE #( notif_id   = lv_id
                                      uname      = iv_user
                                      kind       = iv_kind
                                      params     = /ui2/cl_json=>serialize( data = it_params )
                                      link       = iv_link
                                      created_at = lv_now
                                      is_read    = abap_false ) ).
  ENDMETHOD.
ENDCLASS.
