import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import prog_xml, clas_xml, ddls_xml, suso, tabl, DRAFT_ETAG  # noqa: E402
C, D = "core", "doc"
OBJECTS = [
    # M7a Ruling 2: kişi kaydı (ana birim), DocHub kilidi, rol uygulama izinleri, alan kısıtları.
    (C, tabl("ZDH_USER", "DocHub user", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("ORG_ID", "ZDH_UUID", False),
        ("TITLE", "CHAR(60)", False)] + DRAFT_ETAG)),
    (C, tabl("ZDH_USER_LOCK", "DocHub user lock", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("LOCKED_BY", "SYUNAME", False),
        ("LOCKED_AT", "TIMESTAMPL", False), ("REASON", "CHAR(255)", False)])),
    (C, tabl("ZDH_ROLE_APP", "DocHub role application permission", [
        ("CLIENT", "MANDT", True), ("ROLE_ID", "ZDH_UUID", True), ("AREA", "CHAR(5)", True),
        ("CODE", "CHAR(40)", True), ("VALUE", "INT4", False)])),
    (C, tabl("ZDH_FLD_RULE", "DocHub field restriction", [
        ("CLIENT", "MANDT", True), ("ROLE_ID", "ZDH_UUID", True), ("DOCTYPE", "ZDH_DOCTYPE", True),
        ("FIELDNAME", "CHAR(30)", True), ("FLD_RULE", "CHAR(1)", False)])),
    (C, suso("ZDH_APP", "DocHub application access", ["ACTVT"], ["02", "16"])),
    (C, ddls_xml("ZI_DH_OrgAll", "DocHub all org units (scope A)")),
    (C, ddls_xml("ZI_DH_RoleCover", "DocHub org units covered by a role assignment")),
    (C, ddls_xml("ZI_DH_UserScope", "DocHub user authorization scope")),
    (C, ddls_xml("ZI_DH_UserRoleCount", "DocHub valid role count per user")),
    (C, ddls_xml("ZI_DH_UserFieldRule", "DocHub effective field rule per user")),
    (C, ddls_xml("ZI_DH_MyFieldRule", "DocHub field rules of the session user")),
    (C, ddls_xml("ZI_DH_UserMaskedField", "DocHub masked or hidden fields per user")),
    (D, ddls_xml("ZI_DH_FolderUserRule", "DocHub folder rules per user")),
    (D, ddls_xml("ZI_DH_FolderUserAgg", "DocHub folder rules per user aggregated")),
    (D, ddls_xml("ZI_DH_FolderBlocked", "DocHub folders blocked for a user")),
    (D, ddls_xml("ZI_DH_DocVisible", "DocHub documents visible to a user")),
    (D, ddls_xml("ZI_DH_DocEditor", "DocHub documents a user may change")),
    (C, clas_xml("ZCL_DH_AUTH", "DocHub authorization", tests=True)),
    (C, prog_xml("ZDH_PERM_SEED", "DocHub M7a DW/WF permission seed", [("P_TEST", "Test run (rolled back)")])),
]
