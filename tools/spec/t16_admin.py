"""Görev 16: klasör ve yönetim iş nesneleri, salt okunur günlükler, OData V4 servisi."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import ddls_xml, dcls_xml, raw, _wrap, _aff_meta  # noqa: E402
from rap.gen import Ent, Bo, build  # noqa: E402

A, D = "admin", "doc"


def _fail(entity, msg, extra=""):
    return (f"APPEND VALUE #( %tky = {entity}-%tky ) TO failed-{{a}}.\n"
            f"          APPEND VALUE #( %tky = {entity}-%tky %msg = {msg}{extra} ) TO reported-{{a}}.")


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
              ("org_id", "OrgId"), ("code", "Code")],
             ["folder_id"], "Folder", uuid_key="folder_id", readonly_update=["ParentId"],
             extra_bdef="  action move parameter ZA_DH_MoveFolder result [1] $self;"),
    children=[
        Ent("FolderAcl", "FolderAcl", "zdh_folder_acl",
            [("folder_id", "FolderId"), ("principal_kind", "PrincipalKind"), ("principal", "Principal"),
             ("effect", "Effect"), ("inherit", "Inherit")],
            ["folder_id", "principal_kind", "principal", "effect"], "Folder access rule"),
        Ent("FolderTx", "FolderTx", "zdh_foldert",
            [("folder_id", "FolderId"), ("lang", "Lang"), ("text", "Text")],
            ["folder_id", "lang"], "Folder text"),
    ],
    proj_extra="  use action move;",
    handler_defs="""    METHODS precheck_delete FOR PRECHECK
      IMPORTING keys FOR DELETE Folder.
    METHODS move FOR MODIFY
      IMPORTING keys FOR ACTION Folder~move RESULT result.""",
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
""")

# ---------------------------------------------------------------- DocType
DOCTYPE = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_DOCTYPE",
    root=Ent("DocType", "DocType", "zdh_dtype",
             [("doctype", "Doctype"), ("repo_id", "RepoId"), ("retention_months", "RetentionMonths"),
              ("kvkk", "Kvkk"), ("conf_default", "ConfDefault"), ("version_mode", "VersionMode"),
              ("active", "Active"), ("ret_action", "RetAction"), ("wf_id", "WfId"), ("wf_start", "WfStart")],
             ["doctype"], "Document type", title="Doctype",
             value_helps={"RepoId": ("ZC_DH_Repo", "RepoId")},
             extra_bdef="  validation validateRepo on save { create; update; field RepoId; }"),
    children=[
        Ent("DocTypeField", "DocTypeField", "zdh_dtfld",
            [("doctype", "Doctype"), ("fieldname", "Fieldname"), ("ftype", "Ftype"), ("flen", "Flen"),
             ("required", "Required"), ("searchable", "Searchable"), ("facet", "Facet"),
             ("vlist", "Vlist"), ("seq", "Seq")],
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
    handler_defs="""    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocType~validateRepo.""",
    handler_impls="""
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
             [("tpl_id", "TplId"), ("code", "Code")], ["tpl_id"], "Cabinet template", uuid_key="tpl_id"),
    children=[Ent("CabinetLevel", "CabinetLevel", "zdh_cab_lvl",
                  [("tpl_id", "TplId"), ("seq", "Seq"), ("name_pattern", "NamePattern"), ("doctypes", "Doctypes")],
                  ["tpl_id", "seq"], "Cabinet level")])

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
              ("manager", "Manager")],
             ["org_id"], "Organization unit", uuid_key="org_id", title="Code",
             value_helps={"ParentId": ("ZC_DH_Org", "OrgId")},
             extra_bdef="  validation validateParent on save { create; update; field ParentId; }"),
    children=[Ent("OrgTx", "OrgTx", "zdh_orgt",
                  [("org_id", "OrgId"), ("lang", "Lang"), ("text", "Text")], ["org_id", "lang"], "Org unit text")],
    handler_defs="""    METHODS validate_parent FOR VALIDATE ON SAVE
      IMPORTING keys FOR Org~validateParent.""",
    handler_impls="""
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
             uuid_key="role_id"),
    children=[
        Ent("RolePerm", "RolePerm", "zdh_role_perm",
            [("role_id", "RoleId"), ("doctype", "Doctype"), ("action", "Action")],
            ["role_id", "doctype", "action"], "Role permission", ops="delete;",
            value_helps={"Doctype": ("ZC_DH_DocType", "Doctype")}),
        Ent("RoleTx", "RoleTx", "zdh_rolet",
            [("role_id", "RoleId"), ("lang", "Lang"), ("text", "Text")], ["role_id", "lang"], "Role text"),
    ])

