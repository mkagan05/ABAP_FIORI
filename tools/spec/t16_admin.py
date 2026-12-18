"""Görev 16: klasör ve yönetim iş nesneleri, salt okunur günlükler, OData V4 servisi."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import ddls_xml, dcls_xml, raw, clas_xml, _wrap, _aff_meta  # noqa: E402
from rap.gen import Ent, Bo, build  # noqa: E402

A, D = "admin", "doc"


def _fail(entity, msg, extra=""):
    return (f"APPEND VALUE #( %tky = {entity}-%tky ) TO failed-{{a}}.\n"
            f"          APPEND VALUE #( %tky = {entity}-%tky %msg = {msg}{extra} ) TO reported-{{a}}.")



FOLDER_CAB_DEFS = """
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
      RETURNING VALUE(rv) TYPE zdh_uuid."""

FOLDER_CAB_IMPLS = r"""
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
"""

# ---------------------------------------------------------------- Folder (doc)
FOLDER = Bo(
    folder=D, pool="ZBP_R_DH_FOLDER", unmanaged=True,
    # Klasör ve erişim kuralları yalnız yöneticiye; diğer ekranlar ZI_DH_FolderText/FolderUsage okur.
    dcl="( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )", child_dcl=True,
    root_ops="create; update; delete ( precheck );",
    after_save="    zcl_dh_folder_acl_calc=>rebuild( ).",
    auth_actions=["move"],
    root=Ent("Folder", "Folder", "zdh_folder",
             [("folder_id", "FolderId"), ("parent_id", "ParentId"), ("tpl_id", "TplId"),
              ("org_id", "OrgId"), ("code", "Code"), ("lvl_seq", "LvlSeq"), ("meta", "Meta"),
              ("no_inherit", "NoInherit")],
             ["folder_id"], "Folder", uuid_key="folder_id", readonly_update=["ParentId"],
             extra_bdef="  action move parameter ZA_DH_MoveFolder result [1] $self;\n"
                        # M7d: kabinet ekranı eylemleri; izin (V/C/U/A/X) ZCL_DH_CAB_AUTH ile içeride denetlenir.
                        "  static action ( authorization : none ) newCabinet parameter ZA_DH_NewCabinet result [1] ZA_DH_FolderRef;\n"
                        "  static action ( authorization : none ) openChild parameter ZA_DH_OpenChild result [1] ZA_DH_FolderRef;\n"
                        "  static action ( authorization : none ) grantFolder parameter ZA_DH_FolderGrant result [1] ZA_DH_FolderRef;\n"
                        "  static action ( authorization : none ) revokeFolder parameter ZA_DH_FolderGrant result [1] ZA_DH_FolderRef;\n"
                        "  static action ( authorization : none ) removeFolder parameter ZA_DH_FolderRef result [1] ZA_DH_FolderRef;\n"
                        "  static action ( authorization : none ) setInherit parameter ZA_DH_FolderInherit result [1] ZA_DH_FolderRef;"),
    children=[
        Ent("FolderAcl", "FolderAcl", "zdh_folder_acl",
            [("folder_id", "FolderId"), ("principal_kind", "PrincipalKind"), ("principal", "Principal"),
             ("effect", "Effect"), ("inherit", "Inherit")],
            ["folder_id", "principal_kind", "principal", "effect"], "Folder access rule"),
        Ent("FolderTx", "FolderTx", "zdh_foldert",
            [("folder_id", "FolderId"), ("lang", "Lang"), ("text", "Text")],
            ["folder_id", "lang"], "Folder text"),
    ],
    proj_extra="  use action move;\n  use action newCabinet;\n  use action openChild;\n  use action grantFolder;\n"
               "  use action revokeFolder;\n  use action removeFolder;\n  use action setInherit;",
    handler_defs="""    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE Folder.
    METHODS move FOR MODIFY
      IMPORTING keys FOR ACTION Folder~move RESULT result.""" + FOLDER_CAB_DEFS,
    handler_impls="""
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
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_folder\\\\Folder.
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
""" + FOLDER_CAB_IMPLS)

# ---------------------------------------------------------------- DocType
DOCTYPE = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_DOCTYPE",
    root=Ent("DocType", "DocType", "zdh_dtype",
             [("doctype", "Doctype"), ("repo_id", "RepoId"), ("retention_months", "RetentionMonths"),
              ("kvkk", "Kvkk"), ("conf_default", "ConfDefault"), ("version_mode", "VersionMode"),
              ("active", "Active"), ("ret_action", "RetAction"), ("wf_id", "WfId"), ("wf_start", "WfStart"),
              ("sap_obj", "SapObj"), ("sap_obj_text", "SapObjText"), ("ret_start", "RetStart"),
              ("legal_basis", "LegalBasis"), ("hold_allowed", "HoldAllowed"), ("formats", "Formats"), ("max_mb", "MaxMb"),
              ("max_versions", "MaxVersions"), ("mute_assign", "MuteAssign"), ("mute_sla", "MuteSla"),
              ("notif_ret90", "NotifRet90")],
             ["doctype"], "Document type", title="Doctype",
             value_helps={"RepoId": ("ZC_DH_Repo", "RepoId")},
             extra_bdef="  validation validateRepo on save { create; update; field RepoId; }\n"
                        "  static function suggestFields parameter ZA_DH_SapObj result [0..*] ZA_DH_FieldSug;\n"
                        "  static function fillFromSap parameter ZA_DH_SapFill result [0..*] ZA_DH_IndexValue;"),
    children=[
        Ent("DocTypeField", "DocTypeField", "zdh_dtfld",
            [("doctype", "Doctype"), ("fieldname", "Fieldname"), ("ftype", "Ftype"), ("flen", "Flen"),
             ("required", "Required"), ("searchable", "Searchable"), ("facet", "Facet"),
             ("vlist", "Vlist"), ("seq", "Seq"), ("sap_src", "SapSrc")],
            ["doctype", "fieldname"], "Index field", title="Fieldname",
            value_helps={"Vlist": ("ZC_DH_ValueList", "Vlist")},
            extra_bdef="  validation validateVlist on save { create; update; field Vlist; }"),
        Ent("DocTypeDupKey", "DocTypeDupKey", "zdh_dupkey",
            [("doctype", "Doctype"), ("fieldname", "Fieldname")],
            ["doctype", "fieldname"], "Duplicate key field", ops="delete;"),
        Ent("DocTypeTx", "DocTypeTx", "zdh_dtypet",
            [("doctype", "Doctype"), ("lang", "Lang"), ("text", "Text")],
            ["doctype", "lang"], "Document type text"),
        Ent("DocTypeFieldTx", "DocTypeFieldTx", "zdh_dtfldt",
            [("doctype", "Doctype"), ("fieldname", "Fieldname"), ("lang", "Lang"), ("text", "Text")],
            ["doctype", "fieldname", "lang"], "Index field text"),
    ],
    proj_extra="  use function suggestFields;\n  use function fillFromSap;",
    handler_defs="""    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocType~validateRepo.
    METHODS suggest_fields FOR READ
      IMPORTING keys FOR FUNCTION DocType~suggestFields RESULT result.
    METHODS fill_from_sap FOR READ
      IMPORTING keys FOR FUNCTION DocType~fillFromSap RESULT result.""",
    handler_impls="""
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
""",
    child_handlers="""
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
""")

# ---------------------------------------------------------------- Cabinet template
CABINET = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_CABINETTPL",
    root=Ent("CabinetTpl", "CabinetTpl", "zdh_cab_tpl",
             [("tpl_id", "TplId"), ("code", "Code"), ("published_at", "PublishedAt"), ("published_by", "PublishedBy")],
             ["tpl_id"], "Cabinet template", uuid_key="tpl_id", title="Code",
             readonly=["PublishedAt", "PublishedBy"],
             assocs=[("association [0..1] to ZI_DH_CabTplFolders as _Folders on _Folders.TplId = $projection.TplId",
                      "_Folders")],
             proj_extra_fields=["_Folders.FolderCount as FolderCount"],
             extra_bdef="  action validate result [0..*] ZA_DH_TplIssue;\n"
                        "  action publish result [1] $self;\n"
                        "  factory action copy [1];"),
    children=[Ent("CabinetLevel", "CabinetLevel", "zdh_cab_lvl",
                  [("tpl_id", "TplId"), ("seq", "Seq"), ("name_pattern", "NamePattern"), ("doctypes", "Doctypes"),
                   ("lvl_name", "LvlName"), ("meta", "Meta"), ("open_mode", "OpenMode"), ("src", "Src"),
                   ("inherit", "Inherit"), ("dyn_auth", "DynAuth"), ("sap_match", "SapMatch"), ("auto_sub", "AutoSub")],
                  ["tpl_id", "seq"], "Cabinet level"),
              Ent("CabinetTplTx", "CabinetTplTx", "zdh_cab_tplt",
                  [("tpl_id", "TplId"), ("lang", "Lang"), ("text", "Text"), ("descr", "Descr")],
                  ["tpl_id", "lang"], "Cabinet template text")],
    auth_actions=["validate", "publish", "copy"],
    proj_extra="  use action validate;\n  use action publish;\n  use action copy;",
    handler_defs="""    TYPES ty_read TYPE STRUCTURE FOR READ IMPORT zr_dh_cabinettpl\\\\CabinetTpl.
    METHODS levels
      IMPORTING is_key    TYPE ty_read
      RETURNING VALUE(rt) TYPE zcl_dh_cab_tpl=>tt_level.
    METHODS validate FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~validate RESULT result.
    METHODS publish FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~publish RESULT result.
    METHODS copy FOR MODIFY
      IMPORTING keys FOR ACTION CabinetTpl~copy.""",
    handler_impls="""
  METHOD levels.
    " Taslak ya da etkin düzeyler (%tky taslak bayrağını taşır): doğrulama kaydedilmemiş değişikliği de görür.
    READ ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
      ENTITY CabinetTpl BY \\_CabinetLevel ALL FIELDS WITH VALUE #( ( %tky = is_key-%tky ) ) RESULT DATA(lt_lvl).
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
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_cabinettpl\\\\CabinetTpl.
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
        ENTITY CabinetTpl BY \\_CabinetLevel ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_lvl)
        ENTITY CabinetTpl BY \\_CabinetTplTx ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_tx).
      IF lt_tpl IS INITIAL.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-cabinettpl.
        CONTINUE.
      ENDIF.
      DATA(lv_draft) = ls_key-%param-%is_draft.
      DATA(lv_base) = condense( CONV string( lt_tpl[ 1 ]-Code ) ).
      DATA(lv_code) = |{ substring( val = lv_base len = nmin( val1 = 18 val2 = strlen( lv_base ) ) ) }_K|.
      MODIFY ENTITIES OF zr_dh_cabinettpl IN LOCAL MODE
        ENTITY CabinetTpl CREATE FIELDS ( Code ) WITH VALUE #( ( %cid = ls_key-%cid %is_draft = lv_draft Code = lv_code ) )
        ENTITY CabinetTpl CREATE BY \\_CabinetLevel
          FIELDS ( Seq LvlName NamePattern Doctypes Meta OpenMode Src Inherit DynAuth SapMatch AutoSub )
          WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR l IN lt_lvl INDEX INTO i
                               ( %cid = |L{ i }| %is_draft = lv_draft Seq = l-Seq LvlName = l-LvlName
                                 NamePattern = l-NamePattern Doctypes = l-Doctypes Meta = l-Meta OpenMode = l-OpenMode
                                 Src = l-Src Inherit = l-Inherit DynAuth = l-DynAuth SapMatch = l-SapMatch
                                 AutoSub = l-AutoSub ) ) ) )
        ENTITY CabinetTpl CREATE BY \\_CabinetTplTx FIELDS ( Lang Text Descr )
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
""")

# ---------------------------------------------------------------- Org
ORG = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_ORG", unmanaged=True,
    after_save="""    TRY.
        zcl_dh_org_flatten=>rebuild( ).
      CATCH zcx_dh.
        " Döngü kaydetmeden önce validateParent ile engellenir; buraya gelinmez.
        RETURN.
    ENDTRY.""",
    root=Ent("Org", "Org", "zdh_org",
             [("org_id", "OrgId"), ("parent_id", "ParentId"), ("code", "Code"), ("kind", "Kind"),
              ("manager", "Manager"), ("cost_center", "CostCenter"), ("comp_code", "CompCode")],
             ["org_id"], "Organization unit", uuid_key="org_id", title="Code",
             value_helps={"ParentId": ("ZC_DH_Org", "OrgId")},
             extra_bdef="  validation validateParent on save { create; update; field ParentId; }\n"
                        "  static action syncFromOm result [1] ZA_DH_Count;"),
    children=[Ent("OrgTx", "OrgTx", "zdh_orgt",
                  [("org_id", "OrgId"), ("lang", "Lang"), ("text", "Text")], ["org_id", "lang"], "Org unit text")],
    auth_actions=["syncFromOm"],
    proj_extra="  use action syncFromOm;",
    handler_defs="""    METHODS validate_parent FOR VALIDATE ON SAVE
      IMPORTING keys FOR Org~validateParent.
    METHODS sync_from_om FOR MODIFY
      IMPORTING keys FOR ACTION Org~syncFromOm RESULT result.""",
    handler_impls="""
  METHOD sync_from_om.
    " SAP OM eşitlemesi isteğe bağlı kurulur (ZCL_DH_ORG_SYNC, kurulum §16); yoksa 155.
    DATA lv_count TYPE i.
    LOOP AT keys INTO DATA(ls_key).
      cl_abap_typedescr=>describe_by_name( EXPORTING p_name = 'ZCL_DH_ORG_SYNC' EXCEPTIONS type_not_found = 1 OTHERS = 2 ).
      IF sy-subrc <> 0.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-org.
        APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '155' ) ) TO reported-org.
        CONTINUE.
      ENDIF.
      TRY.
          CALL METHOD ('ZCL_DH_ORG_SYNC')=>('RUN') RECEIVING rv = lv_count.
        CATCH cx_sy_dyn_call_error.
          APPEND VALUE #( %cid = ls_key-%cid ) TO failed-org.
          APPEND VALUE #( %cid = ls_key-%cid %msg = zcx_dh=>create( iv_msgno = '155' ) ) TO reported-org.
          CONTINUE.
      ENDTRY.
      APPEND VALUE #( %cid = ls_key-%cid %param-ItemCount = lv_count ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_parent.
    DATA lt_seen TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA lv_cursor TYPE zdh_uuid.

    READ ENTITIES OF zr_dh_org IN LOCAL MODE
      ENTITY Org FIELDS ( ParentId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_orgs).

    LOOP AT lt_orgs INTO DATA(ls_org) WHERE ParentId IS NOT INITIAL.
      CLEAR lt_seen.
      lv_cursor = ls_org-ParentId.
      WHILE lv_cursor IS NOT INITIAL.
        IF lv_cursor = ls_org-OrgId.
          APPEND VALUE #( %tky = ls_org-%tky ) TO failed-org.
          APPEND VALUE #( %tky              = ls_org-%tky
                          %msg              = zcx_dh=>create( iv_msgno = '042' iv_v1 = ls_org-OrgId )
                          %element-ParentId = if_abap_behv=>mk-on ) TO reported-org.
          EXIT.
        ENDIF.
        INSERT lv_cursor INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
        SELECT SINGLE parent_id FROM zdh_org WHERE org_id = @lv_cursor INTO @lv_cursor.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
      ENDWHILE.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- Role
