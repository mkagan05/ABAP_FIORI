*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_doctype DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR DocType RESULT result.
    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocType~validateRepo.
    METHODS suggest_fields FOR READ
      IMPORTING keys FOR FUNCTION DocType~suggestFields RESULT result.
    METHODS fill_from_sap FOR READ
      IMPORTING keys FOR FUNCTION DocType~fillFromSap RESULT result.
    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE DocType.
ENDCLASS.

CLASS lhc_doctype IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-doctype.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD suggest_fields.
    " "SAP'den alan öner" (M7c Ruling 4): SAP tablosunun tanımlı olmayan alanlarından en çok üç öneri.
    " İşlevler genel yetki denetiminden geçmez: yönetici olmayana öneri (DDIC alan adları) dönmez.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_false.
      RETURN.
    ENDIF.
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_obj) = to_upper( condense( CONV string( ls_key-%param-SapObj ) ) ).
      DATA(lv_type) = to_upper( condense( CONV string( ls_key-%param-Doctype ) ) ).
      SELECT fieldname FROM zdh_dtfld WHERE doctype = @lv_type INTO TABLE @DATA(lt_existing).
      DATA(lt_names) = VALUE string_table( FOR f IN lt_existing ( CONV string( f-fieldname ) ) ).
      LOOP AT zcl_dh_dtype_suggest=>for_object( iv_obj = lv_obj it_existing = lt_names ) INTO DATA(ls_sug).
        APPEND VALUE #( %cid = ls_key-%cid %param = VALUE #( Fieldname = ls_sug-fieldname Ftype = ls_sug-ftype
                                                             Flen = ls_sug-flen SapSrc = ls_sug-sap_src ) ) TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD fill_from_sap.
    " "SAP'den doldur" (M7d Ruling 13): herkese açık (authorization : none); okuma ZCL_DH_SAP_FILL'de S_TABU_NAM ile.
    LOOP AT keys INTO DATA(ls_key).
      LOOP AT zcl_dh_sap_fill=>fill( iv_doctype = ls_key-%param-Doctype iv_key = ls_key-%param-ObjKey ) INTO DATA(ls_val).
        APPEND VALUE #( %cid = ls_key-%cid %param = VALUE #( Fieldname = ls_val-fieldname ValueC = ls_val-value_c ) )
          TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_repo.
    READ ENTITIES OF zr_dh_doctype IN LOCAL MODE
      ENTITY DocType FIELDS ( RepoId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_types).
    LOOP AT lt_types INTO DATA(ls_type).
      SELECT SINGLE @abap_true FROM zdh_repo WHERE repo_id = @ls_type-RepoId INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        APPEND VALUE #( %tky = ls_type-%tky ) TO failed-doctype.
        APPEND VALUE #( %tky            = ls_type-%tky
                        %msg            = zcx_dh=>create( iv_msgno = '020' iv_v1 = ls_type-Doctype )
                        %element-RepoId = if_abap_behv=>mk-on ) TO reported-doctype.
      ENDIF.
      CLEAR lv_exists.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_delete.
    " Başka kayıtların gösterdiği ana veri silinmez (177): silinirse o kayıtlar boşa düşer.
    DATA lv_used TYPE abap_bool.
    LOOP AT keys INTO DATA(ls_key) WHERE %is_draft = if_abap_behv=>mk-off.
      lv_used = abap_false.
      SELECT SINGLE doctype FROM zdh_doc WHERE doctype = @ls_key-Doctype INTO @DATA(lv_1).
      IF sy-subrc = 0 AND lv_1 IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
      IF lv_used = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-doctype.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '177' ) ) TO reported-doctype.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lhc_doctypefield DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS validate_vlist FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocTypeField~validateVlist.
ENDCLASS.

CLASS lhc_doctypefield IMPLEMENTATION.
  METHOD validate_vlist.
    READ ENTITIES OF zr_dh_doctype IN LOCAL MODE
      ENTITY DocTypeField FIELDS ( Vlist ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_fields).
    LOOP AT lt_fields INTO DATA(ls_field) WHERE Vlist IS NOT INITIAL.
      SELECT SINGLE @abap_true FROM zdh_vlist WHERE vlist = @ls_field-Vlist INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        APPEND VALUE #( %tky = ls_field-%tky ) TO failed-doctypefield.
        APPEND VALUE #( %tky           = ls_field-%tky
                        %msg           = zcx_dh=>create( iv_msgno = '044' iv_v1 = ls_field-Vlist )
                        %element-Vlist = if_abap_behv=>mk-on ) TO reported-doctypefield.
      ENDIF.
      CLEAR lv_exists.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.

CLASS lsc_doctype DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_doctype
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_DocType
                update TYPE REQUEST FOR CHANGE ZR_DH_DocType
                delete TYPE REQUEST FOR DELETE ZR_DH_DocType.
    METHODS audit_doctypefield
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_DocType
                update TYPE REQUEST FOR CHANGE ZR_DH_DocType
                delete TYPE REQUEST FOR DELETE ZR_DH_DocType.
    METHODS audit_doctypedupkey
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_DocType
                update TYPE REQUEST FOR CHANGE ZR_DH_DocType
                delete TYPE REQUEST FOR DELETE ZR_DH_DocType.
    METHODS audit_doctypetx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_DocType
                update TYPE REQUEST FOR CHANGE ZR_DH_DocType
                delete TYPE REQUEST FOR DELETE ZR_DH_DocType.
    METHODS audit_doctypefieldtx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_DocType
                update TYPE REQUEST FOR CHANGE ZR_DH_DocType
                delete TYPE REQUEST FOR DELETE ZR_DH_DocType.
