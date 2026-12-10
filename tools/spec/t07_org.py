import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import DRAFT_ETAG, tabl, clas_xml, doma, dtel  # noqa: E402
C = "core"
OBJECTS = [
    (C, doma("ZDH_ORG_KIND", "DocHub org unit kind", "CHAR", 1,
             values=[("S", "Sector"), ("U", "Unit")])),
    (C, dtel("ZDH_ORG_KIND", "DocHub org unit kind", domain="ZDH_ORG_KIND")),
    (C, tabl("ZDH_ORG", "DocHub organization unit", [
        ("CLIENT", "MANDT", True), ("ORG_ID", "ZDH_UUID", True), ("PARENT_ID", "ZDH_UUID", False),
        ("CODE", "CHAR(20)", False), ("KIND", "ZDH_ORG_KIND", False), ("MANAGER", "SYUNAME", False),
        ("COST_CENTER", "CHAR(10)", False), ("COMP_CODE", "CHAR(4)", False)] + DRAFT_ETAG)),
    (C, tabl("ZDH_ORGT", "DocHub organization unit text", [
        ("CLIENT", "MANDT", True), ("ORG_ID", "ZDH_UUID", True), ("LANG", "ZDH_LANG", True),
        ("TEXT", "ZDH_TEXT", False)])),
    (C, tabl("ZDH_ORG_FLAT", "DocHub flattened org tree", [
        ("CLIENT", "MANDT", True), ("ANCESTOR_ID", "ZDH_UUID", True), ("ORG_ID", "ZDH_UUID", True),
        ("DEPTH", "INT4", False)],
        indexes=[("ORG", ["CLIENT", "ORG_ID"])])),
    (C, tabl("ZDH_ROLE", "DocHub role", [
        ("CLIENT", "MANDT", True), ("ROLE_ID", "ZDH_UUID", True), ("CODE", "CHAR(20)", False)] + DRAFT_ETAG)),
    (C, tabl("ZDH_ROLET", "DocHub role text", [
        ("CLIENT", "MANDT", True), ("ROLE_ID", "ZDH_UUID", True), ("LANG", "ZDH_LANG", True),
        ("TEXT", "ZDH_TEXT", False), ("DESCR", "CHAR(255)", False)])),
    (C, tabl("ZDH_ROLE_PERM", "DocHub role permission", [
        ("CLIENT", "MANDT", True), ("ROLE_ID", "ZDH_UUID", True), ("DOCTYPE", "ZDH_DOCTYPE", True),
        ("ACTION", "ZDH_ACTION", True)])),
    (C, tabl("ZDH_USER_ROLE", "DocHub user role assignment", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("ROLE_ID", "ZDH_UUID", True),
        ("ORG_ID", "ZDH_UUID", True), ("INCL_SUB", "ABAP_BOOLEAN", False),
        ("CONF_LEVEL", "ZDH_CONF_LEVEL", False), ("SCOPE", "ZDH_SCOPE", False),
        ("VALID_FROM", "DATS", False), ("VALID_TO", "DATS", False)] + DRAFT_ETAG)),
    (C, clas_xml("ZCL_DH_ORG_FLATTEN", "DocHub org tree flattening", tests=True)),
]
