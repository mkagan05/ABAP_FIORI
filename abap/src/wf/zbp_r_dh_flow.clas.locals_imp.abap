*"* Akış tanımı: yalnız yönetici yazar (ZDH_APP 02). Eylemler denetler ve arabelleğe yazar;
*"* ZCL_DH_WF_DESIGN kayıt aşamasında çalışır (Ruling 1, 3).

CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             kind TYPE c LENGTH 1,
             flow TYPE zdh_wf_id,
             json TYPE string,
             new  TYPE zdh_wf_id,
             name TYPE zdh_text,
           END OF ty_op.
    CLASS-DATA gt_ops TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_flow DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Flow RESULT result.
    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK Flow.
    METHODS validate_new FOR VALIDATE ON SAVE
      IMPORTING keys FOR Flow~validateNew.
    METHODS save_graph FOR MODIFY
      IMPORTING keys FOR ACTION Flow~saveGraph RESULT result.
    METHODS publish FOR MODIFY
      IMPORTING keys FOR ACTION Flow~publish RESULT result.
    METHODS copy FOR MODIFY
      IMPORTING keys FOR ACTION Flow~copy RESULT result.
    METHODS validate FOR READ
      IMPORTING keys FOR FUNCTION Flow~validate RESULT result.
    METHODS get_graph FOR READ
      IMPORTING keys FOR FUNCTION Flow~getGraph RESULT result.
ENDCLASS.

CLASS lhc_flow IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yazma ve eylemler: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin). Okuma işlevleri herkese.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-flow.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%action-saveGraph = lv_auth.
    result-%action-publish = lv_auth.
    result-%action-copy = lv_auth.
  ENDMETHOD.

  METHOD lock.
    " Tasarım tek yöneticinin işi; sürüm kuralı taslağı korur. Ayrı kilit tutulmaz.
    IF keys IS INITIAL.
      RETURN.
    ENDIF.
  ENDMETHOD.

  METHOD validate_new.
    READ ENTITIES OF zr_dh_flow IN LOCAL MODE
      ENTITY Flow FIELDS ( FlowId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF zcl_dh_wf_design=>latest( ls_row-FlowId ) IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-flow.
        APPEND VALUE #( %tky = ls_row-%tky
                        %msg = zcx_dh=>create( iv_msgno = '094' iv_v1 = ls_row-FlowId ) ) TO reported-flow.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD save_graph.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF zcl_dh_wf_design=>latest( ls_key-FlowId ) IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '096' iv_v1 = ls_key-FlowId ).
          ENDIF.
          IF zcl_dh_wf_graph=>from_json( ls_key-%param-Graph )-steps IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '079' ).
          ENDIF.
          APPEND VALUE #( kind = 'G' flow = ls_key-FlowId json = ls_key-%param-Graph ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flow.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-flow.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flow IN LOCAL MODE
      ENTITY Flow ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD publish.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(ls_latest) = zcl_dh_wf_design=>latest( ls_key-FlowId ).
          IF ls_latest-status <> 'D'.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '095' iv_v1 = ls_key-FlowId ).
          ENDIF.
          LOOP AT zcl_dh_wf_design=>issues( ls_key-FlowId ) INTO DATA(ls_issue) WHERE severity = 'E'.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = ls_issue-msgno iv_v1 = ls_issue-step_id ).
          ENDLOOP.
          APPEND VALUE #( kind = 'P' flow = ls_key-FlowId ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flow.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-flow.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flow IN LOCAL MODE
      ENTITY Flow ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD copy.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF zcl_dh_wf_design=>latest( ls_key-FlowId ) IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '096' iv_v1 = ls_key-FlowId ).
          ENDIF.
          IF ls_key-%param-NewId IS INITIAL
             OR zcl_dh_wf_design=>latest( ls_key-%param-NewId ) IS NOT INITIAL
             OR line_exists( lcl_buffer=>gt_ops[ kind = 'C' new = ls_key-%param-NewId ] ).
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '094' iv_v1 = ls_key-%param-NewId ).
          ENDIF.
          APPEND VALUE #( kind = 'C' flow = ls_key-FlowId new = ls_key-%param-NewId name = ls_key-%param-Name )
                 TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-flow.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-flow.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_flow IN LOCAL MODE
      ENTITY Flow ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD validate.
    " Akışın son sürümü doğrulanır (tasarımcı her zaman son sürümü düzenler).
    LOOP AT keys INTO DATA(ls_key).
      LOOP AT zcl_dh_wf_design=>issues( ls_key-FlowId ) INTO DATA(ls_issue).
        APPEND VALUE #( %tky   = ls_key-%tky
                        %param = VALUE #( Severity = ls_issue-severity
                                          Msgno    = ls_issue-msgno
                                          StepId   = ls_issue-step_id
                                          Message  = zcl_dh_wf_validate=>text( ls_issue ) ) ) TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_graph.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %tky   = ls_key-%tky
                      %param = VALUE #( Graph = zcl_dh_wf_graph=>to_json(
                                          zcl_dh_wf_graph=>load( iv_flow = ls_key-FlowId
                                                                 iv_ver  = ls_key-Ver )->graph( ) ) ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_flow DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_flow IMPLEMENTATION.

  METHOD save_modified.
    TRY.
        LOOP AT create-flow INTO DATA(ls_new).
          zcl_dh_wf_design=>create( iv_flow = ls_new-FlowId iv_name = ls_new-Name iv_doctypes = ls_new-Doctypes ).
        ENDLOOP.
        LOOP AT update-flow INTO DATA(ls_upd).
          DATA(ls_latest) = zcl_dh_wf_design=>latest( ls_upd-FlowId ).
          SELECT SINGLE name FROM zi_dh_wfflowtext WHERE flowid = @ls_upd-FlowId INTO @DATA(lv_name).
          zcl_dh_wf_design=>set_header(
            iv_flow     = ls_upd-FlowId
            iv_name     = COND zdh_text( WHEN ls_upd-%control-Name = if_abap_behv=>mk-on THEN ls_upd-Name ELSE lv_name )
            iv_doctypes = COND #( WHEN ls_upd-%control-Doctypes = if_abap_behv=>mk-on THEN ls_upd-Doctypes
                                  ELSE ls_latest-doctypes ) ).
        ENDLOOP.
        LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
          CASE ls_op-kind.
            WHEN 'G'.
              zcl_dh_wf_design=>save_graph( iv_flow = ls_op-flow iv_json = ls_op-json ).
            WHEN 'P'.
              zcl_dh_wf_design=>publish( ls_op-flow ).
            WHEN 'C'.
              zcl_dh_wf_design=>copy( iv_flow = ls_op-flow iv_new = ls_op-new iv_name = ls_op-name ).
          ENDCASE.
        ENDLOOP.
      CATCH zcx_dh INTO DATA(lx_error).
        " Denetimler eylemde yapıldı; arada başka oturum değiştirdiyse denetim günlüğüne yazılır.
        zcl_dh_audit=>log( iv_obj_type = 'WF' iv_obj_id = VALUE #( ) iv_action = 'ERROR'
                           iv_detail   = lx_error->get_text( ) ).
    ENDTRY.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

ENDCLASS.
