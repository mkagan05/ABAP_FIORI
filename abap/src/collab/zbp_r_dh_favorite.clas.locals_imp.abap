*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_favorite DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Favorite RESULT result.
    METHODS set_created FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Favorite~setCreated.
    METHODS validate_own FOR VALIDATE ON SAVE
      IMPORTING keys FOR Favorite~validateOwn.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Favorite RESULT result.
ENDCLASS.

CLASS lhc_favorite IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD set_created.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_favorite IN LOCAL MODE
      ENTITY Favorite UPDATE FIELDS ( CreatedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky CreatedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_own.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_row).
      IF ls_row-Uname <> sy-uname OR lo_auth->can_read( ls_row-DocId ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-favorite.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-favorite.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_favorite IN LOCAL MODE
      ENTITY Favorite FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.

    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-favorite.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
