*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_cabinettpl DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR CabinetTpl RESULT result.
    TYPES ty_read TYPE STRUCTURE FOR READ IMPORT zr_dh_cabinettpl\\CabinetTpl.
    METHODS levels
      IMPORTING is_key    TYPE ty_read
      RETURNING VALUE(rt) TYPE zcl_dh_cab_tpl=>tt_level.
    METHODS validate FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~validate RESULT result.
    METHODS publish FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~publish RESULT result.
    METHODS copy FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~copy.
ENDCLASS.

CLASS lhc_cabinettpl IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-cabinettpl.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-validate = lv_auth.
    result-%action-publish = lv_auth.
    result-%action-copy = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD levels.
    " Taslak ya da etkin düzeyler (%tky taslak bayrağını taşır): doğrulama kaydedilmemiş değişikliği de görür.
    READ ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
      ENTITY CabinetTpl BY \_CabinetLevel ALL FIELDS WITH VALUE #( ( %tky = is_key-%tky ) ) RESULT DATA(lt_lvl).
    SORT lt_lvl BY Seq.
    rt = VALUE #( FOR l IN lt_lvl ( seq = l-Seq name = condense( CONV string( l-LvlName ) )
                                    pattern = condense( CONV string( l-NamePattern ) ) meta = l-Meta
                                    auto_sub = l-AutoSub ) ).
  ENDMETHOD.

  METHOD validate.
    LOOP AT keys INTO DATA(ls_key).
      LOOP AT zcl_dh_cab_tpl=>check( levels( VALUE #( %tky = ls_key-%tky ) ) ) INTO DATA(ls_issue).
        APPEND VALUE #( %tky = ls_key-%tky %param = VALUE #( IssueLevel = ls_issue-level
                                                             Message = zcl_dh_cab_tpl=>text( ls_issue ) ) ) TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD publish.
    " Yayınla (M7c Ruling 6): sorun yoksa yayın zamanı ve kişisi yazılır; klasör açılışı M7d'de bu kurala göre.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_cabinettpl\\CabinetTpl.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      DATA(lt_issues) = zcl_dh_cab_tpl=>check( levels( VALUE #( %tky = ls_key-%tky ) ) ).
      IF lt_issues IS NOT INITIAL.
        DATA(ls_first) = lt_issues[ 1 ].
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-cabinettpl.
        APPEND VALUE #( %tky = ls_key-%tky
                        %msg = zcx_dh=>create( iv_msgno = ls_first-msgno iv_v1 = ls_first-v1
                                               iv_v2 = |{ ls_first-level }| ) ) TO reported-cabinettpl.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky = ls_key-%tky PublishedAt = lv_now PublishedBy = sy-uname ) TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
      ENTITY CabinetTpl UPDATE FIELDS ( PublishedAt PublishedBy ) WITH lt_update.
    READ ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
      ENTITY CabinetTpl ALL FIELDS WITH CORRESPONDING #( lt_update ) RESULT DATA(lt_res).
    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
    LOOP AT lt_update INTO DATA(ls_done).
      APPEND VALUE #( %tky = ls_done-%tky %msg = zcx_dh=>create( iv_msgno = '165' iv_severity = if_abap_behv_message=>severity-success ) )
        TO reported-cabinettpl.
    ENDLOOP.
  ENDMETHOD.

  METHOD copy.
    " Kopya: kod <kod>_K, metinler "(kopya)" ekiyle, düzeyler aynen; yayın bilgisi taşınmaz.
    LOOP AT keys INTO DATA(ls_key).
      READ ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
        ENTITY CabinetTpl ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_tpl)
        ENTITY CabinetTpl BY \_CabinetLevel ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_lvl)
        ENTITY CabinetTpl BY \_CabinetTplTx ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_tx).
      IF lt_tpl IS INITIAL.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-cabinettpl.
        CONTINUE.
      ENDIF.
      DATA(lv_draft) = ls_key-%param-%is_draft.
      DATA(lv_base) = condense( CONV string( lt_tpl[ 1 ]-Code ) ).
      DATA(lv_code) = |{ substring( val = lv_base len = nmin( val1 = 18 val2 = strlen( lv_base ) ) ) }_K|.
      MODIFY ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
        ENTITY CabinetTpl CREATE FIELDS ( Code ) WITH VALUE #( ( %cid = ls_key-%cid %is_draft = lv_draft Code = lv_code ) )
        ENTITY CabinetTpl CREATE BY \_CabinetLevel
          FIELDS ( Seq LvlName NamePattern Doctypes Meta OpenMode Src Inherit DynAuth SapMatch AutoSub )
          WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR l IN lt_lvl INDEX INTO i
                               ( %cid = |L{ i }| %is_draft = lv_draft Seq = l-Seq LvlName = l-LvlName
                                 NamePattern = l-NamePattern Doctypes = l-Doctypes Meta = l-Meta OpenMode = l-OpenMode
                                 Src = l-Src Inherit = l-Inherit DynAuth = l-DynAuth SapMatch = l-SapMatch
                                 AutoSub = l-AutoSub ) ) ) )
        ENTITY CabinetTpl CREATE BY \_CabinetTplTx FIELDS ( Lang Text Descr )
          WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR t IN lt_tx INDEX INTO j
                               ( %cid = |T{ j }| %is_draft = lv_draft Lang = t-Lang
                                 Text = |{ condense( CONV string( t-Text ) ) } (kopya)| Descr = t-Descr ) ) ) )
        MAPPED DATA(ls_mapped)
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported).
      APPEND LINES OF ls_mapped-cabinettpl TO mapped-cabinettpl.
      APPEND LINES OF ls_failed-cabinettpl TO failed-cabinettpl.
      APPEND LINES OF ls_reported-cabinettpl TO reported-cabinettpl.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_cabinettpl DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_cabinettpl
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
    METHODS audit_cabinetlevel
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
    METHODS audit_cabinettpltx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                update TYPE REQUEST FOR CHANGE ZR_DH_CabinetTpl
                delete TYPE REQUEST FOR DELETE ZR_DH_CabinetTpl.
