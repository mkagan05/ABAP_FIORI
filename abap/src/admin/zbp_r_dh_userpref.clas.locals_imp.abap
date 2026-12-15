*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_userpref DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR UserPref RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserPref~validateOwner.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR UserPref RESULT result.
ENDCLASS.

CLASS lhc_userpref IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    " Başkasının tercih satırında taslak açılamaz (taslak kilidi sahibinin dil değişikliğini engellerdi).
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_key-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky         = ls_key-%tky
                      %update      = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %action-Edit = COND #( WHEN requested_authorizations-%action-Edit = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi tercih satırını yazabilir.
    LOOP AT keys INTO DATA(ls_key) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_key-%tky ) TO failed-userpref.
      APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