ROLE = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_ROLE",
    root=Ent("Role", "Role", "zdh_role", [("role_id", "RoleId"), ("code", "Code")], ["role_id"], "Role",
             uuid_key="role_id", extra_bdef="  factory action copy [1];"),
    children=[
        Ent("RolePerm", "RolePerm", "zdh_role_perm",
            [("role_id", "RoleId"), ("doctype", "Doctype"), ("action", "Action")],
            ["role_id", "doctype", "action"], "Role permission", ops="delete;",
            value_helps={"Doctype": ("ZC_DH_DocType", "Doctype")}),
        Ent("RoleTx", "RoleTx", "zdh_rolet",
            [("role_id", "RoleId"), ("lang", "Lang"), ("text", "Text"), ("descr", "Descr")], ["role_id", "lang"],
            "Role text"),
        # Uygulama, paylaşım, evrak ve kabinet izinleri (plan M7a Ruling 2, 5).
        Ent("RoleApp", "RoleApp", "zdh_role_app",
            [("role_id", "RoleId"), ("area", "Area"), ("code", "Code"), ("value", "Value")],
            ["role_id", "area", "code"], "Role application permission"),
        # Alan kısıtları (Ruling 6): H gizle, M maskele, R salt okunur.
        Ent("FieldRule", "FieldRule", "zdh_fld_rule",
            [("role_id", "RoleId"), ("doctype", "Doctype"), ("fieldname", "Fieldname"), ("fld_rule", "RuleCode")],
            ["role_id", "doctype", "fieldname"], "Field restriction",
            value_helps={"Doctype": ("ZC_DH_DocType", "Doctype")}),
    ],
    auth_actions=["copy"],
    proj_extra="  use action copy;",
    handler_defs="""    METHODS copy FOR MODIFY
      IMPORTING keys FOR ACTION Role~copy.""",
    handler_impls="""
  METHOD copy.
    " Rolün kopyası: kod <kod>_COPY, izinler, metinler, uygulama izinleri ve alan kuralları birlikte.
    LOOP AT keys INTO DATA(ls_key).
      READ ENTITIES OF zr_dh_role IN LOCAL MODE
        ENTITY Role ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_role)
        ENTITY Role BY \\_RolePerm ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_perm)
        ENTITY Role BY \\_RoleTx ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_tx)
        ENTITY Role BY \\_RoleApp ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_app)
        ENTITY Role BY \\_FieldRule ALL FIELDS WITH VALUE #( ( %tky = ls_key-%tky ) ) RESULT DATA(lt_rule).
      IF lt_role IS INITIAL.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-role.
        CONTINUE.
      ENDIF.
      DATA(lv_draft) = ls_key-%param-%is_draft.
      DATA(lv_code) = |{ substring( val = condense( CONV string( lt_role[ 1 ]-Code ) ) len = nmin( val1 = 15
                         val2 = strlen( condense( CONV string( lt_role[ 1 ]-Code ) ) ) ) ) }_COPY|.
      MODIFY ENTITIES OF zr_dh_role IN LOCAL MODE
        ENTITY Role CREATE FIELDS ( Code ) WITH VALUE #( ( %cid = ls_key-%cid %is_draft = lv_draft Code = lv_code ) )
        ENTITY Role CREATE BY \\_RolePerm FIELDS ( Doctype Action ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR p IN lt_perm INDEX INTO i
                               ( %cid = |P{ i }| %is_draft = lv_draft Doctype = p-Doctype Action = p-Action ) ) ) )
        ENTITY Role CREATE BY \\_RoleTx FIELDS ( Lang Text Descr ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR t IN lt_tx INDEX INTO j
                               ( %cid = |T{ j }| %is_draft = lv_draft Lang = t-Lang Text = t-Text Descr = t-Descr ) ) ) )
        ENTITY Role CREATE BY \\_RoleApp FIELDS ( Area Code Value ) WITH VALUE #( ( %cid_ref = ls_key-%cid %is_draft = lv_draft
            %target = VALUE #( FOR a IN lt_app INDEX INTO k
                               ( %cid = |A{ k }| %is_draft = lv_draft Area = a-Area Code = a-Code Value = a-Value ) ) ) )
        ENTITY Role CREATE BY \\_FieldRule FIELDS ( Doctype Fieldname RuleCode ) WITH VALUE #( ( %cid_ref = ls_key-%cid
            %is_draft = lv_draft
            %target = VALUE #( FOR r IN lt_rule INDEX INTO m
                               ( %cid = |F{ m }| %is_draft = lv_draft Doctype = r-Doctype Fieldname = r-Fieldname
                                 RuleCode = r-RuleCode ) ) ) )
        MAPPED DATA(ls_mapped)
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported).
      APPEND LINES OF ls_mapped-role TO mapped-role.
      APPEND LINES OF ls_failed-role TO failed-role.
      APPEND LINES OF ls_reported-role TO reported-role.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- User role assignment
USERROLE = Bo(
    # Kişi kendi atamalarını okur (menüdeki uygulama izinleri, M7a); yazma BO yetkisinde yalnız yöneticiye.
    folder=A, draft=True, pool="ZBP_R_DH_USERROLE", audit_type="USERROLE", dcl="Uname = aspect user or ( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )",
    root=Ent("UserRole", "UserRole", "zdh_user_role",
             [("uname", "Uname"), ("role_id", "RoleId"), ("org_id", "OrgId"), ("incl_sub", "InclSub"),
              ("conf_level", "ConfLevel"), ("scope", "Scope"), ("valid_from", "ValidFrom"), ("valid_to", "ValidTo")],
             ["uname", "role_id", "org_id"], "User role assignment", title="Uname",
             value_helps={"RoleId": ("ZC_DH_Role", "RoleId"), "OrgId": ("ZC_DH_Org", "OrgId")},
             extra_bdef="  validation validateScope on save { create; update; field Scope; }"),
    children=[],
    handler_defs="""    METHODS validate_scope FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserRole~validateScope.""",
    handler_impls="""
  METHOD validate_scope.
    " Belirli birimler (B ya da boş) kapsamında birim zorunlu (154); O, S, A birimi kişinin ana biriminden alır.
    READ ENTITIES OF zr_dh_userrole IN LOCAL MODE
      ENTITY UserRole FIELDS ( Scope OrgId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE OrgId IS INITIAL AND ( Scope IS INITIAL OR Scope = 'B' ).
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-userrole.
      APPEND VALUE #( %tky           = ls_row-%tky
                      %msg           = zcx_dh=>create( iv_msgno = '154' )
                      %element-OrgId = if_abap_behv=>mk-on ) TO reported-userrole.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- DocHub user (kişi kaydı, kilit)