ENDCLASS.

CLASS lsc_cabinettpl IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_cabinettpl( create = create update = update delete = delete ).
    audit_cabinetlevel( create = create update = update delete = delete ).
    audit_cabinettpltx( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_cabinettpl.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinettpl INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetTpl { ls_new-TplId }| ).
    ENDLOOP.
    LOOP AT update-cabinettpl INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      IF ls_upd-%control-PublishedAt = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` PublishedAt`.
      ENDIF.
      IF ls_upd-%control-PublishedBy = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` PublishedBy`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetTpl { ls_upd-TplId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinettpl INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetTpl { ls_del-TplId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_cabinetlevel.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinetlevel INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetLevel { ls_new-TplId }/{ ls_new-Seq }| ).
    ENDLOOP.
    LOOP AT update-cabinetlevel INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-NamePattern = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` NamePattern`.
      ENDIF.
      IF ls_upd-%control-Doctypes = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Doctypes`.
      ENDIF.
      IF ls_upd-%control-LvlName = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LvlName`.
      ENDIF.
      IF ls_upd-%control-Meta = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Meta`.
      ENDIF.
      IF ls_upd-%control-OpenMode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` OpenMode`.
      ENDIF.
      IF ls_upd-%control-Src = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Src`.
      ENDIF.
      IF ls_upd-%control-Inherit = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Inherit`.
      ENDIF.
      IF ls_upd-%control-DynAuth = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` DynAuth`.
      ENDIF.
      IF ls_upd-%control-SapMatch = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SapMatch`.
      ENDIF.
      IF ls_upd-%control-AutoSub = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` AutoSub`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetLevel { ls_upd-TplId }/{ ls_upd-Seq }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinetlevel INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetLevel { ls_del-TplId }/{ ls_del-Seq }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_cabinettpltx.
    DATA lv_fields TYPE string.
    LOOP AT create-cabinettpltx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-TplId
                         iv_action   = 'CREATE' iv_detail = |CabinetTplTx { ls_new-TplId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-cabinettpltx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      IF ls_upd-%control-Descr = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Descr`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-TplId
                         iv_action   = 'UPDATE' iv_detail = |CabinetTplTx { ls_upd-TplId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-cabinettpltx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-TplId
                         iv_action   = 'DELETE' iv_detail = |CabinetTplTx { ls_del-TplId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
