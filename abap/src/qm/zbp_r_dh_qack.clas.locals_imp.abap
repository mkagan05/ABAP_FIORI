"! Onaylanan satırlar; kayıtta ZCL_DH_QDM=>apply_ack ile yazılır.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             qdoc_id TYPE zdh_uuid,
             rev     TYPE i,
             uname   TYPE syuname,
           END OF ty_op,
           tt_op TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
    CLASS-DATA gt_ops TYPE tt_op.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_qack DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR QAck RESULT result ##NEEDED.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR QAck RESULT result ##NEEDED.
    METHODS acknowledge FOR MODIFY
      IMPORTING keys FOR ACTION QAck~acknowledge RESULT result.
ENDCLASS.

CLASS lhc_qack IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Yalnız kendi satırı (Ruling 4): check_ack denetler.
    result-%action-acknowledge = if_abap_behv=>auth-allowed.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_qack IN LOCAL MODE ENTITY QAck FIELDS ( Status Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows
      ( %tky                = r-%tky
        %action-acknowledge = COND #( WHEN r-Status = 'P' AND r-Uname = sy-uname THEN if_abap_behv=>fc-o-enabled
                                      ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD acknowledge.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_qdm=>check_ack( iv_qdoc = ls_key-QdocId iv_rev = CONV #( ls_key-Rev ) iv_uname = ls_key-Uname ).
          APPEND VALUE #( qdoc_id = ls_key-QdocId rev = ls_key-Rev uname = ls_key-Uname ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-qack.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-qack.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_qack IN LOCAL MODE ENTITY QAck ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Başkasının satırı sonuçta dönmez (yerel okuma DCL'i atlar).
    LOOP AT failed-qack INTO DATA(ls_failed).
      DELETE lt_rows WHERE QdocId = ls_failed-QdocId AND Rev = ls_failed-Rev AND Uname = ls_failed-Uname.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lsc_qack DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_qack IMPLEMENTATION.
  METHOD save_modified.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
      zcl_dh_qdm=>apply_ack( iv_qdoc = ls_op-qdoc_id iv_rev = ls_op-rev iv_uname = ls_op-uname iv_now = lv_now ).
    ENDLOOP.
    " 7.57: with additional save'de CLEANUP yok; tampon kayıttan sonra burada boşalır.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.
ENDCLASS.
