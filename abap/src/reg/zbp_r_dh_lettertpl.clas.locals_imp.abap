*"* Giden yazı şablonu işleyicisi (plan M8 Task 3)

CLASS lhc_lettertemplate DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR LetterTemplate RESULT result.
    METHODS validate_file FOR VALIDATE ON SAVE
      IMPORTING keys FOR LetterTemplate~validateFile.
ENDCLASS.

CLASS lhc_lettertemplate IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Okuma herkese açık; oluşturma, değiştirme, silme yalnız yönetici (ZDH_APP 02).
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-lettertemplate.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD validate_file.
    READ ENTITIES OF zr_dh_lettertpl IN LOCAL MODE
      ENTITY LetterTemplate FIELDS ( Name FileName Content ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_tpl).
    LOOP AT lt_tpl INTO DATA(ls_tpl).
      TRY.
          zcl_dh_letter=>check_file( iv_title = ls_tpl-Name iv_name = ls_tpl-FileName
                                     iv_size  = xstrlen( ls_tpl-Content ) ).
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_tpl-%tky ) TO failed-lettertemplate.
          APPEND VALUE #( %tky = ls_tpl-%tky %msg = lx ) TO reported-lettertemplate.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
