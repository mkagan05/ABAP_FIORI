import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import DRAFT_ETAG, tabl, clas_xml, ddls_xml, doma, dtel  # noqa: E402
D = "doc"
OBJECTS = [
    (D, doma("ZDH_PRINCIPAL_KIND", "DocHub ACL principal kind", "CHAR", 1,
             values=[("U", "User"), ("R", "Role")])),
    (D, dtel("ZDH_PRINCIPAL_KIND", "DocHub ACL principal kind", domain="ZDH_PRINCIPAL_KIND")),
    (D, doma("ZDH_ACL_EFFECT", "DocHub ACL effect", "CHAR", 1,
             values=[("A", "Allow"), ("D", "Deny")])),
    (D, dtel("ZDH_ACL_EFFECT", "DocHub ACL effect", domain="ZDH_ACL_EFFECT")),
    (D, dtel("ZDH_PRINCIPAL", "DocHub ACL principal", dtype="CHAR", length=40)),
    (D, tabl("ZDH_CAB_TPL", "DocHub cabinet template", [
        ("CLIENT", "MANDT", True), ("TPL_ID", "ZDH_UUID", True), ("CODE", "CHAR(20)", False),
        ("PUBLISHED_AT", "TIMESTAMPL", False), ("PUBLISHED_BY", "SYUNAME", False)] + DRAFT_ETAG)),
    (D, tabl("ZDH_CAB_TPLT", "DocHub cabinet template text", [
        ("CLIENT", "MANDT", True), ("TPL_ID", "ZDH_UUID", True), ("LANG", "ZDH_LANG", True),
        ("TEXT", "ZDH_TEXT", False), ("DESCR", "CHAR(255)", False)])),
    (D, tabl("ZDH_CAB_LVL", "DocHub cabinet template level", [
        ("CLIENT", "MANDT", True), ("TPL_ID", "ZDH_UUID", True), ("SEQ", "INT4", True),
        ("NAME_PATTERN", "CHAR(80)", False), ("DOCTYPES", "STRING", False), ("LVL_NAME", "CHAR(40)", False),
        ("META", "STRING", False), ("OPEN_MODE", "CHAR(1)", False), ("SRC", "CHAR(60)", False),
        ("INHERIT", "ABAP_BOOLEAN", False), ("DYN_AUTH", "ABAP_BOOLEAN", False), ("SAP_MATCH", "ABAP_BOOLEAN", False),
        ("AUTO_SUB", "STRING", False)])),
    (D, tabl("ZDH_FOLDER", "DocHub folder", [
        ("CLIENT", "MANDT", True), ("FOLDER_ID", "ZDH_UUID", True), ("PARENT_ID", "ZDH_UUID", False),
        ("TPL_ID", "ZDH_UUID", False), ("ORG_ID", "ZDH_UUID", False), ("CODE", "CHAR(40)", False),
        ("LVL_SEQ", "INT4", False), ("META", "STRING", False), ("NO_INHERIT", "ABAP_BOOLEAN", False)],
        indexes=[("PAR", ["CLIENT", "PARENT_ID"])])),
    (D, tabl("ZDH_FOLDERT", "DocHub folder text", [
        ("CLIENT", "MANDT", True), ("FOLDER_ID", "ZDH_UUID", True), ("LANG", "ZDH_LANG", True),
        ("TEXT", "ZDH_TEXT", False)])),
    (D, tabl("ZDH_FOLDER_ACL", "DocHub folder access rule", [
        ("CLIENT", "MANDT", True), ("FOLDER_ID", "ZDH_UUID", True), ("PRINCIPAL_KIND", "ZDH_PRINCIPAL_KIND", True),
        ("PRINCIPAL", "ZDH_PRINCIPAL", True), ("EFFECT", "ZDH_ACL_EFFECT", True),
        ("INHERIT", "ABAP_BOOLEAN", False)])),
    (D, tabl("ZDH_FOLDER_EFF", "DocHub effective folder access", [
        ("CLIENT", "MANDT", True), ("FOLDER_ID", "ZDH_UUID", True), ("PRINCIPAL_KIND", "ZDH_PRINCIPAL_KIND", True),
        ("PRINCIPAL", "ZDH_PRINCIPAL", True), ("BLOCKED", "ABAP_BOOLEAN", False)])),
    (D, clas_xml("ZCL_DH_FOLDER_ACL_CALC", "DocHub effective folder access", tests=True)),
    # M7d: kabinet izinleri (V/C/U/A/X) ve kullanıcıya açık klasör görünümleri.
    (D, clas_xml("ZCL_DH_CAB_OPEN", "DocHub cabinet folder opening", tests=True)),
    (D, clas_xml("ZCL_DH_CAB_AUTH", "DocHub cabinet permissions", tests=True)),
    (D, clas_xml("ZCL_DH_Q_CABFOLDER", "DocHub cabinet folder query")),
    (D, ddls_xml("ZC_DH_CabFolder", "DocHub cabinet folder", "Q")),
    (D, ddls_xml("ZC_DH_CabFolderAcl", "DocHub cabinet folder rule", "Q")),
    (D, ddls_xml("ZC_DH_CabRolePerm", "DocHub cabinet role permission", "Q")),
    (D, ddls_xml("ZC_DH_FolderName", "DocHub visible folder name", "Q")),
]
