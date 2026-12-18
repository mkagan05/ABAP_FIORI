*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_dash DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Dash RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR Dash~validateOwner.
ENDCLASS.

CLASS lhc_dash IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi satırını yazabilir.
    READ ENTITIES OF zr_dh_dash IN LOCAL MODE
      ENTITY Dash FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-dash.
      APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-dash.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
