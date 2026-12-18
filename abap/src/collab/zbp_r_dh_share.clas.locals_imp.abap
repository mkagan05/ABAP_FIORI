"! Etkileşimde hazırlanan paylaşımlar (düz jeton ve özetler burada; kayıtta yazılır, sonra silinir).
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-DATA gt_prepared TYPE zcl_dh_share=>tt_prepared.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_share DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Share RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Share RESULT result.
    METHODS create_share FOR MODIFY
      IMPORTING keys FOR ACTION Share~createShare RESULT result.
    METHODS revoke FOR MODIFY
      IMPORTING keys FOR ACTION Share~revoke RESULT result.
    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Share~approve RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Share~reject RESULT result.
    METHODS set_status
      IMPORTING it_keys   TYPE ANY TABLE
                iv_status TYPE zdh_share_status
                iv_decide TYPE abap_bool.
ENDCLASS.

CLASS lhc_share IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Paylaşma izni (SH) belgeye göre ZCL_DH_SHARE=>prepare'de; iptal ve karar örnek yetkisinde.
    IF requested_authorizations-%action-createShare = if_abap_behv=>mk-on.
      result-%action-createShare = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    SELECT * FROM zdh_share FOR ALL ENTRIES IN @keys WHERE share_id = @keys-ShareId INTO TABLE @DATA(lt_rows).
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_share) = VALUE #( lt_rows[ share_id = ls_key-ShareId ] OPTIONAL ).
      DATA(lv_revoke) = COND zif_dh_types=>ty_behv_auth( WHEN ls_share IS NOT INITIAL
                                                 AND zcl_dh_share=>can_revoke( ls_share ) = abap_true
                                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      DATA(lv_decide) = COND zif_dh_types=>ty_behv_auth( WHEN ls_share IS NOT INITIAL
                                                 AND zcl_dh_share=>can_decide( ls_share ) = abap_true
                                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky            = ls_key-%tky
                      %action-revoke  = COND #( WHEN requested_authorizations-%action-revoke = if_abap_behv=>mk-on
                                                THEN lv_revoke )
                      %action-approve = COND #( WHEN requested_authorizations-%action-approve = if_abap_behv=>mk-on
                                                THEN lv_decide )
                      %action-reject  = COND #( WHEN requested_authorizations-%action-reject = if_abap_behv=>mk-on
                                                THEN lv_decide ) ) TO result.
      IF ( requested_authorizations-%action-revoke = if_abap_behv=>mk-on AND lv_revoke <> if_abap_behv=>auth-allowed ).
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '100' ) ) TO reported-share.
      ELSEIF ( requested_authorizations-%action-approve = if_abap_behv=>mk-on
               OR requested_authorizations-%action-reject = if_abap_behv=>mk-on )
             AND lv_decide <> if_abap_behv=>auth-allowed.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '108' ) ) TO reported-share.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD create_share.
    DATA lv_now TYPE timestampl.
    DATA lt_to TYPE string_table.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_p) = ls_key-%param.
      DATA(lv_list) = CONV string( ls_p-Recipients ).
      REPLACE ALL OCCURRENCES OF `;` IN lv_list WITH `,`.
      SPLIT lv_list AT `,` INTO TABLE lt_to.
      TRY.
          DATA(lt_prep) = zcl_dh_share=>prepare(
            is_req = VALUE #( doc_id      = ls_p-DocId
                              kind        = ls_p-Kind
                              recipients  = lt_to
                              perm        = ls_p-Perm
                              expires_at  = ls_p-ExpiresAt
                              password    = ls_p-Password
                              max_views   = ls_p-MaxViews
                              watermark   = ls_p-Watermark
                              otp_req     = ls_p-OtpReq
                              notify_read = ls_p-NotifyRead
                              subject     = ls_p-Subject
                              message     = ls_p-Message )
            iv_now = lv_now ).
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-share.
          APPEND VALUE #( %cid = ls_key-%cid %msg = lx_rule ) TO reported-share.
          CONTINUE.
      ENDTRY.

      MODIFY ENTITIES OF zr_dh_share IN LOCAL MODE
        ENTITY Share CREATE FIELDS ( ShareId TargetKind TargetId Kind Recipient Perm ExpiresAt HasPassword MaxViews
                                     Watermark OtpReq NotifyRead Status Subject Message CreatedBy CreatedAt )
        WITH VALUE #( FOR p IN lt_prep INDEX INTO i
                      ( %cid        = |{ ls_key-%cid }-{ i }|
                        ShareId     = p-share-share_id
                        TargetKind  = p-share-target_kind
                        TargetId    = p-share-target_id
                        Kind        = p-share-kind
                        Recipient   = p-share-recipient
                        Perm        = p-share-perm
                        ExpiresAt   = p-share-expires_at
                        HasPassword = p-share-has_pw
                        MaxViews    = p-share-max_views
                        Watermark   = p-share-watermark
                        OtpReq      = p-share-otp_req
                        NotifyRead  = p-share-notify_read
                        Status      = p-share-status
                        Subject     = p-share-subject
                        Message     = p-share-message
                        CreatedBy   = p-share-created_by
                        CreatedAt   = p-share-created_at ) )
        FAILED DATA(ls_failed).
      IF ls_failed IS NOT INITIAL.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-share.
        CONTINUE.
      ENDIF.
      APPEND LINES OF lt_prep TO lcl_buffer=>gt_prepared.
      " Bağlantı adresi yalnız bu yanıtta: süreli bağlantı için (e-postada alıcıya gider; iç paylaşımda yok).
      LOOP AT lt_prep INTO DATA(ls_prep).
        APPEND VALUE #( %cid   = ls_key-%cid
                        %param = VALUE #( ShareId   = ls_prep-share-share_id
                                          Kind      = ls_prep-share-kind
                                          Recipient = ls_prep-share-recipient
                                          Status    = ls_prep-share-status
                                          Url       = COND #( WHEN ls_prep-share-kind = 'L' THEN ls_prep-url ) ) )
               TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_status.
    DATA lv_now TYPE timestampl.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_share\\Share.
    GET TIME STAMP FIELD lv_now.
    LOOP AT it_keys ASSIGNING FIELD-SYMBOL(<ls_key>).
      ASSIGN COMPONENT '%TKY' OF STRUCTURE <ls_key> TO FIELD-SYMBOL(<ls_tky>).
      APPEND INITIAL LINE TO lt_update ASSIGNING FIELD-SYMBOL(<ls_upd>).
      <ls_upd>-%tky = <ls_tky>.
      <ls_upd>-Status = iv_status.
      <ls_upd>-%control-Status = if_abap_behv=>mk-on.
      IF iv_decide = abap_true.
        <ls_upd>-DecidedBy = sy-uname.
        <ls_upd>-DecidedAt = lv_now.
        <ls_upd>-%control-DecidedBy = if_abap_behv=>mk-on.
        <ls_upd>-%control-DecidedAt = if_abap_behv=>mk-on.
      ENDIF.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_share IN LOCAL MODE ENTITY Share UPDATE FROM lt_update.
  ENDMETHOD.

  METHOD revoke.
    set_status( it_keys = keys iv_status = 'X' iv_decide = abap_false ).
    READ ENTITIES OF zr_dh_share IN LOCAL MODE ENTITY Share ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD approve.
    set_status( it_keys = keys iv_status = 'A' iv_decide = abap_true ).
    READ ENTITIES OF zr_dh_share IN LOCAL MODE ENTITY Share ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    set_status( it_keys = keys iv_status = 'J' iv_decide = abap_true ).
    READ ENTITIES OF zr_dh_share IN LOCAL MODE ENTITY Share ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lsc_share DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
  PRIVATE SECTION.
    METHODS mail
      IMPORTING is_share TYPE zdh_share
                iv_token TYPE string.