USER = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_USER", dcl="( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )", child_dcl=True,
    root=Ent("User", "User", "zdh_user", [("uname", "Uname"), ("org_id", "OrgId"), ("title", "Title")],
             ["uname"], "DocHub user", title="Uname",
             value_helps={"OrgId": ("ZC_DH_Org", "OrgId")},
             assocs=[("association [0..1] to ZI_DH_UserInfo as _Info on _Info.Uname = $projection.Uname", "_Info")],
             proj_extra_fields=["_Info.Name as Name", "_Info.LastLogon as LastLogon", "_Info.Lang as Lang",
                                "_Info.Locked as Locked", "_Info.LockReason as LockReason"],
             extra_bdef="  action lock parameter ZA_DH_LockReason result [1] $self;\n"
                        "  action unlock result [1] $self;\n"
                        "  static action syncFromSap result [1] ZA_DH_Count;"),
    # Kilit (Ruling 2): kişi başına en çok bir satır; lock/unlock eylemleri yazar.
    children=[Ent("UserLock", "UserLock", "zdh_user_lock",
                  [("uname", "Uname"), ("locked_by", "LockedBy"), ("locked_at", "LockedAt"), ("reason", "Reason")],
                  ["uname"], "User lock", ops="internal update;\n  delete;")],
    auth_actions=["lock", "unlock", "syncFromSap"],
    proj_extra="  use action lock;\n  use action unlock;\n  use action syncFromSap;",
    handler_defs="""    "! LOCK yöntem adı kilit işleyicisine ayrılmış (FOR LOCK): lock_user.
    METHODS lock_user FOR MODIFY
      IMPORTING keys FOR ACTION User~lock RESULT result.
    METHODS unlock FOR MODIFY
      IMPORTING keys FOR ACTION User~unlock RESULT result.
    METHODS sync_from_sap FOR MODIFY
      IMPORTING keys FOR ACTION User~syncFromSap RESULT result.""",
    handler_impls="""
  METHOD lock_user.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User BY \\_UserLock ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_locks).
    LOOP AT keys INTO DATA(ls_key).
      IF condense( ls_key-%param-Reason ) = ''.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-user.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '156' ) ) TO reported-user.
        CONTINUE.
      ENDIF.
      " Zaten kilitliyse yalnız gerekçe güncellenir.
      IF line_exists( lt_locks[ Uname = ls_key-Uname ] ).
        MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
          ENTITY UserLock UPDATE FIELDS ( Reason LockedBy LockedAt )
          WITH VALUE #( ( %tky = lt_locks[ Uname = ls_key-Uname ]-%tky
                          Reason = ls_key-%param-Reason LockedBy = sy-uname LockedAt = lv_now ) ).
      ELSE.
        MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
          ENTITY User CREATE BY \\_UserLock FIELDS ( Reason LockedBy LockedAt )
          WITH VALUE #( ( %tky = ls_key-%tky
                          %target = VALUE #( ( %cid = |L{ sy-tabix }| %is_draft = ls_key-%is_draft
                                               Reason = ls_key-%param-Reason LockedBy = sy-uname LockedAt = lv_now ) ) ) ).
      ENDIF.
    ENDLOOP.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_users).
    result = VALUE #( FOR u IN lt_users ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.

  METHOD unlock.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User BY \\_UserLock FIELDS ( Uname ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_locks).
    IF lt_locks IS NOT INITIAL.
      MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
        ENTITY UserLock DELETE FROM VALUE #( FOR l IN lt_locks ( %tky = l-%tky ) ).
    ENDIF.
    READ ENTITIES OF zr_dh_user IN LOCAL MODE
      ENTITY User ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_users).
    result = VALUE #( FOR u IN lt_users ( %tky = u-%tky %param = u ) ).
  ENDMETHOD.

  METHOD sync_from_sap.
    " Etkin diyalog kullanıcılarından (USR02 USTYP A, UFLAG 0) kişi kaydı olmayanlar eklenir.
    SELECT l~bname FROM usr02 AS l
      WHERE l~ustyp = 'A' AND l~uflag = 0
        AND NOT EXISTS ( SELECT uname FROM zdh_user WHERE uname = l~bname )
      ORDER BY l~bname
      INTO TABLE @DATA(lt_new).
    IF lt_new IS NOT INITIAL.
      MODIFY ENTITIES OF zr_dh_user IN LOCAL MODE
        ENTITY User CREATE FIELDS ( Uname )
        WITH VALUE #( FOR n IN lt_new INDEX INTO i ( %cid = |U{ i }| %is_draft = if_abap_behv=>mk-off Uname = n-bname ) )
        FAILED DATA(ls_failed).
    ENDIF.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %cid = ls_key-%cid %param-ItemCount = lines( lt_new ) - lines( ls_failed-user ) ) TO result.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- Value list
VLIST = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_VALUELIST",
    root=Ent("ValueList", "ValueList", "zdh_vlist", [("vlist", "Vlist")], ["vlist"], "Value list", title="Vlist"),
    children=[
        Ent("ValueListValue", "ValueListValue", "zdh_vlistv",
            [("vlist", "Vlist"), ("val_code", "ValCode"), ("seq", "Seq")], ["vlist", "val_code"], "Value"),
        Ent("ValueListTx", "ValueListTx", "zdh_vlistt",
            [("vlist", "Vlist"), ("val_code", "ValCode"), ("lang", "Lang"), ("text", "Text")],
            ["vlist", "val_code", "lang"], "Value text"),
    ])

# ---------------------------------------------------------------- Repository
REPO = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_REPO",
    root=Ent("Repo", "Repo", "zdh_repo",
             [("repo_id", "RepoId"), ("descr", "Descr"), ("storage_kind", "StorageKind"), ("active", "Active"),
              ("server_id", "ServerId"), ("sec_mode", "SecMode")],
             ["repo_id"], "Repository", title="RepoId",
             value_helps={"ServerId": ("ZC_DH_Server", "ServerId")},
             extra_bdef="  validation validateStorage on save { create; update; field StorageKind; }"),
    children=[],
    handler_defs="""    METHODS validate_storage FOR VALIDATE ON SAVE
      IMPORTING keys FOR Repo~validateStorage.""",
    handler_impls="""
  METHOD validate_storage.
    " Üretim istemcisinde veritabanı saklama seçilemez (022).
    IF zcl_dh_config=>get_instance( )->is_production( ) = abap_false.
      RETURN.
    ENDIF.
    READ ENTITIES OF zr_dh_repo IN LOCAL MODE
      ENTITY Repo FIELDS ( StorageKind ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_repos).
    LOOP AT lt_repos INTO DATA(ls_repo) WHERE StorageKind = 'DB'.
      APPEND VALUE #( %tky = ls_repo-%tky ) TO failed-repo.
      APPEND VALUE #( %tky                 = ls_repo-%tky
                      %msg                 = zcx_dh=>create( iv_msgno = '022' )
                      %element-StorageKind = if_abap_behv=>mk-on ) TO reported-repo.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- Kullanımdaki ana veri silinmez
