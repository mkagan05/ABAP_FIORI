"! Etkileşimde denetlenen eylemler; ek kayıtta sırayla ZCL_DH_REG=>apply_* ile uygulanır.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_op,
             reg_id TYPE zdh_uuid,
             action TYPE string,
             org_id TYPE zdh_uuid,
             resp   TYPE syuname,
             note   TYPE zdh_reg_log-note,
             folder TYPE zdh_uuid,
             doc_id TYPE zdh_uuid,
             main   TYPE abap_bool,
             new_id TYPE zdh_uuid,
           END OF ty_op,
           tt_op TYPE STANDARD TABLE OF ty_op WITH EMPTY KEY.
    CLASS-DATA gt_ops TYPE tt_op.
ENDCLASS.

CLASS lcl_buffer IMPLEMENTATION.
ENDCLASS.

CLASS lhc_registry DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Registry RESULT result ##NEEDED.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Registry RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Registry RESULT result ##NEEDED.
    METHODS set_defaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Registry~setDefaults.
    METHODS validate_entry FOR VALIDATE ON SAVE
      IMPORTING keys FOR Registry~validateEntry.
    METHODS register FOR MODIFY
      IMPORTING keys FOR ACTION Registry~register RESULT result.
    METHODS route FOR MODIFY
      IMPORTING keys FOR ACTION Registry~route RESULT result.
    METHODS reply FOR MODIFY
      IMPORTING keys FOR ACTION Registry~reply RESULT result.
    METHODS send FOR MODIFY
      IMPORTING keys FOR ACTION Registry~send RESULT result.
    METHODS close FOR MODIFY
      IMPORTING keys FOR ACTION Registry~close RESULT result.
    METHODS file_to_cabinet FOR MODIFY
      IMPORTING keys FOR ACTION Registry~fileToCabinet RESULT result.
    METHODS attach FOR MODIFY
      IMPORTING keys FOR ACTION Registry~attach RESULT result.
ENDCLASS.

