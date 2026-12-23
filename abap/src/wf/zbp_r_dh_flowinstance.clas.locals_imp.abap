*"* Örnek eylemleri: denetim eylemde, motor kayıt aşamasında (Ruling 3).

CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             kind TYPE c LENGTH 1,
             inst TYPE zdh_uuid,
             doc  TYPE zdh_uuid,
             flow TYPE zdh_wf_id,
             to   TYPE syuname,
             note TYPE string,
           END OF ty_op.
    CLASS-DATA gt_ops TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_flowinstance DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR FlowInstance RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR FlowInstance RESULT result.
    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK FlowInstance.
    METHODS remind FOR MODIFY
      IMPORTING keys FOR ACTION FlowInstance~remind RESULT result.
    METHODS reassign FOR MODIFY
      IMPORTING keys FOR ACTION FlowInstance~reassign RESULT result.
    METHODS retry_system_step FOR MODIFY
      IMPORTING keys FOR ACTION FlowInstance~retrySystemStep RESULT result.
    METHODS skip_system_step FOR MODIFY
      IMPORTING keys FOR ACTION FlowInstance~skipSystemStep RESULT result.
    METHODS start_flow FOR MODIFY
      IMPORTING keys FOR ACTION FlowInstance~startFlow.
ENDCLASS.

CLASS lhc_flowinstance IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; hatırlat/devret/yeniden dene/atla örnek başına (yönetici ya da akış sahibi), başlatma belge görünürlüğüyle.
    IF requested_authorizations-%action-startFlow = if_abap_behv=>mk-on.
      result-%action-startFlow = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-remind = if_abap_behv=>mk-on.
      result-%action-remind = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-reassign = if_abap_behv=>mk-on.
      result-%action-reassign = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-retrySystemStep = if_abap_behv=>mk-on.
      result-%action-retrySystemStep = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-skipSystemStep = if_abap_behv=>mk-on.
      result-%action-skipSystemStep = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    READ ENTITIES OF zr_dh_flowinstance IN LOCAL MODE
      ENTITY FlowInstance FIELDS ( FlowId Ver ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    LOOP AT lt_rows INTO DATA(ls_row).
      SELECT SINGLE owner FROM zdh_wf WHERE flow_id = @ls_row-FlowId AND ver = @ls_row-Ver INTO @DATA(lv_owner).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN lv_admin = abap_true OR lv_owner = sy-uname
                                          THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky                    = ls_row-%tky
                      %action-remind          = COND #( WHEN requested_authorizations-%action-remind = if_abap_behv=>mk-on
                                                        THEN lv_auth )
                      %action-reassign        = COND #( WHEN requested_authorizations-%action-reassign = if_abap_behv=>mk-on
                                                        THEN lv_auth )
                      %action-retrySystemStep = COND #( WHEN requested_authorizations-%action-retrySystemStep
                                                             = if_abap_behv=>mk-on
                                                        THEN lv_auth )
                      %action-skipSystemStep  = COND #( WHEN requested_authorizations-%action-skipSystemStep
                                                             = if_abap_behv=>mk-on
                                                        THEN lv_auth ) ) TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-flowinstance.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD lock.
    " Örnek durumu motorda denetlenir (devam etmiyorsa 073); ayrı kilit tutulmaz.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.
  ENDMETHOD.

  METHOD remind.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( kind = 'M' inst = ls_key-InstId ) TO lcl_buffer=>gt_ops.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flowinstance IN LOCAL MODE
      ENTITY FlowInstance ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reassign.
    LOOP AT keys INTO DATA(ls_key).
      IF ls_key-%param-ToUser IS INITIAL.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flowinstance.
        APPEND VALUE #( %tky = ls_key-%tky
                        %msg = zcx_dh=>create( iv_msgno = '011' iv_v1 = 'ToUser' iv_v2 = space ) ) TO reported-flowinstance.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( kind = 'A' inst = ls_key-InstId to = ls_key-%param-ToUser ) TO lcl_buffer=>gt_ops.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flowinstance IN LOCAL MODE
      ENTITY FlowInstance ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD retry_system_step.
    " Denetim eylemde (190), yazım kayıt aşamasında (Ruling 3).
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_wf_engine=>check_system_step( ls_key-InstId ).
          APPEND VALUE #( kind = 'Y' inst = ls_key-InstId ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flowinstance.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-flowinstance.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flowinstance IN LOCAL MODE
      ENTITY FlowInstance ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD skip_system_step.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF ls_key-%param-Reason IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '191' ).
          ENDIF.
          zcl_dh_wf_engine=>check_system_step( ls_key-InstId ).
          APPEND VALUE #( kind = 'K' inst = ls_key-InstId note = ls_key-%param-Reason ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flowinstance.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-flowinstance.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flowinstance IN LOCAL MODE
      ENTITY FlowInstance ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD start_flow.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          " Görmek ve rolde bu türde akış başlatma (WF) izni (plan M7a Task 7).
          DATA(lo_auth) = zcl_dh_auth=>get( ).
          IF lo_auth->can_read( ls_key-%param-DocId ) = abap_false
             OR lo_auth->can_doc( iv_doc_id = ls_key-%param-DocId iv_action = 'WF' ) = abap_false.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
          ENDIF.
          IF line_exists( lcl_buffer=>gt_ops[ kind = 'S' doc = ls_key-%param-DocId ] ).
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '089' ).
          ENDIF.
          zcl_dh_wf_engine=>check_start( iv_doc = ls_key-%param-DocId iv_flow = ls_key-%param-FlowId ).
          APPEND VALUE #( kind = 'S' doc = ls_key-%param-DocId flow = ls_key-%param-FlowId ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-flowinstance.
          APPEND VALUE #( %cid = ls_key-%cid %msg = lx_error ) TO reported-flowinstance.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_flowinstance DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_flowinstance IMPLEMENTATION.

  METHOD save_modified.
    LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
      TRY.
          CASE ls_op-kind.
            WHEN 'S'.
              zcl_dh_wf_engine=>start( iv_doc = ls_op-doc iv_flow = ls_op-flow ).
            WHEN 'M'.
              zcl_dh_wf_engine=>remind( ls_op-inst ).
            WHEN 'A'.
              SELECT task_id FROM zdh_wf_task WHERE inst_id = @ls_op-inst AND status = 'O'
                INTO TABLE @DATA(lt_open).
              LOOP AT lt_open INTO DATA(ls_open).
                zcl_dh_wf_engine=>reassign( iv_task = ls_open-task_id iv_to = ls_op-to ).
              ENDLOOP.
            WHEN 'Y'.
              zcl_dh_wf_engine=>retry_system_step( ls_op-inst ).
            WHEN 'K'.
              zcl_dh_wf_engine=>skip_system_step( iv_inst = ls_op-inst iv_reason = ls_op-note ).
          ENDCASE.
        CATCH zcx_dh INTO DATA(lx_error).
          " Eylemden sonra örnek kapandıysa (eşzamanlı karar) kayıt bozulmaz.
          zcl_dh_audit=>log( iv_obj_type = 'WF' iv_obj_id = COND #( WHEN ls_op-inst IS INITIAL THEN ls_op-doc ELSE ls_op-inst )
                             iv_action   = 'ERROR' iv_detail = lx_error->get_text( ) ).
      ENDTRY.
    ENDLOOP.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

ENDCLASS.
