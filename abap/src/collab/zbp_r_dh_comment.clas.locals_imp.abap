*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_comment DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Comment RESULT result.
    METHODS set_created FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Comment~setCreated.
    METHODS validate_comment FOR VALIDATE ON SAVE
      IMPORTING keys FOR Comment~validateComment.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Comment RESULT result.
ENDCLASS.

CLASS lhc_comment IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Herkes; satır sahipliği kaydetmede doğrulanır.
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    lv_auth = if_abap_behv=>auth-allowed.
    result-%create = lv_auth.
    result-%delete = lv_auth.
  ENDMETHOD.

  METHOD set_created.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_comment IN LOCAL MODE
      ENTITY Comment UPDATE FIELDS ( Uname CreatedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky Uname = sy-uname CreatedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_comment.
    READ ENTITIES OF zr_dh_comment IN LOCAL MODE
      ENTITY Comment FIELDS ( DocId Text ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF condense( ls_row-Text ) = ``.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-comment.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '109' ) ) TO reported-comment.
      ELSEIF strlen( ls_row-Text ) > 1000.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-comment.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '113' iv_v1 = 1000 ) ) TO reported-comment.
      ELSEIF lo_auth->can_read( ls_row-DocId ) = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-comment.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-comment.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_comment IN LOCAL MODE
      ENTITY Comment FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname OR lo_auth->is_admin( ) = abap_true THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-comment.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_comment DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_comment IMPLEMENTATION.
  METHOD save_modified.
    " Bildirimler (plan M3 Ruling 8, 15): bahsedilenler (yalnız belgeyi görenler) ve belgeyi takip edenler.
    LOOP AT create-comment INTO DATA(ls_new).
      zcl_dh_notif=>mention( iv_doc = ls_new-DocId iv_author = ls_new-Uname iv_mentions = ls_new-Mentions ).
      SELECT SINGLE title FROM zdh_doc WHERE doc_id = @ls_new-DocId INTO @DATA(lv_title).
      zcl_dh_notif=>followers( iv_doc    = ls_new-DocId
                               iv_kind   = 'FOLLOW'
                               it_params = VALUE #( ( `COMMENT` ) ( condense( CONV string( lv_title ) ) )
                                                    ( CONV #( ls_new-Uname ) ) )
                               iv_except = ls_new-Uname ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
