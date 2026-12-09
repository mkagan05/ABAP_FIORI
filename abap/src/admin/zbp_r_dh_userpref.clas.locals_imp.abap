*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_userpref DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR UserPref RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserPref~validateOwner.
ENDCLASS.

CLASS lhc_userpref IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE abp_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi tercih satırını yazabilir.
    LOOP AT keys INTO DATA(ls_key) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_key-%tky ) TO failed-userpref.
      APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