CLASS lhc_registry IMPLEMENTATION.
  METHOD get_global_authorizations.
    " Birim ve tür yetkisi örneğe bağlı (Ruling 6): oluşturmada validateEntry, eylemlerde check_action denetler.
    result-%create = if_abap_behv=>auth-allowed.
    result-%update = if_abap_behv=>auth-allowed.
    result-%delete = if_abap_behv=>auth-allowed.
    result-%action-register = if_abap_behv=>auth-allowed.
    result-%action-route = if_abap_behv=>auth-allowed.
    result-%action-reply = if_abap_behv=>auth-allowed.
    result-%action-send = if_abap_behv=>auth-allowed.
    result-%action-close = if_abap_behv=>auth-allowed.
    result-%action-fileToCabinet = if_abap_behv=>auth-allowed.
    result-%action-attach = if_abap_behv=>auth-allowed.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    " Taslağı kaydeden düzenler; ayrıca birimde CH (düzenleme) ya da DL (silme).
    " Gizlilik seviyesi de aranır (zcl_dh_reg=>can_act): listede görünmeyen evrak değiştirilemez.
    SELECT * FROM zdh_reg FOR ALL ENTRIES IN @keys WHERE reg_id = @keys-RegId INTO TABLE @DATA(lt_rows).
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_row) = VALUE #( lt_rows[ reg_id = ls_key-RegId ] OPTIONAL ).
      DATA(lv_edit) = COND zif_dh_types=>ty_behv_auth(
        WHEN ls_row IS NOT INITIAL
             AND ( ls_row-created_by = sy-uname
                   OR zcl_dh_reg=>can_act( iv_action = 'CH' is_reg = ls_row ) = abap_true )
        THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      " Taslağı iptal etmek evrak izni X ister (M7a kararı).
      DATA(lv_delete) = COND zif_dh_types=>ty_behv_auth(
        WHEN ls_row IS NOT INITIAL
             AND zcl_dh_reg=>reg_code_ok( `X` ) = abap_true
             AND ( ls_row-created_by = sy-uname
                   OR zcl_dh_reg=>can_act( iv_action = 'DL' is_reg = ls_row ) = abap_true )
        THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_key-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_edit )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_delete ) )
             TO result.
      IF ( requested_authorizations-%update = if_abap_behv=>mk-on AND lv_edit <> if_abap_behv=>auth-allowed )
         OR ( requested_authorizations-%delete = if_abap_behv=>mk-on AND lv_delete <> if_abap_behv=>auth-allowed ).
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-registry.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry FIELDS ( Dir Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    result = VALUE #( FOR r IN lt_rows
      LET draft = COND zif_dh_types=>ty_behv_fc( WHEN r-Status = 'D' THEN if_abap_behv=>fc-o-enabled
                                         ELSE if_abap_behv=>fc-o-disabled )
          open  = COND zif_dh_types=>ty_behv_fc( WHEN r-Dir = 'I' AND ( r-Status = 'H' OR r-Status = 'W' )
                                         THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) IN
      ( %tky             = r-%tky
        %update          = draft
        %delete          = draft
        %action-register = draft
        %action-route    = open
        %action-reply    = open
        %action-send     = COND #( WHEN r-Dir = 'O' AND r-Status = 'P' THEN if_abap_behv=>fc-o-enabled
                                   ELSE if_abap_behv=>fc-o-disabled )
        %action-close    = COND #( WHEN r-Dir = 'I' AND ( r-Status = 'H' OR r-Status = 'W' OR r-Status = 'A' )
                                   THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD set_defaults.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DELETE lt_rows WHERE Status IS NOT INITIAL.
    CHECK lt_rows IS NOT INITIAL.
    MODIFY ENTITIES OF zr_dh_registry IN LOCAL MODE
      ENTITY Registry UPDATE FIELDS ( Status CreatedBy CreatedAt ChangedBy ChangedAt )
      WITH VALUE #( FOR r IN lt_rows ( %tky      = r-%tky
                                       Status    = 'D'
                                       CreatedBy = sy-uname
                                       CreatedAt = lv_now
                                       ChangedBy = sy-uname
                                       ChangedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_entry.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(ls_reg) = VALUE zdh_reg( reg_id = ls_row-RegId reg_no = ls_row-RegNo dir = ls_row-Dir reg_date = ls_row-RegDate party = ls_row-Party ext_no
        = ls_row-ExtNo subject = ls_row-Subject rtype = ls_row-Rtype channel = ls_row-Channel org_id = ls_row-OrgId resp = ls_row-Resp due_rule =
        ls_row-DueRule due_date = ls_row-DueDate status = ls_row-Status conf_level = ls_row-ConfLevel ref_id = ls_row-RefId folder_id =
        ls_row-FolderId created_by = ls_row-CreatedBy created_at = ls_row-CreatedAt changed_by = ls_row-ChangedBy changed_at = ls_row-ChangedAt ).
      TRY.
          zcl_dh_reg=>check_create( ls_reg ).
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_row-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_row-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD register.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          " Zorunlu alanlar taslakta da denetlenir; kayıttan hemen önce bir kez daha.
          zcl_dh_reg=>check_required( zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `register` ) ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `register` ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD route.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `route` ).
          IF ls_key-%param-OrgId IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = 'ORG_ID' ).
          ENDIF.
          " Olmayan birime havale edilen kaydı kimse göremez.
          SELECT SINGLE org_id FROM zdh_org WHERE org_id = @ls_key-%param-OrgId INTO @DATA(lv_org).
          IF sy-subrc <> 0 OR lv_org IS INITIAL.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '137' iv_v1 = 'ORG_ID' ).
          ENDIF.
          APPEND VALUE #( reg_id = ls_key-RegId action = `route` org_id = ls_key-%param-OrgId
                          resp = ls_key-%param-Resp note = ls_key-%param-Note ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD reply.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `reply` ).
          DATA(lv_new) = cl_system_uuid=>create_uuid_x16_static( ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `reply` new_id = lv_new ) TO lcl_buffer=>gt_ops.
          " Yeni giden taslağın kimliği hemen döner; ekran kayıttan sonra onu açar (Ruling 9).
          APPEND VALUE #( %tky = ls_key-%tky %param = VALUE #( RegId = lv_new ) ) TO result.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
        CATCH cx_uuid_error.
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD send.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `send` ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `send` ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD close.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `close` ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `close` note = ls_key-%param-Note ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD file_to_cabinet.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `file` ).
          zcl_dh_reg=>check_folder( ls_key-%param-FolderId ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `file` folder = ls_key-%param-FolderId ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD attach.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_reg=>check_action( iv_reg = ls_key-RegId iv_action = `attach` ).
          zcl_dh_reg=>check_attach( iv_reg = ls_key-RegId iv_doc = ls_key-%param-DocId ).
          APPEND VALUE #( reg_id = ls_key-RegId action = `attach` doc_id = ls_key-%param-DocId
                          main = ls_key-%param-IsMain ) TO lcl_buffer=>gt_ops.
        CATCH zcx_dh INTO DATA(lx_rule).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-registry.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_rule ) TO reported-registry.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_registry IN LOCAL MODE ENTITY Registry ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    " Reddedilen evrak sonuçta dönmez (yerel okuma DCL'i atlar; gizli evrakın alanları sızmasın).
    LOOP AT failed-registry INTO DATA(ls_failed).
      DELETE lt_rows WHERE RegId = ls_failed-RegId.
    ENDLOOP.
    result = VALUE #( FOR r IN lt_rows ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lsc_registry DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
