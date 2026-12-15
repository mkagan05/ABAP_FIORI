"! Gizli anahtar deposu (plan M4 Ruling 3): değer ZDH_SECRET'te SSF zarfıyla (PKCS#7, SSF
"! uygulaması ZDHOO, sistem PSE'si) şifreli durur; yalnız bu sistem açabilir. Giriş yalnız
"! ZDH_OO_SECRET raporuyla. Anahtar hiçbir yerde düz metin saklanmaz ve günlüğe yazılmaz.
CLASS zcl_dh_secret DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_secret.
    CONSTANTS gc_ssf_app TYPE ssfappl VALUE 'ZDHOO'.
    CONSTANTS gc_oo_jwt TYPE zdh_secret-secret_key VALUE 'OO_JWT'.
    "! Raporun kullandığı yazma: değer zarflanıp saklanır (aynı anahtarın eski değeri değişir).
    METHODS put
      IMPORTING iv_key   TYPE zdh_secret-secret_key
                iv_value TYPE xstring
      RAISING   zcx_dh.
  PRIVATE SECTION.
    TYPES tt_bin TYPE STANDARD TABLE OF ssfbin WITH EMPTY KEY.
    METHODS params
      EXPORTING ev_toolkit TYPE ssftoolkit
                ev_format  TYPE ssfform
                ev_profile TYPE ssfpab
                ev_id      TYPE ssfid
                ev_pab     TYPE ssfpab
                ev_pab_pw  TYPE ssfpabpw
      RAISING   zcx_dh.
    METHODS to_bin
      IMPORTING iv        TYPE xstring
      RETURNING VALUE(rt) TYPE tt_bin.
    METHODS from_bin
      IMPORTING it        TYPE tt_bin
                iv_len    TYPE i
      RETURNING VALUE(rv) TYPE xstring.
ENDCLASS.

CLASS zcl_dh_secret IMPLEMENTATION.
  METHOD zif_dh_secret~get.
    DATA lt_out TYPE tt_bin.
    DATA lt_recip TYPE STANDARD TABLE OF ssfinfo WITH EMPTY KEY.
    DATA lv_len TYPE i.
    SELECT SINGLE value FROM zdh_secret WHERE secret_key = @iv_key INTO @DATA(lv_env).
    IF sy-subrc <> 0 OR lv_env IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
    params( IMPORTING ev_toolkit = DATA(lv_toolkit) ev_format = DATA(lv_format)
                      ev_profile = DATA(lv_profile) ev_id = DATA(lv_id) ).
    lt_recip = VALUE #( ( id = lv_id profile = lv_profile ) ).
    DATA(lt_in) = to_bin( lv_env ).
    CALL FUNCTION 'SSF_KRN_DEVELOPE'
      EXPORTING
        ssftoolkit             = lv_toolkit
        str_format             = lv_format
        ostr_enveloped_data_l  = xstrlen( lv_env )
      IMPORTING
        ostr_output_data_l     = lv_len
      TABLES
        ostr_enveloped_data    = lt_in
        recipient              = lt_recip
        ostr_output_data       = lt_out
      EXCEPTIONS
        OTHERS                 = 1.
    IF sy-subrc <> 0 OR lv_len = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
    rv = from_bin( it = lt_out iv_len = lv_len ).
  ENDMETHOD.

  METHOD put.
    DATA lt_out TYPE tt_bin.
    DATA lt_recip TYPE STANDARD TABLE OF ssfinfo WITH EMPTY KEY.
    DATA lv_len TYPE i.
    IF iv_value IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
    " 7.57: SSF_KRN_ENVELOPE adres defterini (PAB) zorunlu ister; SSF_GET_PARAMETER'dan (SSFA) gelir.
    params( IMPORTING ev_toolkit = DATA(lv_toolkit) ev_format = DATA(lv_format)
                      ev_profile = DATA(lv_profile) ev_id = DATA(lv_id)
                      ev_pab = DATA(lv_pab) ev_pab_pw = DATA(lv_pab_pw) ).
    lt_recip = VALUE #( ( id = lv_id profile = lv_profile ) ).
    DATA(lt_in) = to_bin( iv_value ).
    CALL FUNCTION 'SSF_KRN_ENVELOPE'
      EXPORTING
        ssftoolkit            = lv_toolkit
        str_format            = lv_format
        ostr_input_data_l     = xstrlen( iv_value )
        str_pab               = lv_pab
        str_pab_password      = lv_pab_pw
      IMPORTING
        ostr_enveloped_data_l = lv_len
      TABLES
        ostr_input_data       = lt_in
        recipient_list        = lt_recip
        ostr_enveloped_data   = lt_out
      EXCEPTIONS
        OTHERS                = 1.
    IF sy-subrc <> 0 OR lv_len = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
    DATA(ls_row) = VALUE zdh_secret( secret_key = iv_key value = from_bin( it = lt_out iv_len = lv_len )
                                     changed_by = sy-uname ).
    GET TIME STAMP FIELD ls_row-changed_at.
    MODIFY zdh_secret FROM @ls_row.
  ENDMETHOD.

  METHOD params.
    CALL FUNCTION 'SSF_GET_PARAMETER'
      EXPORTING
        application   = gc_ssf_app
      IMPORTING
        ssftoolkit       = ev_toolkit
        str_format       = ev_format
        str_profile      = ev_profile
        str_profileid    = ev_id
        str_pab          = ev_pab
        str_pab_password = ev_pab_pw
      EXCEPTIONS
        OTHERS        = 1.
    IF sy-subrc <> 0 OR ev_profile IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
  ENDMETHOD.

  METHOD to_bin.
    DATA lv_off TYPE i.
    DATA(lv_len) = xstrlen( iv ).
    WHILE lv_off < lv_len.
      DATA(lv_chunk) = nmin( val1 = 255 val2 = lv_len - lv_off ).
      APPEND VALUE #( bindata = iv+lv_off(lv_chunk) ) TO rt.
      lv_off += lv_chunk.
    ENDWHILE.
  ENDMETHOD.

  METHOD from_bin.
    LOOP AT it INTO DATA(ls_bin).
      CONCATENATE rv ls_bin-bindata INTO rv IN BYTE MODE.
    ENDLOOP.
    IF xstrlen( rv ) > iv_len.
      rv = rv(iv_len).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