def _guard_delete(bo, key, uses):
    """Kök silmeye ön denetim: uses = [(tablo, sütun)]; satır varsa 177. Taslak atma (discard) denetlenmez."""
    alias = bo.root.alias
    checks = "".join(f"""      SELECT SINGLE {col} FROM {tab} WHERE {col} = @ls_key-{key} INTO @DATA(lv_{n}).
      IF sy-subrc = 0 AND lv_{n} IS NOT INITIAL.
        lv_used = abap_true.
      ENDIF.
""" for n, (tab, col) in enumerate(uses, 1))
    bo.root_ops = bo.root_ops.replace("delete;", "delete ( precheck );")
    assert "delete ( precheck );" in bo.root_ops
    bo.handler_defs = (bo.handler_defs.rstrip() + "\n" if bo.handler_defs.strip() else "") + f"""    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE {alias}."""
    bo.handler_impls = bo.handler_impls.rstrip("\n") + f"""

  METHOD precheck_delete.
    " Başka kayıtların gösterdiği ana veri silinmez (177): silinirse o kayıtlar boşa düşer.
    DATA lv_used TYPE abap_bool.
    LOOP AT keys INTO DATA(ls_key){" WHERE %is_draft = if_abap_behv=>mk-off" if bo.draft else ""}.
      lv_used = abap_false.
{checks}      IF lv_used = abap_true.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-{alias.lower()}.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '177' ) ) TO reported-{alias.lower()}.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
"""