ENDCLASS.

CLASS lsc_registry IMPLEMENTATION.
  METHOD save_modified.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    " C10: taslak düzenlemesi ETag alanını (ChangedAt) ilerletir (QDoc ile aynı).
    LOOP AT update-registry INTO DATA(ls_upd).
      UPDATE zdh_reg SET changed_by = @sy-uname, changed_at = @lv_now WHERE reg_id = @ls_upd-RegId.
    ENDLOOP.
    " Silinen taslağın bağları ve geçmişi de gider (satırı yönetilen kayıt siler).
    LOOP AT delete-registry INTO DATA(ls_deleted).
      DELETE FROM zdh_reg_doc WHERE reg_id = @ls_deleted-RegId.
      DELETE FROM zdh_reg_log WHERE reg_id = @ls_deleted-RegId.
    ENDLOOP.

    LOOP AT lcl_buffer=>gt_ops INTO DATA(ls_op).
      TRY.
          CASE ls_op-action.
            WHEN `register`.
              zcl_dh_reg=>apply_register( iv_reg = ls_op-reg_id iv_now = lv_now iv_today = sy-datlo ).
            WHEN `route`.
              zcl_dh_reg=>apply_route( iv_reg  = ls_op-reg_id iv_org = ls_op-org_id iv_resp = ls_op-resp
                                       iv_note = ls_op-note   iv_now = lv_now ).
            WHEN `reply`.
              zcl_dh_reg=>apply_reply( iv_reg = ls_op-reg_id iv_new = ls_op-new_id iv_now = lv_now ).
            WHEN `send`.
              zcl_dh_reg=>apply_send( iv_reg = ls_op-reg_id iv_now = lv_now ).
            WHEN `close`.
              zcl_dh_reg=>apply_close( iv_reg = ls_op-reg_id iv_note = ls_op-note iv_now = lv_now ).
            WHEN `file`.
              zcl_dh_reg=>apply_file( iv_reg = ls_op-reg_id iv_folder = ls_op-folder iv_now = lv_now ).
            WHEN `attach`.
              zcl_dh_reg=>apply_attach( iv_reg = ls_op-reg_id iv_doc = ls_op-doc_id iv_main = ls_op-main
                                        iv_now = lv_now ).
          ENDCASE.
        CATCH zcx_dh INTO DATA(lx_error).
          " Kurallar etkileşimde denetlendi; kayıt aşamasında hata olursa LUW başarı sayılmamalı:
          " kısa döküm tüm değişikliği geri alır (RAP: save başarısız olamaz), ayrıntı ST22'de.
          RAISE SHORTDUMP lx_error.
      ENDTRY.
    ENDLOOP.
    " Ek/yönetilmeyen kayıtta CLEANUP yeniden tanımlanamaz (7.57): tampon burada boşaltılır.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR lcl_buffer=>gt_ops.
  ENDMETHOD.
ENDCLASS.
