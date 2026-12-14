CLASS lhc_mailin DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR MailIn RESULT result.
    METHODS mark_imported FOR MODIFY
      IMPORTING keys FOR ACTION MailIn~markImported RESULT result.
    METHODS discard FOR MODIFY
      IMPORTING keys FOR ACTION MailIn~discard RESULT result.
ENDCLASS.

CLASS lhc_mailin IMPLEMENTATION.
  METHOD get_instance_authorizations.
    " Satırı gören (kuralın türünde ve biriminde UP) ya da yönetici; diğerine eylem kapalı.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_ok) = lv_admin.
      IF lv_ok = abap_false.
        SELECT SINGLE @abap_true FROM zi_dh_mailvisible
          WHERE MailId = @ls_key-MailId AND Uname = @sy-uname INTO @lv_ok.
      ENDIF.
      DATA(lv_auth) = COND #( WHEN lv_ok = abap_true THEN if_abap_behv=>auth-allowed
                              ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = ls_key-%tky %action-markImported = lv_auth %action-discard = lv_auth ) TO result.
      IF lv_ok = abap_false AND ( requested_authorizations-%action-markImported = if_abap_behv=>mk-on
                                  OR requested_authorizations-%action-discard = if_abap_behv=>mk-on ).
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-mailin.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD mark_imported.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_mailin\\MailIn.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(ls_done) = zcl_dh_mail_store=>mark_imported( iv_mail = ls_key-MailId iv_doc_ids = ls_key-%param-DocIds ).
          APPEND VALUE #( %tky = ls_key-%tky Status = ls_done-status DoneBy = ls_done-done_by DoneAt = ls_done-done_at
                          DocIds = ls_done-doc_ids ) TO lt_update.
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-mailin.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx ) TO reported-mailin.
      ENDTRY.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_mailin IN LOCAL MODE
      ENTITY MailIn UPDATE FIELDS ( Status DoneBy DoneAt DocIds ) WITH lt_update.
    READ ENTITIES OF zr_dh_mailin IN LOCAL MODE
      ENTITY MailIn ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_res).
    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD discard.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_mailin\\MailIn.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(ls_done) = zcl_dh_mail_store=>discard( ls_key-MailId ).
          APPEND VALUE #( %tky = ls_key-%tky Status = ls_done-status DoneBy = ls_done-done_by DoneAt = ls_done-done_at
                          DocIds = ls_done-doc_ids ) TO lt_update.
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-mailin.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx ) TO reported-mailin.
      ENDTRY.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_mailin IN LOCAL MODE
      ENTITY MailIn UPDATE FIELDS ( Status DoneBy DoneAt DocIds ) WITH lt_update.
    READ ENTITIES OF zr_dh_mailin IN LOCAL MODE
      ENTITY MailIn ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_res).
    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.