_guard_delete(REPO, "RepoId", [("zdh_dtype", "repo_id"), ("zdh_doc_ver", "repo_id")])
_guard_delete(DOCTYPE, "Doctype", [("zdh_doc", "doctype")])
_guard_delete(ORG, "OrgId", [("zdh_org", "parent_id"), ("zdh_user", "org_id"), ("zdh_user_role", "org_id"),
                             ("zdh_doc", "org_id")])
_guard_delete(ROLE, "RoleId", [("zdh_user_role", "role_id")])
_guard_delete(VLIST, "Vlist", [("zdh_dtfld", "vlist")])

# ---------------------------------------------------------------- Config
CONFIG = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_CONFIG",
    root=Ent("Config", "Config", "zdh_config", [("conf_key", "ConfKey"), ("conf_value", "ConfValue")],
             ["conf_key"], "Setting", title="ConfKey"),
    children=[])

# ---------------------------------------------------------------- User preference (kendi satırı)
USERPREF = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_USERPREF", auth="self", root_ops="create; update;", audit=False,
    instance_auth=True,
    dcl="Uname = aspect user",
    root=Ent("UserPref", "UserPref", "zdh_user_pref",
             [("uname", "Uname"), ("lang", "Lang"), ("default_folder", "DefaultFolder")],
             ["uname"], "User preference", title="Uname",
             extra_bdef="  validation validateOwner on save { create; update; }"),
    children=[],
    handler_defs="""    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserPref~validateOwner.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR UserPref RESULT result.""",
    handler_impls="""
  METHOD get_instance_authorizations.
    " Başkasının tercih satırında taslak açılamaz (taslak kilidi sahibinin dil değişikliğini engellerdi).
    LOOP AT keys INTO DATA(ls_key).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_key-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky         = ls_key-%tky
                      %update      = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %action-Edit = COND #( WHEN requested_authorizations-%action-Edit = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_owner.
    " Kullanıcı yalnız kendi tercih satırını yazabilir.
    LOOP AT keys INTO DATA(ls_key) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_key-%tky ) TO failed-userpref.
      APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
    ENDLOOP.
  ENDMETHOD.
""")


# ---------------------------------------------------------------- Content server (plan M7b Ruling 4, 5)
SERVER = Bo(
    folder=A, pool="ZBP_R_DH_SERVER", dcl="( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )",
    root=Ent("Server", "Server", "zdh_server",
             [("server_id", "ServerId"), ("host", "Host"), ("dest", "Dest"), ("descr", "Descr"),
              ("version", "Version"), ("cert_to", "CertTo"), ("disk_pct", "DiskPct"), ("status", "Status"),
              ("last_test_at", "LastTestAt"), ("last_ms", "LastMs")],
             ["server_id"], "Content server", title="ServerId",
             readonly=["DiskPct", "Status", "LastTestAt", "LastMs"],
             extra_bdef="  action test result [1] $self;\n"
                        "  static action testAll result [1] ZA_DH_TestSum;"),
    children=[],
    auth_actions=["test", "testAll"],
    proj_extra="  use action test;\n  use action testAll;",
    handler_defs="""    METHODS test FOR MODIFY
      IMPORTING keys FOR ACTION Server~test RESULT result.
    METHODS test_all FOR MODIFY
      IMPORTING keys FOR ACTION Server~testAll RESULT result.""",
    handler_impls="""
  METHOD test.
    " serverInfo yoklaması; durum, süre, sürüm ve disk satıra yazılır (ZCL_DH_SERVER=>check günlüğe de yazar).
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_server\\\\Server.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server FIELDS ( Version ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_old).
    LOOP AT lt_old INTO DATA(ls_old).
      DATA(ls_res) = zcl_dh_server=>check( ls_old-ServerId ).
      APPEND VALUE #( %tky = ls_old-%tky Status = ls_res-status LastMs = ls_res-ms LastTestAt = lv_now
                      DiskPct = ls_res-disk
                      Version = COND #( WHEN ls_res-version IS NOT INITIAL THEN ls_res-version ELSE ls_old-Version ) )
        TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server UPDATE FIELDS ( Status LastMs LastTestAt DiskPct Version ) WITH lt_update.
    READ ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(lt_res).
    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

  METHOD test_all.
    " Depolar ekranındaki "Tümünü test et": tüm sunucular; sonuç başarılı / uyarı / hata sayıları.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_server\\\\Server.
    DATA ls_sum TYPE zcl_dh_server=>ty_sum.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    SELECT server_id, version FROM zdh_server ORDER BY server_id INTO TABLE @DATA(lt_srv).
    LOOP AT lt_srv INTO DATA(ls_srv).
      DATA(ls_res) = zcl_dh_server=>check( ls_srv-server_id ).
      zcl_dh_server=>count( EXPORTING iv_status = ls_res-status CHANGING cs_sum = ls_sum ).
      APPEND VALUE #( %key-ServerId = ls_srv-server_id Status = ls_res-status LastMs = ls_res-ms
                      LastTestAt = lv_now DiskPct = ls_res-disk
                      Version = COND #( WHEN ls_res-version IS NOT INITIAL THEN ls_res-version ELSE ls_srv-version ) )
        TO lt_update.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_server IN LOCAL MODE
      ENTITY Server UPDATE FIELDS ( Status LastMs LastTestAt DiskPct Version ) WITH lt_update.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( %cid = ls_key-%cid %param = VALUE #( Ok = ls_sum-ok Warn = ls_sum-warn Fail = ls_sum-fail ) )
        TO result.
    ENDLOOP.
  ENDMETHOD.
""")

# ---------------------------------------------------------------- Integration configuration (Ruling 1, 6)
INTCFG = Bo(
    folder=A, pool="ZBP_R_DH_INTCFG", root_ops="update;", dcl="( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )",
    root=Ent("IntCfg", "IntCfg", "zdh_int_cfg",
             [("code", "Code"), ("status", "Status"), ("dest", "Dest"), ("settings", "Settings"), ("sort", "Sort")],
             ["code"], "Integration", title="Code",
             extra_bdef="  action test result [1] ZA_DH_TestResult;"),
    children=[],
    auth_actions=["test"],
    proj_extra="  use action test;",
    handler_defs="""    METHODS test FOR MODIFY
      IMPORTING keys FOR ACTION IntCfg~test RESULT result.""",
    handler_impls="""
  METHOD test.
    " Bağlantı testi (ZCL_DH_INT_TEST); sonuç ve süre çağrı günlüğüne de yazılır.
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_res) = zcl_dh_int_test=>run( ls_key-Code ).
      APPEND VALUE #( %tky   = ls_key-%tky
                      %param = VALUE #( Outcome = ls_res-result Ms = ls_res-ms Message = ls_res-message ) ) TO result.
    ENDLOOP.
  ENDMETHOD.
""")

BOS = [FOLDER, DOCTYPE, CABINET, ORG, ROLE, USERROLE, USER, VLIST, REPO, CONFIG, USERPREF, SERVER, INTCFG]
TESTED = {"ZBP_R_DH_FOLDER", "ZBP_R_DH_DOCTYPE", "ZBP_R_DH_CABINETTPL", "ZBP_R_DH_ORG", "ZBP_R_DH_REPO", "ZBP_R_DH_USERPREF"}

OBJECTS = []
for bo in BOS:
    OBJECTS += build(bo, tests=bo.pool in TESTED)

