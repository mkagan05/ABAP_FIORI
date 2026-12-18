*"* Görev eylemleri: denetim eylemde (motorun check_* yöntemleri), yazma kayıt aşamasında (Ruling 3).

CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             kind     TYPE c LENGTH 1,
             task     TYPE zdh_uuid,
             decision TYPE zdh_wf_decision,
             note     TYPE string,
             to       TYPE syuname,
           END OF ty_op.
    CLASS-DATA gt_ops TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_task DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Task RESULT result.
    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK Task.
    METHODS decide FOR MODIFY
      IMPORTING keys FOR ACTION Task~decide RESULT result.
    METHODS forward FOR MODIFY
      IMPORTING keys FOR ACTION Task~forward RESULT result.
ENDCLASS.

CLASS lhc_task IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; görevin kişiye ait olduğu eylemde denetlenir (atanan ya da geçerli vekil).
    IF requested_authorizations-%action-decide = if_abap_behv=>mk-on.
      result-%action-decide = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-forward = if_abap_behv=>mk-on.
      result-%action-forward = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD lock.
    " Görev satırı motorda durum denetimiyle korunur (açık değilse 073); ayrı kilit tutulmaz.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.
  ENDMETHOD.

  METHOD decide.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF line_exists( lcl_buffer=>gt_ops[ task = ls_key-TaskId ] ).
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
          ENDIF.
          zcl_dh_wf_engine=>check_decide( iv_task     = ls_key-TaskId
                                          iv_decision = ls_key-%param-Decision
                                          iv_note     = ls_key-%param-Note ).
          APPEND VALUE #( kind = 'D' task = ls_key-TaskId decision = ls_key-%param-Decision
                          note = ls_key-%param-Note ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-task.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-task.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_task IN LOCAL MODE
      ENTITY Task ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_tasks).
    result = VALUE #( FOR t IN lt_tasks ( %tky = t-%tky %param = t ) ).
  ENDMETHOD.

  METHOD forward.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF line_exists( lcl_buffer=>gt_ops[ task = ls_key-TaskId ] ).
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
          ENDIF.
          zcl_dh_wf_engine=>check_forward( iv_task = ls_key-TaskId iv_to = ls_key-%param-ToUser ).
          APPEND VALUE #( kind = 'F' task = ls_key-TaskId to = ls_key-%param-ToUser ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-task.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-task.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_task IN LOCAL MODE
      ENTITY Task ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_tasks).
    result = VALUE #( FOR t IN lt_tasks ( %tky = t-%tky %param = t ) ).
  ENDMETHOD.

ENDCLASS.

CLASS lsc_task DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_task IMPLEMENTATION.

  METHOD save_modified.
    " Denetimler eylemde yapıldı; bu arada başka oturum aynı görevi kapattıysa motor 073 verir,
    " kayıt bozulmasın diye denetim günlüğüne yazılır.
    LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
      TRY.
          CASE ls_op-kind.
            WHEN 'D'.
              zcl_dh_wf_engine=>decide( iv_task = ls_op-task iv_decision = ls_op-decision iv_note = ls_op-note ).
            WHEN 'F'.
              zcl_dh_wf_engine=>forward( iv_task = ls_op-task iv_to = ls_op-to ).
          ENDCASE.
        CATCH zcx_dh INTO DATA(lx_error).
          zcl_dh_audit=>log( iv_obj_type = 'WF' iv_obj_id = ls_op-task iv_action = 'ERROR'
                             iv_detail   = lx_error->get_text( ) ).
      ENDTRY.
    ENDLOOP.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

ENDCLASS.
