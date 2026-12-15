*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_folder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Folder RESULT result.
    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE Folder.
    METHODS move FOR MODIFY
      IMPORTING keys FOR ACTION Folder~move RESULT result.
    METHODS new_cabinet FOR MODIFY
      IMPORTING keys FOR ACTION Folder~newCabinet RESULT result.
    METHODS open_child FOR MODIFY
      IMPORTING keys FOR ACTION Folder~openChild RESULT result.
    METHODS grant_folder FOR MODIFY
      IMPORTING keys FOR ACTION Folder~grantFolder RESULT result.
    METHODS revoke_folder FOR MODIFY
      IMPORTING keys FOR ACTION Folder~revokeFolder RESULT result.
    METHODS remove_folder FOR MODIFY
      IMPORTING keys FOR ACTION Folder~removeFolder RESULT result.
    METHODS set_inherit FOR MODIFY
      IMPORTING keys FOR ACTION Folder~setInherit RESULT result.
    "! Planı yazar (klasör, kullanıcı dilinde ad, otomatik alt klasörler); yeni klasörün kimliği.
    METHODS apply_plan
      IMPORTING is_plan   TYPE zcl_dh_cab_open=>ty_plan
      RETURNING VALUE(rv) TYPE zdh_uuid.
ENDCLASS.