# M7c: alan önerisi, şablon sorunları, şablon başına klasör sayısı; sınıflar.
OBJECTS += [
    (A, clas_xml("ZCL_DH_DTYPE_SUGGEST", "DocHub index field suggestion", tests=True)),
    (A, clas_xml("ZCL_DH_CAB_TPL", "DocHub cabinet template check", tests=True)),
    (A, ddls_xml("ZA_DH_SapObj", "DocHub SAP object parameter", "A")),
    (A, raw("za_dh_sapobj.ddls.asddls",
            "@EndUserText.label: 'DocHub SAP object parameter'\n"
            "// SAP'den alan öner: SAP tablosu (nesne türü) ve öneri yapılan belge türü (M7c Ruling 4).\n"
            "define abstract entity ZA_DH_SapObj\n{\n  SapObj  : abap.char(30);\n  Doctype : zdh_doctype;\n}\n")),
    (D, clas_xml("ZCL_DH_SAP_FILL", "DocHub fill index from SAP", tests=True)),
    (A, ddls_xml("ZA_DH_SapFill", "DocHub fill from SAP parameter", "A")),
    (A, raw("za_dh_sapfill.ddls.asddls",
            "@EndUserText.label: 'DocHub fill from SAP parameter'\n"
            "// Belge yükle \"SAP'den doldur\": belge türü ve SAP nesne anahtarı (M7d Ruling 13).\n"
            "define abstract entity ZA_DH_SapFill\n{\n  Doctype : zdh_doctype;\n  ObjKey  : abap.char(70);\n}\n")),
    (A, ddls_xml("ZA_DH_IndexValue", "DocHub index value", "A")),
    (A, raw("za_dh_indexvalue.ddls.asddls",
            "@EndUserText.label: 'DocHub index value'\n"
            "define abstract entity ZA_DH_IndexValue\n{\n  Fieldname : zdh_techname;\n  ValueC    : abap.char(255);\n}\n")),
    (A, ddls_xml("ZA_DH_FieldSug", "DocHub index field suggestion", "A")),
    (A, raw("za_dh_fieldsug.ddls.asddls",
            "@EndUserText.label: 'DocHub index field suggestion'\n"
            "define abstract entity ZA_DH_FieldSug\n{\n  Fieldname : zdh_techname;\n  Ftype     : zdh_ftype;\n"
            "  Flen      : abap.int4;\n  SapSrc    : abap.char(40);\n}\n")),
    (A, ddls_xml("ZA_DH_TplIssue", "DocHub cabinet template issue", "A")),
    (A, raw("za_dh_tplissue.ddls.asddls",
            "@EndUserText.label: 'DocHub cabinet template issue'\n"
            "// Şablon doğrulama sorunu: düzey sırası (0 = şablon) ve oturum dilinde ileti (M7c Ruling 6).\n"
            "define abstract entity ZA_DH_TplIssue\n{\n  IssueLevel : abap.int4;\n  Message : abap.char(255);\n}\n")),
    (A, ddls_xml("ZI_DH_CabTplFolders", "DocHub folders per cabinet template")),
    (A, raw("zi_dh_cabtplfolders.ddls.asddls", """@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folders per cabinet template'
// Şablonla açılmış klasör sayısı (Kabinet şablonları ekranı, M7c Ruling 7).
define view entity ZI_DH_CabTplFolders
  as select from zdh_folder
{
  key tpl_id   as TplId,
      count(*) as FolderCount
}
where tpl_id <> hextobin( '00000000000000000000000000000000' )
group by tpl_id
""")),
]

# Yetki yönetimi: sayım sonucu, kilit gerekçesi ve kişi bilgisi (plan M7a Ruling 7)
OBJECTS += [
    (A, ddls_xml("ZA_DH_Count", "DocHub action count", "A")),
    (A, raw("za_dh_count.ddls.asddls",
            "@EndUserText.label: 'DocHub action count'\n// Eşitleme eylemlerinin sonucu: eklenen kayıt sayısı.\n"
            "define abstract entity ZA_DH_Count\n{\n  ItemCount : abap.int4;\n}\n")),
    (A, ddls_xml("ZA_DH_TestSum", "DocHub connection test summary", "A")),
    (A, raw("za_dh_testsum.ddls.asddls",
            "@EndUserText.label: 'DocHub connection test summary'\n"
            "// Tüm sunucuların testi: çevrimiçi, uyarı ve çevrimdışı sayıları (M7b).\n"
            "define abstract entity ZA_DH_TestSum\n{\n  Ok   : abap.int4;\n  Warn : abap.int4;\n  Fail : abap.int4;\n}\n")),
    (A, ddls_xml("ZA_DH_TestResult", "DocHub integration test result", "A")),
    (A, raw("za_dh_testresult.ddls.asddls",
            "@EndUserText.label: 'DocHub integration test result'\n"
            "// Sonuç S başarılı, E hata, P planlı; ileti kodu istemcide çevrilir (M7b Ruling 6).\n"
            "define abstract entity ZA_DH_TestResult\n{\n  Outcome : abap.char(1);\n  Ms      : abap.int4;\n"
            "  Message : abap.char(255);\n}\n")),
    (A, ddls_xml("ZA_DH_LockReason", "DocHub lock reason", "A")),
    (A, raw("za_dh_lockreason.ddls.asddls",
            "@EndUserText.label: 'DocHub lock reason'\ndefine abstract entity ZA_DH_LockReason\n{\n"
            "  Reason : abap.char(255);\n}\n")),
    (A, ddls_xml("ZI_DH_UserInfo", "DocHub user info")),
    (A, raw("zi_dh_userinfo.ddls.asddls", """@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user info'
// Kişi ekranı için salt okunur bilgiler: SAP tam adı, son giriş, arayüz dili, DocHub kilidi.
define view entity ZI_DH_UserInfo
  as select from    zdh_user      as Usr
    left outer join ZI_DH_UserAddr as Addr on Addr.bname = Usr.uname
    left outer join usr02         as Logon on Logon.bname = Usr.uname
    left outer join zdh_user_pref as Pref on Pref.uname = Usr.uname
    left outer join zdh_user_lock as Lck on Lck.uname = Usr.uname
{
  key Usr.uname       as Uname,
      Addr.name_textc as Name,
      Logon.trdat     as LastLogon,
      Pref.lang       as Lang,
      cast( case when Lck.uname is null then ' ' else 'X' end as abap_boolean preserving type ) as Locked,
      Lck.reason      as LockReason
}
""")),
]

