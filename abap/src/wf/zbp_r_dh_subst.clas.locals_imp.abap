*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_subst DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Subst RESULT result.
    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR Subst~validateOwner.
    METHODS validate_subst FOR VALIDATE ON SAVE
      IMPORTING keys FOR Subst~validateSubst.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Subst RESULT result.
ENDCLASS.

CLASS lhc_subst IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi vekâletini yazar; yönetici (ZDH_APP 02) Kullanıcılar ekranından herkesinkini (M7a).
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      RETURN.
    ENDIF.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
      APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-subst.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_subst.
    " Vekil kendisi olamaz (090); bitiş başlangıçtan önce olamaz.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname Subst DateFrom DateTo ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF ls_row-Subst IS INITIAL OR ls_row-Subst = ls_row-Uname.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '090' ) ) TO reported-subst.
      ELSEIF ls_row-DateTo < ls_row-DateFrom.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
        APPEND VALUE #( %tky = ls_row-%tky
                        %msg = zcx_dh=>create( iv_msgno = '011' iv_v1 = 'DateTo' iv_v2 = ls_row-DateTo ) )
               TO reported-subst.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname OR lv_admin = abap_true THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-subst.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
