*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_markup DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Markup RESULT result.
    METHODS set_created FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Markup~setCreated.
    METHODS validate_markup FOR VALIDATE ON SAVE
      IMPORTING keys FOR Markup~validateMarkup.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Markup RESULT result.
ENDCLASS.

CLASS lhc_markup IMPLEMENTATION.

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

  METHOD set_created.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_markup IN LOCAL MODE
      ENTITY Markup UPDATE FIELDS ( CreatedBy CreatedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky CreatedBy = sy-uname CreatedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_markup.
    READ ENTITIES OF zr_dh_markup IN LOCAL MODE
      ENTITY Markup ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF lo_auth->can_read( ls_row-DocId ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-markup.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-markup.
        CONTINUE.
      ENDIF.
      TRY.
          zcl_dh_markup=>validate( VALUE #( mark_id = ls_row-MarkId doc_id = ls_row-DocId ver_no = ls_row-VerNo
                                            page_no = ls_row-PageNo kind = ls_row-Kind geom = ls_row-Geom
                                            color = ls_row-Color text = ls_row-Text stamp = ls_row-Stamp ) ).
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_row-%tky ) TO failed-markup.
        APPEND VALUE #( %tky = ls_row-%tky %msg = lx ) TO reported-markup.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_markup IN LOCAL MODE
      ENTITY Markup FIELDS ( CreatedBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-CreatedBy = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      DATA(lv_del) = COND zif_dh_types=>ty_behv_auth( WHEN lv_admin = abap_true THEN if_abap_behv=>auth-allowed ELSE lv_auth ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_del ) )
             TO result.
      IF ( requested_authorizations-%update = if_abap_behv=>mk-on AND lv_auth = if_abap_behv=>auth-unauthorized )
         OR ( requested_authorizations-%delete = if_abap_behv=>mk-on AND lv_del = if_abap_behv=>auth-unauthorized ).
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '131' ) ) TO reported-markup.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