# M7b Ruling 5: denetim olayları (denetim günlüğü ∪ erişim günlüğü ∪ akış kararları), tek kodla.
OBJECTS += [
    (A, ddls_xml("ZC_DH_AuditEvent", "DocHub audit event")),
    (A, raw("zc_dh_auditevent.ddls.asddls", """@AccessControl.authorizationCheck: #MANDATORY
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub audit event'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
// Kod: V görüntüledi, D indirdi, U yükledi, E indeks değiştirdi, F onayladı/karar verdi, P yazdırdı,
// ! erişim reddedildi, R rol atadı, O diğer. Target: belge başlığı (belge olaylarında).
define view entity ZC_DH_AuditEvent
  as select from    zdh_audit as Aud
    left outer join zdh_doc   as Doc on Doc.doc_id = Aud.obj_id
{
  key Aud.log_id   as LogId,
      Aud.ts       as Ts,
      Aud.uname    as Uname,
      cast( case
        when Aud.action = 'DENY' then '!'
        when Aud.action = 'NEWVER' or Aud.action = 'UP' then 'U'
        when Aud.obj_type = 'DOC' and Aud.action = 'CREATE' then 'U'
        when Aud.action = 'INDEX_ADD' or Aud.action = 'INDEX_CHG' or Aud.action = 'INDEX_DEL' then 'E'
        when Aud.obj_type = 'USERROLE' and Aud.action = 'CREATE' then 'R'
        when Aud.action = 'DECIDE' or Aud.action = 'APPROVE' then 'F'
        when Aud.action = 'PRINT' then 'P'
        else 'O'
      end as abap.char(1) ) as Code,
      Aud.action   as Action,
      Aud.obj_type as ObjType,
      Aud.obj_id   as ObjId,
      Doc.title    as Target,
      Aud.channel  as Channel,
      Aud.ip       as Ip
}
union all
  select from       zdh_access_log as Acc
    left outer join zdh_doc        as Doc on Doc.doc_id = Acc.doc_id
{
  key Acc.log_id                              as LogId,
      Acc.ts                                  as Ts,
      Acc.uname                               as Uname,
      cast( case when Acc.action = 'DOWN' or Acc.action = 'MPDF' then 'D' else 'V' end as abap.char(1) ) as Code,
      cast( Acc.action as abap.char(10) )     as Action,
      cast( 'DOC' as abap.char(10) )          as ObjType,
      Acc.doc_id                              as ObjId,
      Doc.title                               as Target,
      Acc.channel                             as Channel,
      Acc.ip                                  as Ip
}
union all
  select from       zdh_wf_task as Task
    inner join      zdh_wf_inst as Inst on Inst.inst_id = Task.inst_id
    left outer join zdh_doc     as Doc  on Doc.doc_id = Inst.doc_id
{
  key Task.task_id                            as LogId,
      Task.decided_at                         as Ts,
      Task.decided_by                         as Uname,
      cast( 'F' as abap.char(1) )             as Code,
      cast( Task.decision as abap.char(10) )  as Action,
      cast( 'WF' as abap.char(10) )           as ObjType,
      Inst.doc_id                             as ObjId,
      Doc.title                               as Target,
      cast( 'F' as abap.char(1) )             as Channel,
      cast( ' ' as abap.char(45) )            as Ip
}
where Task.decided_at > 0
""")),
    (A, dcls_xml("ZC_DH_AuditEvent", "DocHub audit event access")),
    (A, raw("zc_dh_auditevent.dcls.asdcls",
            "@EndUserText.label: 'DocHub audit event access'\n@MappingRole: true\ndefine role ZC_DH_AUDITEVENT {\n"
            "  grant select on ZC_DH_AuditEvent\n    where ( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' );\n}\n")),
    # Depo istatistiği ve aylık büyüme: sorgu sınıfı ZCL_DH_Q_SYS (yalnız yönetici).
    (A, ddls_xml("ZC_DH_RepoStat", "DocHub repository statistics", "Q")),
    (A, raw("zc_dh_repostat.ddls.asddls", """@EndUserText.label: 'DocHub repository statistics'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Depo başına belge, bayt, son 30 günün büyümesi (%), belge türü sayısı ve sunucu durumu.
define custom entity ZC_DH_RepoStat
{
  key RepoId       : zdh_repo_id;
      Descr        : zdh_text;
      ServerId     : abap.char(20);
      SecMode      : abap.char(1);
      ServerStatus : abap.char(1);
      Docs         : abap.int4;
      Bytes        : abap.int8;
      Growth       : abap.dec(10,2);
      Doctypes     : abap.int4;
}
""")),
    (A, ddls_xml("ZC_DH_RepoMonth", "DocHub repository monthly growth", "Q")),
    (A, raw("zc_dh_repomonth.ddls.asddls", """@EndUserText.label: 'DocHub repository monthly growth'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Son 12 ay, sunucu başına o ay yüklenen bayt (büyüme grafiği; tahmin istemcide).
define custom entity ZC_DH_RepoMonth
{
  key ServerId : abap.char(20);
  key YearMonth : abap.char(6);
      Bytes    : abap.int8;
}
""")),
]

# M7d kabinet eylemlerinin parametreleri
OBJECTS += [
    (D, ddls_xml("ZA_DH_NewCabinet", "DocHub new cabinet parameter", "A")),
    (D, raw("za_dh_newcabinet.ddls.asddls",
            "@EndUserText.label: 'DocHub new cabinet parameter'\n"
            "define abstract entity ZA_DH_NewCabinet\n{\n  TplId : sysuuid_x16;\n  Name  : abap.char(80);\n}\n")),
    (D, ddls_xml("ZA_DH_OpenChild", "DocHub open folder parameter", "A")),
    (D, raw("za_dh_openchild.ddls.asddls",
            "@EndUserText.label: 'DocHub open folder parameter'\n"
            "define abstract entity ZA_DH_OpenChild\n{\n  ParentId : sysuuid_x16;\n  Meta     : abap.sstring(1333);\n  Name     : abap.char(80);\n}\n")),
    (D, ddls_xml("ZA_DH_FolderGrant", "DocHub folder access parameter", "A")),
    (D, raw("za_dh_foldergrant.ddls.asddls",
            "@EndUserText.label: 'DocHub folder access parameter'\n"
            "define abstract entity ZA_DH_FolderGrant\n{\n  FolderId      : sysuuid_x16;\n  PrincipalKind : abap.char(1);\n  Principal     : abap.char(40);\n  Effect        : abap.char(1);\n}\n")),
    (D, ddls_xml("ZA_DH_FolderRef", "DocHub folder reference", "A")),
    (D, raw("za_dh_folderref.ddls.asddls",
            "@EndUserText.label: 'DocHub folder reference'\n"
            "define abstract entity ZA_DH_FolderRef\n{\n  FolderId : sysuuid_x16;\n}\n")),
    (D, ddls_xml("ZA_DH_FolderInherit", "DocHub folder inheritance parameter", "A")),
    (D, raw("za_dh_folderinherit.ddls.asddls",
            "@EndUserText.label: 'DocHub folder inheritance parameter'\n"
            "define abstract entity ZA_DH_FolderInherit\n{\n  FolderId : sysuuid_x16;\n  Inherit  : abap_boolean;\n}\n")),
]

# Klasör taşıma parametresi
OBJECTS += [
    (D, ddls_xml("ZA_DH_MoveFolder", "DocHub folder move parameter", "A")),
    (D, raw("za_dh_movefolder.ddls.asddls",
            "@EndUserText.label: 'DocHub folder move parameter'\n"
            "define abstract entity ZA_DH_MoveFolder\n{\n  NewParent : sysuuid_x16;\n}\n")),
]

# Salt okunur günlükler (yalnız yönetici: ZDH_APP 02)
for name, table, label, fields in [
    ("Audit", "zdh_audit", "DocHub audit log",
     [("log_id", "LogId"), ("ts", "Ts"), ("uname", "Uname"), ("obj_type", "ObjType"), ("obj_id", "ObjId"),
      ("action", "Action"), ("detail", "Detail")]),
    ("AccessLog", "zdh_access_log", "DocHub personal data access log",
     [("log_id", "LogId"), ("ts", "Ts"), ("uname", "Uname"), ("doc_id", "DocId"), ("ver_no", "VerNo"),
      ("action", "Action"), ("channel", "Channel"), ("ip", "Ip")]),
    # M7b: entegrasyon çağrı günlüğü (Entegrasyonlar ekranı "Son çağrılar", Depolar hata grafiği).
    ("IntLog", "zdh_int_log", "DocHub integration call log",
     [("log_id", "LogId"), ("ts", "Ts"), ("code", "Code"), ("op", "Op"), ("ms", "Ms"), ("log_result", "Outcome"),
      ("msg", "Msg"), ("server_id", "ServerId")]),
]:
    cname = f"ZC_DH_{name}"
    body = ",\n".join(
        (f"  key {c:<10} as {n}" if c == "log_id" else
         f"      @UI.lineItem: [{{ position: {i * 10} }}]\n      @UI.selectionField: [{{ position: {i * 10} }}]\n      {c:<10} as {n}")
        for i, (c, n) in enumerate(fields))
    OBJECTS += [
        (A, ddls_xml(cname, label)),
        (A, raw(f"{cname.lower()}.ddls.asddls",
                f"@AccessControl.authorizationCheck: #MANDATORY\n@EndUserText.label: '{label}'\n"
                f"@UI.presentationVariant: [{{ sortOrder: [{{ by: 'Ts', direction: #DESC }}] }}]\n"
                f"define view entity {cname}\n  as select from {table}\n{{\n{body}\n}}\n")),
        (A, dcls_xml(cname, label + " access")),
        (A, raw(f"{cname.lower()}.dcls.asdcls",
                f"@EndUserText.label: '{label} access'\n@MappingRole: true\ndefine role {cname.upper()} {{\n"
                f"  grant select on {cname}\n    where ( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' );\n}}\n")),
    ]

