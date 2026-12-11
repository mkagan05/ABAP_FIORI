"! <p class="shorttext synchronized">DocHub user language</p>
"! DocHub dili kullanıcı tercihidir (ZDH_USER_PREF); yoksa ZDH_CONFIG DEFAULT_LANG; yoksa oturum dili, o da
"! desteklenmiyorsa İngilizce. Özbekçe SAP'de kurulu olmadığı için yalnız tercihle seçilir.
CLASS zcl_dh_language DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS get_user_language
      IMPORTING iv_uname      TYPE syuname DEFAULT sy-uname
                iv_logon_lang TYPE sylangu DEFAULT sy-langu
      RETURNING VALUE(rv)     TYPE zdh_lang.
ENDCLASS.


CLASS zcl_dh_language IMPLEMENTATION.

  METHOD get_user_language.
    SELECT SINGLE lang FROM zdh_user_pref WHERE uname = @iv_uname INTO @rv.
    IF sy-subrc = 0 AND rv IS NOT INITIAL.
      RETURN.
    ENDIF.
    rv = zcl_dh_config=>get_instance( )->get_default_lang( ).
    IF rv IS NOT INITIAL.
      RETURN.
    ENDIF.
    rv = SWITCH #( iv_logon_lang
                   WHEN 'T' THEN 'tr'
                   WHEN 'R' THEN 'ru'
                   ELSE 'en' ).
  ENDMETHOD.

ENDCLASS.
