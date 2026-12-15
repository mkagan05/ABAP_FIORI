"! Karar eylemleri etkileşimde denetlenir; kayıtta ZCL_DH_QDM=>apply_cr_* ile uygulanır.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             cr_id  TYPE zdh_uuid,
             action TYPE string,
             note   TYPE string,
           END OF ty_op,
           tt_op TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
    CLASS-DATA gt_ops TYPE tt_op.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_qcr DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR QCr RESULT result ##NEEDED.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR QCr RESULT result ##NEEDED.
    METHODS set_defaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR QCr~setDefaults.
    METHODS validate_cr FOR VALIDATE ON SAVE
      IMPORTING keys FOR QCr~validateCr.
    METHODS accept FOR MODIFY
      IMPORTING keys FOR ACTION QCr~accept RESULT result.
    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION QCr~reject RESULT result.
ENDCLASS.

CLASS lhc_qcr IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Talep açma dokümanı gören herkese açık (validateCr); karar check_cr_decide ile (yönetici ya da CH).
    result-%create = if_abap_behv=>auth-allowed.
    result-%action-accept = if_abap_behv=>auth-allowed.
    result-%action-reject = if_abap_behv=>auth-allowed.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_qcr IN LOCAL MODE ENTITY QCr FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows
      LET open = COND zif_dh_types=>ty_behv_fc( WHEN r-Status = 'N' THEN if_abap_behv=>fc-o-enabled
                                        ELSE if_abap_behv=>fc-o-disabled ) IN
      ( %tky = r-%tky %action-accept = open %action-reject = open ) ).
  ENDMETHOD.

  METHOD set_defaults.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_qcr IN LOCAL MODE ENTITY QCr FIELDS ( Status Prio ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DELETE lt_rows WHERE Status IS NOT INITIAL.
    CHECK lt_rows IS NOT INITIAL.
    MODIFY ENTITIES OF zr_dh_qcr IN LOCAL MODE
      ENTITY QCr UPDATE FIELDS ( Status Prio CreatedBy CreatedAt ChangedAt )
      WITH VALUE #( FOR r IN lt_rows ( %tky      = r-%tky
                                       Status    = 'N'
                                       Prio      = COND #( WHEN r-Prio IS INITIAL THEN 'N' ELSE r-Prio )
                                       CreatedBy = sy-uname
                                       CreatedAt = lv_now
                                       ChangedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_cr.
    READ ENTITIES OF zr_dh_qcr IN LOCAL MODE ENTITY QCr ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      TRY.
          zcl_dh_qdm=>check_cr_create( VALUE zdh_qcr( cr_id = ls_row-CrId cr_no = ls_row-CrNo qdoc_id = ls_row-QdocId reason = ls_row-Reason prio =
            ls_row-Prio status = ls_row-Status text = ls_row-Text created_by = ls_row-CreatedBy created_at = ls_row-CreatedAt dec_by = ls_row-DecBy
            dec_at = ls_row-DecAt dec_note = ls_row-DecNote changed_at = ls_row-ChangedAt ) ).
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_row-%tky ) TO failed-qcr.
          APPEND VALUE #( %tky = ls_row-%tky %msg = lx_rule ) TO reported-qcr.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD accept.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_cr_decide( iv_cr = ls_key-CrId iv_action = `accept` iv_note = CONV #( ls_key-%param-Note ) ).
          APPEND VALUE #( cr_id = ls_key-CrId action = `accept` note = ls_key-%param-Note ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qcr.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qcr.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qcr IN LOCAL MODE ENTITY QCr ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen talep sonuçta dönmez (yerel okuma DCL'i atlar).
    LOOP AT failed-qcr INTO DATA(ls_failed).
      DELETE lt_rows WHERE CrId = ls_failed-CrId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reject.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_cr_decide( iv_cr = ls_key-CrId iv_action = `reject` iv_note = CONV #( ls_key-%param-Note ) ).
          APPEND VALUE #( cr_id = ls_key-CrId action = `reject` note = ls_key-%param-Note ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qcr.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qcr.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qcr IN LOCAL MODE ENTITY QCr ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen talep sonuçta dönmez (yerel okuma DCL'i atlar).
    LOOP AT failed-qcr INTO DATA(ls_failed).
      DELETE lt_rows WHERE CrId = ls_failed-CrId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lsc_qcr DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_qcr IMPLEMENTATION.
  METHOD save_modified.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    TRY.
        " Kayıt kendi yazılır: satır, sonra numara ve sahip birim yöneticisine bildirim (aynı LUW).
        LOOP AT create-qcr INTO DATA(ls_new).
          INSERT zdh_qcr FROM @( VALUE zdh_qcr( cr_id = ls_new-CrId cr_no = ls_new-CrNo qdoc_id = ls_new-QdocId reason = ls_new-Reason prio =
            ls_new-Prio status = ls_new-Status text = ls_new-Text created_by = ls_new-CreatedBy created_at = ls_new-CreatedAt dec_by = ls_new-DecBy
            dec_at = ls_new-DecAt dec_note = ls_new-DecNote changed_at = ls_new-ChangedAt ) ).
          zcl_dh_qdm=>apply_cr_create( iv_cr = ls_new-CrId iv_today = sy-datlo iv_now = lv_now ).
        ENDLOOP.
        LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
          CASE ls_op-action.
            WHEN `accept`.
              zcl_dh_qdm=>apply_cr_accept( iv_cr = ls_op-cr_id iv_note = ls_op-note iv_now = lv_now ).
            WHEN `reject`.
              zcl_dh_qdm=>apply_cr_reject( iv_cr = ls_op-cr_id iv_note = ls_op-note iv_now = lv_now ).
          ENDCASE.
        ENDLOOP.
      CATCH zcx_dh INTO DATA(lx_error).
        " Numara verilemezse LUW başarı sayılmamalı: kısa döküm tüm değişikliği geri alır, ayrıntı ST22'de.
        RAISE SHORTDUMP lx_error.
    ENDTRY.
    " Ek/yönetilmeyen kayıtta CLEANUP yeniden tanımlanamaz (7.57): tampon burada boşaltılır.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.
ENDCLASS.