CLASS lhc_folder IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-folder.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-move = lv_auth.
  ENDMETHOD.

  METHOD precheck_delete.
    " Yalnız boş klasör silinir: içinde belge ya da alt klasör varsa 041.
    LOOP AT keys INTO DATA(ls_key).
      SELECT SINGLE @abap_true FROM zdh_folder_doc WHERE folder_id = @ls_key-FolderId INTO @DATA(lv_has_doc).
      SELECT SINGLE @abap_true FROM zdh_folder WHERE parent_id = @ls_key-FolderId INTO @DATA(lv_has_child).
      IF lv_has_doc = abap_true OR lv_has_child = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-folder.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '041' ) ) TO reported-folder.
      ENDIF.
      CLEAR: lv_has_doc, lv_has_child.
    ENDLOOP.
  ENDMETHOD.

  METHOD move.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_folder\\Folder.
    DATA lt_seen TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA lv_cursor TYPE zdh_uuid.
    DATA lv_cycle TYPE abap_bool.

    LOOP AT keys INTO DATA(ls_key).
      " Yeni üstten köke yürü: klasörün kendisine ulaşılırsa kendi altına taşınıyordur (043).
      CLEAR: lt_seen, lv_cycle.
      lv_cursor = ls_key-%param-NewParent.
      WHILE lv_cursor IS NOT INITIAL.
        IF lv_cursor = ls_key-FolderId.
          lv_cycle = abap_true.
          EXIT.
        ENDIF.
        INSERT lv_cursor INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
        SELECT SINGLE parent_id FROM zdh_folder WHERE folder_id = @lv_cursor INTO @lv_cursor.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
      ENDWHILE.
      " Olmayan hedefe taşınan klasör ağaçtan kopar ve kimseye görünmez olur.
      IF ls_key-%param-NewParent IS NOT INITIAL.
        SELECT SINGLE folder_id FROM zdh_folder WHERE folder_id = @ls_key-%param-NewParent INTO @DATA(lv_target).
        IF sy-subrc <> 0 OR lv_target IS INITIAL.
          lv_cycle = abap_true.
        ENDIF.
      ENDIF.
      IF lv_cycle = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-folder.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '043' ) ) TO reported-folder.
      ELSE.
        APPEND VALUE #( %tky = ls_key-%tky ParentId = ls_key-%param-NewParent ) TO lt_update.
      ENDIF.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
      ENTITY Folder UPDATE FIELDS ( ParentId ) WITH lt_update.

    READ ENTITIES OF zr_dh_folder IN LOCAL MODE
      ENTITY Folder ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD new_cabinet.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(lv_id) = apply_plan( zcl_dh_cab_open=>plan_cabinet( iv_tpl  = ls_key-%param-TplId
                                                                   iv_name = CONV #( ls_key-%param-Name ) ) ).
          APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_id ) TO result.
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
          APPEND VALUE #( %cid = ls_key-%cid %msg = lx ) TO reported-folder.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD open_child.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(lv_id) = apply_plan( zcl_dh_cab_open=>plan_child( iv_parent = ls_key-%param-ParentId
                                                                 iv_meta   = CONV #( ls_key-%param-Meta )
                                                                 iv_name   = CONV #( ls_key-%param-Name ) ) ).
          APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_id ) TO result.
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
          APPEND VALUE #( %cid = ls_key-%cid %msg = lx ) TO reported-folder.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD apply_plan.
    DATA(lv_lang) = zcl_dh_language=>get_user_language( ).
    MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
      ENTITY Folder
        CREATE FIELDS ( ParentId TplId OrgId Code LvlSeq Meta )
        WITH VALUE #( ( %cid = 'NEW' ParentId = is_plan-parent_id TplId = is_plan-tpl_id OrgId = is_plan-org_id
                        Code = is_plan-name LvlSeq = is_plan-lvl_seq Meta = is_plan-meta ) )
        CREATE BY \_FolderTx FIELDS ( Lang Text )
        WITH VALUE #( ( %cid_ref = 'NEW'
                        %target  = VALUE #( ( %cid = 'NEWTX' Lang = lv_lang Text = is_plan-name ) ) ) )
      MAPPED DATA(ls_mapped).
    rv = VALUE #( ls_mapped-folder[ 1 ]-FolderId OPTIONAL ).
    " Otomatik alt klasörler (M7c AUTO_SUB) son düzeyden sonraki serbest düzeyde açılır.
    LOOP AT is_plan-subs INTO DATA(lv_sub).
      apply_plan( VALUE #( parent_id = rv tpl_id = is_plan-tpl_id org_id = is_plan-org_id
                           lvl_seq = is_plan-sub_seq name = lv_sub meta = is_plan-meta ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD grant_folder.
    " Paylaş / erişim ver: A izni; kişi (U) ya da rol (R) kuralı, süresiz, alt klasörlere iner.
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_folder) = CONV zdh_uuid( ls_key-%param-FolderId ).
      IF zcl_dh_cab_auth=>allowed( iv_folder = lv_folder iv_code = 'A' ) = abap_false.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-folder.
        CONTINUE.
      ENDIF.
      DATA(lv_kind) = CONV zdh_principal_kind( to_upper( ls_key-%param-PrincipalKind ) ).
      DATA(lv_principal) = CONV zdh_principal( to_upper( condense( ls_key-%param-Principal ) ) ).
      DATA(lv_effect) = CONV zdh_acl_effect( COND #( WHEN ls_key-%param-Effect = 'D' THEN 'D' ELSE 'A' ) ).
      SELECT SINGLE @abap_true FROM zdh_folder_acl
        WHERE folder_id = @lv_folder AND principal_kind = @lv_kind AND principal = @lv_principal
          AND effect = @lv_effect
        INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
          ENTITY Folder
            CREATE BY \_FolderAcl FIELDS ( PrincipalKind Principal Effect Inherit )
            WITH VALUE #( ( FolderId = lv_folder
                            %target  = VALUE #( ( %cid = 'ACL' PrincipalKind = lv_kind Principal = lv_principal
                                                  Effect = lv_effect Inherit = abap_true ) ) ) ).
      ENDIF.
      CLEAR lv_exists.
      APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_folder ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD revoke_folder.
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_folder) = CONV zdh_uuid( ls_key-%param-FolderId ).
      IF zcl_dh_cab_auth=>allowed( iv_folder = lv_folder iv_code = 'A' ) = abap_false.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-folder.
        CONTINUE.
      ENDIF.
      MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
        ENTITY FolderAcl DELETE FROM VALUE #( ( FolderId      = lv_folder
                                                PrincipalKind = to_upper( ls_key-%param-PrincipalKind )
                                                Principal     = to_upper( condense( ls_key-%param-Principal ) )
                                                Effect        = COND #( WHEN ls_key-%param-Effect = 'D' THEN 'D' ELSE 'A' ) ) ).
      APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_folder ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD remove_folder.
    " X izni; yalnız boş klasör (041).
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_folder) = CONV zdh_uuid( ls_key-%param-FolderId ).
      IF zcl_dh_cab_auth=>allowed( iv_folder = lv_folder iv_code = 'X' ) = abap_false.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-folder.
        CONTINUE.
      ENDIF.
      " Kabinet kökünü yalnız yönetici siler (kökü de yalnız o açar; CAB rol satırları kökün kimliğini taşır).
      SELECT SINGLE parent_id FROM zdh_folder WHERE folder_id = @lv_folder INTO @DATA(lv_parent).
      IF lv_parent IS INITIAL AND zcl_dh_auth=>get( )->is_admin( ) = abap_false.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-folder.
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM zdh_folder_doc WHERE folder_id = @lv_folder INTO @DATA(lv_has_doc).
      SELECT SINGLE @abap_true FROM zdh_folder WHERE parent_id = @lv_folder INTO @DATA(lv_has_child).
      IF lv_has_doc = abap_true OR lv_has_child = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '041' ) ) TO reported-folder.
      ELSE.
        " Takip satırları silinmez: etkileşim aşamasında veritabanına yazılmaz; silinmiş klasörün takibi
        " bildirim üretmez (M7d son inceleme).
        MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
          ENTITY Folder DELETE FROM VALUE #( ( FolderId = lv_folder ) ).
        APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_folder ) TO result.
      ENDIF.
      CLEAR: lv_has_doc, lv_has_child, lv_parent.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_inherit.
    " A izni; Inherit = false ise üst klasör kuralları bu klasöre inmez (NO_INHERIT).
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_folder) = CONV zdh_uuid( ls_key-%param-FolderId ).
      IF zcl_dh_cab_auth=>allowed( iv_folder = lv_folder iv_code = 'A' ) = abap_false.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-folder.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-folder.
        CONTINUE.
      ENDIF.
      MODIFY ENTITIES OF zr_dh_folder IN LOCAL MODE
        ENTITY Folder UPDATE FIELDS ( NoInherit )
        WITH VALUE #( ( FolderId = lv_folder NoInherit = xsdbool( ls_key-%param-Inherit = abap_false ) ) ).
      APPEND VALUE #( %cid = ls_key-%cid %param-FolderId = lv_folder ) TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_folder DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS save_folder
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Folder
                update TYPE REQUEST FOR CHANGE ZR_DH_Folder
                delete TYPE REQUEST FOR DELETE ZR_DH_Folder.
    METHODS save_folderacl
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Folder
                update TYPE REQUEST FOR CHANGE ZR_DH_Folder
                delete TYPE REQUEST FOR DELETE ZR_DH_Folder.
    METHODS save_foldertx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Folder
                update TYPE REQUEST FOR CHANGE ZR_DH_Folder
                delete TYPE REQUEST FOR DELETE ZR_DH_Folder.