ENDCLASS.

CLASS lsc_doctype IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_doctype( create = create update = update delete = delete ).
    audit_doctypefield( create = create update = update delete = delete ).
    audit_doctypedupkey( create = create update = update delete = delete ).
    audit_doctypetx( create = create update = update delete = delete ).
    audit_doctypefieldtx( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_doctype.
    DATA lv_fields TYPE string.
    LOOP AT create-doctype INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |DocType { ls_new-Doctype }| ).
    ENDLOOP.
    LOOP AT update-doctype INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-RepoId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` RepoId`.
      ENDIF.
      IF ls_upd-%control-RetentionMonths = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` RetentionMonths`.
      ENDIF.
      IF ls_upd-%control-Kvkk = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Kvkk`.
      ENDIF.
      IF ls_upd-%control-ConfDefault = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ConfDefault`.
      ENDIF.
      IF ls_upd-%control-VersionMode = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` VersionMode`.
      ENDIF.
      IF ls_upd-%control-Active = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Active`.
      ENDIF.
      IF ls_upd-%control-RetAction = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` RetAction`.
      ENDIF.
      IF ls_upd-%control-WfId = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` WfId`.
      ENDIF.
      IF ls_upd-%control-WfStart = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` WfStart`.
      ENDIF.
      IF ls_upd-%control-SapObj = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SapObj`.
      ENDIF.
      IF ls_upd-%control-SapObjText = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SapObjText`.
      ENDIF.
      IF ls_upd-%control-RetStart = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` RetStart`.
      ENDIF.
      IF ls_upd-%control-LegalBasis = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` LegalBasis`.
      ENDIF.
      IF ls_upd-%control-HoldAllowed = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` HoldAllowed`.
      ENDIF.
      IF ls_upd-%control-Formats = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Formats`.
      ENDIF.
      IF ls_upd-%control-MaxMb = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` MaxMb`.
      ENDIF.
      IF ls_upd-%control-MaxVersions = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` MaxVersions`.
      ENDIF.
      IF ls_upd-%control-MuteAssign = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` MuteAssign`.
      ENDIF.
      IF ls_upd-%control-MuteSla = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` MuteSla`.
      ENDIF.
      IF ls_upd-%control-NotifRet90 = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` NotifRet90`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |DocType { ls_upd-Doctype }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-doctype INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |DocType { ls_del-Doctype }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_doctypefield.
    DATA lv_fields TYPE string.
    LOOP AT create-doctypefield INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |DocTypeField { ls_new-Doctype }/{ ls_new-Fieldname }| ).
    ENDLOOP.
    LOOP AT update-doctypefield INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Ftype = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Ftype`.
      ENDIF.
      IF ls_upd-%control-Flen = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Flen`.
      ENDIF.
      IF ls_upd-%control-Required = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Required`.
      ENDIF.
      IF ls_upd-%control-Searchable = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Searchable`.
      ENDIF.
      IF ls_upd-%control-Facet = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Facet`.
      ENDIF.
      IF ls_upd-%control-Vlist = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Vlist`.
      ENDIF.
      IF ls_upd-%control-Seq = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Seq`.
      ENDIF.
      IF ls_upd-%control-SapSrc = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` SapSrc`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |DocTypeField { ls_upd-Doctype }/{ ls_upd-Fieldname }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-doctypefield INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |DocTypeField { ls_del-Doctype }/{ ls_del-Fieldname }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_doctypedupkey.
    DATA lv_fields TYPE string.
    LOOP AT create-doctypedupkey INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |DocTypeDupKey { ls_new-Doctype }/{ ls_new-Fieldname }| ).
    ENDLOOP.
    LOOP AT update-doctypedupkey INTO DATA(ls_upd).
      CLEAR lv_fields.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |DocTypeDupKey { ls_upd-Doctype }/{ ls_upd-Fieldname }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-doctypedupkey INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |DocTypeDupKey { ls_del-Doctype }/{ ls_del-Fieldname }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_doctypetx.
    DATA lv_fields TYPE string.
    LOOP AT create-doctypetx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |DocTypeTx { ls_new-Doctype }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-doctypetx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |DocTypeTx { ls_upd-Doctype }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-doctypetx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |DocTypeTx { ls_del-Doctype }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_doctypefieldtx.
    DATA lv_fields TYPE string.
    LOOP AT create-doctypefieldtx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |DocTypeFieldTx { ls_new-Doctype }/{ ls_new-Fieldname }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-doctypefieldtx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |DocTypeFieldTx { ls_upd-Doctype }/{ ls_upd-Fieldname }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-doctypefieldtx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |DocTypeFieldTx { ls_del-Doctype }/{ ls_del-Fieldname }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