# ---------------------------------------------------------------- User role assignment
USERROLE = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_USERROLE", dcl="( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )",
    root=Ent("UserRole", "UserRole", "zdh_user_role",
             [("uname", "Uname"), ("role_id", "RoleId"), ("org_id", "OrgId"), ("incl_sub", "InclSub"),
              ("conf_level", "ConfLevel")],
             ["uname", "role_id", "org_id"], "User role assignment", title="Uname",
             value_helps={"RoleId": ("ZC_DH_Role", "RoleId"), "OrgId": ("ZC_DH_Org", "OrgId")}),
    children=[])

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
             [("repo_id", "RepoId"), ("descr", "Descr"), ("storage_kind", "StorageKind"), ("active", "Active")],
             ["repo_id"], "Repository", title="RepoId",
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

# ---------------------------------------------------------------- Config
CONFIG = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_CONFIG",
    root=Ent("Config", "Config", "zdh_config", [("conf_key", "ConfKey"), ("conf_value", "ConfValue")],
             ["conf_key"], "Setting", title="ConfKey"),
    children=[])

# ---------------------------------------------------------------- User preference (kendi satırı)
USERPREF = Bo(
    folder=A, draft=True, pool="ZBP_R_DH_USERPREF", auth="self", root_ops="create; update;", audit=False,
    dcl="Uname = aspect user",
    root=Ent("UserPref", "UserPref", "zdh_user_pref",
             [("uname", "Uname"), ("lang", "Lang"), ("default_folder", "DefaultFolder")],
             ["uname"], "User preference", title="Uname",
             extra_bdef="  validation validateOwner on save { create; update; }"),
    children=[],
    handler_defs="""    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserPref~validateOwner.""",
    handler_impls="""
  METHOD validate_owner.
    " Kullanıcı yalnız kendi tercih satırını yazabilir.
    LOOP AT keys INTO DATA(ls_key) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_key-%tky ) TO failed-userpref.
      APPEND VALUE #( %tky = ls_key-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-userpref.
    ENDLOOP.
  ENDMETHOD.
""")

BOS = [FOLDER, DOCTYPE, CABINET, ORG, ROLE, USERROLE, VLIST, REPO, CONFIG, USERPREF]
TESTED = {"ZBP_R_DH_FOLDER", "ZBP_R_DH_DOCTYPE", "ZBP_R_DH_ORG", "ZBP_R_DH_REPO", "ZBP_R_DH_USERPREF"}

OBJECTS = []
for bo in BOS:
    OBJECTS += build(bo, tests=bo.pool in TESTED)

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
      ("action", "Action")]),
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
define view entity ZC_DH_AdminCheck
  as select from t000
{
  key mandt as Client
}
where mandt = $session.client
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
    ("ZC_DH_DocFolder", "DocFolder"), ("ZC_DH_DocObject", "DocObject"),
    ("ZC_DH_VersionContent", "VersionContent"), ("ZC_DH_DocView", "DocView"),
    ("ZC_DH_SearchResult", "SearchResult"), ("ZC_DH_FacetCount", "FacetCount"),
    ("ZC_DH_Folder", "Folder"), ("ZC_DH_FolderAcl", "FolderAcl"), ("ZC_DH_FolderTx", "FolderText"),
    ("ZC_DH_FolderUsage", "FolderUsage"),
    ("ZC_DH_DocType", "DocType"), ("ZC_DH_DocTypeField", "DocTypeField"), ("ZC_DH_DocTypeDupKey", "DocTypeDupKey"),
    ("ZC_DH_DocTypeTx", "DocTypeText"), ("ZC_DH_DocTypeFieldTx", "DocTypeFieldText"),
    ("ZC_DH_CabinetTpl", "CabinetTpl"), ("ZC_DH_CabinetLevel", "CabinetLevel"),
    ("ZC_DH_Org", "Org"), ("ZC_DH_OrgTx", "OrgText"),
    ("ZC_DH_Role", "Role"), ("ZC_DH_RolePerm", "RolePerm"), ("ZC_DH_RoleTx", "RoleText"),
    ("ZC_DH_UserRole", "UserRole"),
    ("ZC_DH_ValueList", "ValueList"), ("ZC_DH_ValueListValue", "ValueListValue"), ("ZC_DH_ValueListTx", "ValueListText"),
    ("ZC_DH_Repo", "Repo"), ("ZC_DH_Config", "Config"), ("ZC_DH_UserPref", "UserPref"),
    ("ZC_DH_Audit", "Audit"), ("ZC_DH_AccessLog", "AccessLog"),
    ("ZI_DH_DocTypeText", "DocTypeName"), ("ZI_DH_FieldText", "FieldName"), ("ZI_DH_FolderText", "FolderName"),
    ("ZI_DH_OrgText", "OrgName"), ("ZI_DH_RoleText", "RoleName"), ("ZI_DH_VListText", "ValueName"),
    ("ZI_DH_UserLang", "UserLang"), ("ZC_DH_AdminCheck", "AdminCheck"),
]
srvd = "@EndUserText.label: 'DocHub main service'\ndefine service ZUI_DH_MAIN {\n" + "\n".join(
    f"  expose {v:<22} as {n};" for v, n in EXPOSE) + "\n}\n"
OBJECTS += [
    (D, ("zui_dh_main.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_MAIN", "SRVD/SRV", "DocHub main service")))),
    (D, raw("zui_dh_main.srvd.srvdsrv", srvd)),
]