ENDCLASS.

CLASS lsc_folder IMPLEMENTATION.

  METHOD save_modified.
    " Unmanaged save: tablolar burada yazılır, ardından türetilmiş tablolar yeniden hesaplanır.
    save_folder( create = create update = update delete = delete ).
    save_folderacl( create = create update = update delete = delete ).
    save_foldertx( create = create update = update delete = delete ).
    zcl_dh_folder_acl_calc=>rebuild( ).
  ENDMETHOD.

  METHOD save_folder.
    DATA lv_fields TYPE string.
    LOOP AT create-folder INTO DATA(ls_new).
      INSERT zdh_folder FROM @( VALUE zdh_folder( folder_id = ls_new-FolderId parent_id = ls_new-ParentId tpl_id = ls_new-TplId org_id = ls_new-OrgId code = ls_new-Code lvl_seq = ls_new-LvlSeq meta = ls_new-Meta no_inherit = ls_new-NoInherit ) ).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-FolderId
                         iv_action   = 'CREATE' iv_detail = |Folder { ls_new-FolderId }| ).
    ENDLOOP.
    LOOP AT update-folder INTO DATA(ls_upd).
      SELECT SINGLE * FROM zdh_folder WHERE folder_id = @ls_upd-FolderId INTO @DATA(ls_row).
      IF ls_upd-%control-ParentId = if_abap_behv=>mk-on.
        ls_row-parent_id = ls_upd-ParentId.
      ENDIF.
      IF ls_upd-%control-TplId = if_abap_behv=>mk-on.
        ls_row-tpl_id = ls_upd-TplId.
      ENDIF.
      IF ls_upd-%control-OrgId = if_abap_behv=>mk-on.
        ls_row-org_id = ls_upd-OrgId.
      ENDIF.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        ls_row-code = ls_upd-Code.
      ENDIF.
      IF ls_upd-%control-LvlSeq = if_abap_behv=>mk-on.
        ls_row-lvl_seq = ls_upd-LvlSeq.
      ENDIF.
      IF ls_upd-%control-Meta = if_abap_behv=>mk-on.
        ls_row-meta = ls_upd-Meta.
      ENDIF.
      IF ls_upd-%control-NoInherit = if_abap_behv=>mk-on.
        ls_row-no_inherit = ls_upd-NoInherit.
      ENDIF.
      UPDATE zdh_folder FROM @ls_row.
      CLEAR lv_fields.
      IF ls_upd-%control-ParentId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ParentId`.
      ENDIF.
      IF ls_upd-%control-TplId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` TplId`.
      ENDIF.
      IF ls_upd-%control-OrgId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` OrgId`.
      ENDIF.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      IF ls_upd-%control-LvlSeq = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LvlSeq`.
      ENDIF.
      IF ls_upd-%control-Meta = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Meta`.
      ENDIF.
      IF ls_upd-%control-NoInherit = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` NoInherit`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-FolderId
                         iv_action   = 'UPDATE' iv_detail = |Folder { ls_upd-FolderId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-folder INTO DATA(ls_del).
      DELETE FROM zdh_folder WHERE folder_id = @ls_del-FolderId.
      DELETE FROM zdh_folder_acl WHERE folder_id = @ls_del-FolderId.
      DELETE FROM zdh_foldert WHERE folder_id = @ls_del-FolderId.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-FolderId
                         iv_action   = 'DELETE' iv_detail = |Folder { ls_del-FolderId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD save_folderacl.
    DATA lv_fields TYPE string.
    LOOP AT create-folderacl INTO DATA(ls_new).
      INSERT zdh_folder_acl FROM @( VALUE zdh_folder_acl( folder_id = ls_new-FolderId principal_kind = ls_new-PrincipalKind principal = ls_new-Principal effect = ls_new-Effect inherit = ls_new-Inherit ) ).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-FolderId
                         iv_action   = 'CREATE' iv_detail = |FolderAcl { ls_new-FolderId }/{ ls_new-PrincipalKind }/{ ls_new-Principal }/{ ls_new-Effect }| ).
    ENDLOOP.
    LOOP AT update-folderacl INTO DATA(ls_upd).
      SELECT SINGLE * FROM zdh_folder_acl WHERE folder_id = @ls_upd-FolderId AND principal_kind = @ls_upd-PrincipalKind AND principal = @ls_upd-Principal AND effect = @ls_upd-Effect INTO @DATA(ls_row).
      IF ls_upd-%control-Inherit = if_abap_behv=>mk-on.
        ls_row-inherit = ls_upd-Inherit.
      ENDIF.
      UPDATE zdh_folder_acl FROM @ls_row.
      CLEAR lv_fields.
      IF ls_upd-%control-Inherit = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Inherit`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-FolderId
                         iv_action   = 'UPDATE' iv_detail = |FolderAcl { ls_upd-FolderId }/{ ls_upd-PrincipalKind }/{ ls_upd-Principal }/{ ls_upd-Effect }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-folderacl INTO DATA(ls_del).
      DELETE FROM zdh_folder_acl WHERE folder_id = @ls_del-FolderId AND principal_kind = @ls_del-PrincipalKind AND principal = @ls_del-Principal AND effect = @ls_del-Effect.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-FolderId
                         iv_action   = 'DELETE' iv_detail = |FolderAcl { ls_del-FolderId }/{ ls_del-PrincipalKind }/{ ls_del-Principal }/{ ls_del-Effect }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD save_foldertx.
    DATA lv_fields TYPE string.
    LOOP AT create-foldertx INTO DATA(ls_new).
      INSERT zdh_foldert FROM @( VALUE zdh_foldert( folder_id = ls_new-FolderId lang = ls_new-Lang text = ls_new-Text ) ).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-FolderId
                         iv_action   = 'CREATE' iv_detail = |FolderTx { ls_new-FolderId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-foldertx INTO DATA(ls_upd).
      SELECT SINGLE * FROM zdh_foldert WHERE folder_id = @ls_upd-FolderId AND lang = @ls_upd-Lang INTO @DATA(ls_row).
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        ls_row-text = ls_upd-Text.
      ENDIF.
      UPDATE zdh_foldert FROM @ls_row.
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-FolderId
                         iv_action   = 'UPDATE' iv_detail = |FolderTx { ls_upd-FolderId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-foldertx INTO DATA(ls_del).
      DELETE FROM zdh_foldert WHERE folder_id = @ls_del-FolderId AND lang = @ls_del-Lang.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-FolderId
                         iv_action   = 'DELETE' iv_detail = |FolderTx { ls_del-FolderId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