# Klasör kullanımı: kullanıcının görebildiği etkin belgeler
OBJECTS += [
    (D, ddls_xml("ZC_DH_FolderUsage", "DocHub folder usage")),
    (D, raw("zc_dh_folderusage.ddls.asddls", """@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub folder usage'
// Klasör × kullanıcı: görünür etkin belge sayısı ve güncel sürümlerin toplam boyutu.
define view entity ZC_DH_FolderUsage
  as select from    zdh_folder_doc   as FolderDoc
    inner join      ZI_DH_DocVisible as Visible on Visible.DocId = FolderDoc.doc_id
    inner join      zdh_doc          as Doc     on Doc.doc_id = FolderDoc.doc_id
    left outer join zdh_doc_ver      as Ver     on  Ver.doc_id = Doc.doc_id
                                                and Ver.ver_no = Doc.cur_ver
{
  key FolderDoc.folder_id               as FolderId,
  key Visible.Uname                     as Uname,
      count( distinct FolderDoc.doc_id ) as DocCount,
      sum( Ver.file_size )              as TotalSize
}
where Doc.status = 'A'
group by FolderDoc.folder_id, Visible.Uname
""")),
    (D, dcls_xml("ZC_DH_FolderUsage", "DocHub folder usage access")),
    (D, raw("zc_dh_folderusage.dcls.asdcls",
            "@EndUserText.label: 'DocHub folder usage access'\n@MappingRole: true\n"
            "define role ZC_DH_FOLDERUSAGE {\n  grant select on ZC_DH_FolderUsage\n    where Uname = aspect user;\n}\n")),
]

# Yönetici denetimi: tek satır, yalnız ZDH_APP 02 yetkilisi görür. Ana uygulama (zdh.main)
# yönetim menüsünü buna göre gösterir; asıl yetki denetimi davranışlarda kalır.
OBJECTS += [
    (A, ddls_xml("ZC_DH_AdminCheck", "DocHub administrator check")),
    (A, raw("zc_dh_admincheck.ddls.asddls", """@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub administrator check'
// Tek satırlık kaynak T002'dir (SPRAS = oturum dili). T000 istemciler arası tablodur, her istemci için bir
// satır verir; kullanılmaz. Anahtar ZI_DH_UserLang ile aynı kalıptır.
define view entity ZC_DH_AdminCheck
  as select from t002
{
  key $session.user as Uname
}
where
  spras = $session.system_language
""")),
    (A, dcls_xml("ZC_DH_AdminCheck", "DocHub administrator check access")),
    (A, raw("zc_dh_admincheck.dcls.asdcls",
            "@EndUserText.label: 'DocHub administrator check access'\n@MappingRole: true\n"
            "define role ZC_DH_ADMINCHECK {\n  grant select on ZC_DH_AdminCheck\n"
            "    where ( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' );\n}\n")),
]

# Servis tanımı
EXPOSE = [
    ("ZC_DH_Document", "Document"), ("ZC_DH_DocVersion", "DocVersion"), ("ZC_DH_DocIndex", "DocIndex"),
    # Maskeli indeks değerleri (M7a Ruling 6): açılmazsa _IndexMasked ilişkisi serviste yer almaz.
    ("ZC_DH_DocIndexMasked", "DocIndexMasked"),
    ("ZC_DH_DocFolder", "DocFolder"), ("ZC_DH_DocObject", "DocObject"),
    ("ZC_DH_VersionContent", "VersionContent"), ("ZC_DH_DocView", "DocView"),
    ("ZC_DH_SearchResult", "SearchResult"), ("ZC_DH_FacetCount", "FacetCount"),
    ("ZC_DH_Folder", "Folder"), ("ZC_DH_FolderAcl", "FolderAcl"), ("ZC_DH_FolderTx", "FolderText"),
    ("ZC_DH_FolderUsage", "FolderUsage"),
    ("ZC_DH_CabFolder", "CabFolder"), ("ZC_DH_CabFolderAcl", "CabFolderAcl"), ("ZC_DH_CabRolePerm", "CabRolePerm"),
    ("ZC_DH_DocType", "DocType"), ("ZC_DH_DocTypeField", "DocTypeField"), ("ZC_DH_DocTypeDupKey", "DocTypeDupKey"),
    ("ZC_DH_DocTypeTx", "DocTypeText"), ("ZC_DH_DocTypeFieldTx", "DocTypeFieldText"),
    ("ZC_DH_CabinetTpl", "CabinetTpl"), ("ZC_DH_CabinetLevel", "CabinetLevel"),
    ("ZC_DH_CabinetTplTx", "CabinetTplText"),
    ("ZC_DH_Org", "Org"), ("ZC_DH_OrgTx", "OrgText"),
    ("ZC_DH_Role", "Role"), ("ZC_DH_RolePerm", "RolePerm"), ("ZC_DH_RoleTx", "RoleText"),
    ("ZC_DH_UserRole", "UserRole"), ("ZC_DH_User", "User"), ("ZC_DH_UserLock", "UserLock"),
    ("ZC_DH_RoleApp", "RoleApp"), ("ZC_DH_FieldRule", "FieldRule"),
    ("ZC_DH_EffAuth", "EffAuth"), ("ZC_DH_AuthStep", "AuthStep"),
    ("ZC_DH_ValueList", "ValueList"), ("ZC_DH_ValueListValue", "ValueListValue"), ("ZC_DH_ValueListTx", "ValueListText"),
    ("ZC_DH_Repo", "Repo"), ("ZC_DH_Config", "Config"), ("ZC_DH_UserPref", "UserPref"),
    ("ZC_DH_Audit", "Audit"), ("ZC_DH_AccessLog", "AccessLog"),
    ("ZC_DH_Server", "Server"), ("ZC_DH_IntCfg", "IntCfg"), ("ZC_DH_IntLog", "IntLog"),
    ("ZC_DH_AuditEvent", "AuditEvent"), ("ZC_DH_RepoStat", "RepoStat"), ("ZC_DH_RepoMonth", "RepoMonth"),
    ("ZC_DH_Trash", "Trash"),
    # M8 Task 6: e-posta kutusundan içe aktarma.
    ("ZC_DH_MailRule", "MailRule"), ("ZC_DH_MailInbox", "MailInbox"), ("ZC_DH_MailAttachment", "MailAttachment"),
    ("ZI_DH_DocTypeText", "DocTypeName"), ("ZI_DH_FieldText", "FieldName"), ("ZC_DH_FolderName", "FolderName"),
    ("ZI_DH_OrgText", "OrgName"), ("ZI_DH_RoleText", "RoleName"), ("ZI_DH_VListText", "ValueName"),
    ("ZI_DH_UserLang", "UserLang"), ("ZC_DH_AdminCheck", "AdminCheck"),
]
srvd = "@EndUserText.label: 'DocHub main service'\ndefine service ZUI_DH_MAIN {\n" + "\n".join(
    f"  expose {v:<22} as {n};" for v, n in EXPOSE) + "\n}\n"
OBJECTS += [
    (D, ("zui_dh_main.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_MAIN", "SRVD/SRV", "DocHub main service")))),
    (D, raw("zui_dh_main.srvd.srvdsrv", srvd)),
]