ENDCLASS.

CLASS lsc_share IMPLEMENTATION.
  METHOD save_modified.
    DATA lt_new TYPE zcl_dh_share=>tt_prepared.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    LOOP AT create-share INTO DATA(ls_created).
      READ TABLE lcl_buffer=>gt_prepared INTO DATA(ls_prep) WITH KEY share-share_id = ls_created-ShareId.
      IF sy-subrc = 0.
        APPEND ls_prep TO lt_new.
      ENDIF.
    ENDLOOP.
    IF lt_new IS NOT INITIAL.
      zcl_dh_share=>persist( lt_new ).
      " E-posta paylaşımı onaylıysa hemen gider; onay bekleyen karar anında yeni jetonla gider.
      LOOP AT lt_new INTO ls_prep WHERE share-kind = 'E' AND share-status = 'A'.
        mail( is_share = ls_prep-share iv_token = ls_prep-token ).
      ENDLOOP.
    ENDIF.

    LOOP AT update-share INTO DATA(ls_updated) WHERE %control-Status = if_abap_behv=>mk-on.
      TRY.
          CASE ls_updated-Status.
            WHEN 'X'.
              zcl_dh_share=>revoke( iv_share = ls_updated-ShareId ).
            WHEN 'A' OR 'J'.
              DATA(lv_token) = zcl_dh_share=>decide( iv_share   = ls_updated-ShareId
                                                     iv_approve = xsdbool( ls_updated-Status = 'A' )
                                                     iv_now     = lv_now ).
              IF lv_token IS NOT INITIAL.
                SELECT SINGLE * FROM zdh_share WHERE share_id = @ls_updated-ShareId INTO @DATA(ls_share).
                mail( is_share = ls_share iv_token = lv_token ).
              ENDIF.
          ENDCASE.
        CATCH zcx_dh INTO DATA(lx_error).
          " Örnek yetkisinde denetlendi; yine de olursa iz kalır (kayıt aşamasında ileti verilemez).
          zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = ls_updated-ShareId iv_action = 'ERROR'
                             iv_detail = lx_error->get_text( ) ).
      ENDTRY.
    ENDLOOP.
    " 7.57: with additional save'de CLEANUP yok; tampon kayıttan sonra burada boşalır.
    CLEAR lcl_buffer=>gt_prepared.
  ENDMETHOD.

  METHOD mail.
    TRY.
        zcl_dh_mail=>send_address( is_mail  = zcl_dh_share=>share_mail( is_share = is_share
                                                                        iv_url   = zcl_dh_share=>url( iv_token ) )
                                   iv_email = is_share-recipient ).
        zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = is_share-share_id iv_action = 'MAIL'
                           iv_detail = CONV #( is_share-recipient ) ).
      CATCH zcx_dh INTO DATA(lx_mail).
        zcl_dh_audit=>log( iv_obj_type = 'SHARE' iv_obj_id = is_share-share_id iv_action = 'MAIL_ERR'
                           iv_detail = |{ is_share-recipient }: { lx_mail->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_prepared.
  ENDMETHOD.
ENDCLASS.
