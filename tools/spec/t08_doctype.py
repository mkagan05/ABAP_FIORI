import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import DRAFT_ETAG, tabl, clas_xml, intf_xml, doma, dtel  # noqa: E402
C, D = "core", "doc"
OBJECTS = [
    (C, intf_xml("ZIF_DH_TYPES", "DocHub shared types")),
    (D, doma("ZDH_FTYPE", "DocHub index field type", "CHAR", 1,
             values=[("C", "Text"), ("N", "Number"), ("D", "Date")])),
    (D, dtel("ZDH_FTYPE", "DocHub index field type", domain="ZDH_FTYPE")),
    (D, doma("ZDH_VERSION_MODE", "DocHub version mode", "CHAR", 1,
             values=[("A", "Automatic"), ("M", "Manual")])),
    (D, dtel("ZDH_VERSION_MODE", "DocHub version mode", domain="ZDH_VERSION_MODE")),
    (D, doma("ZDH_RET_ACTION", "DocHub action at retention end", "CHAR", 1,
             values=[("R", "Approved destruction"), ("K", "Keep and review"), ("M", "Move to cold storage")])),
    (D, dtel("ZDH_RET_ACTION", "DocHub action at retention end", domain="ZDH_RET_ACTION")),
    (D, dtel("ZDH_WF_ID", "DocHub flow id", dtype="CHAR", length=10)),
    (D, doma("ZDH_WF_START", "DocHub flow start mode", "CHAR", 1,
             values=[("M", "Started by user"), ("A", "Started on upload")])),
    (D, dtel("ZDH_WF_START", "DocHub flow start mode", domain="ZDH_WF_START")),
    (D, dtel("ZDH_VLIST_ID", "DocHub value list", dtype="CHAR", length=20)),
    (D, dtel("ZDH_VLIST_VALUE", "DocHub value list entry", dtype="CHAR", length=60)),
    (D, tabl("ZDH_DTYPE", "DocHub document type", [
        ("CLIENT", "MANDT", True), ("DOCTYPE", "ZDH_DOCTYPE", True), ("REPO_ID", "ZDH_REPO_ID", False),
        ("RETENTION_MONTHS", "INT4", False), ("KVKK", "ABAP_BOOLEAN", False),
        ("CONF_DEFAULT", "ZDH_CONF_LEVEL", False), ("VERSION_MODE", "ZDH_VERSION_MODE", False),
        ("ACTIVE", "ABAP_BOOLEAN", False), ("RET_ACTION", "ZDH_RET_ACTION", False),
        ("WF_ID", "ZDH_WF_ID", False), ("WF_START", "ZDH_WF_START", False),
        ("SAP_OBJ", "CHAR(10)", False), ("SAP_OBJ_TEXT", "CHAR(40)", False), ("RET_START", "CHAR(1)", False),
        ("LEGAL_BASIS", "CHAR(120)", False), ("HOLD_ALLOWED", "ABAP_BOOLEAN", False), ("FORMATS", "CHAR(80)", False),
        ("MAX_MB", "INT4", False), ("MAX_VERSIONS", "INT4", False), ("MUTE_ASSIGN", "ABAP_BOOLEAN", False),
        ("MUTE_SLA", "ABAP_BOOLEAN", False), ("NOTIF_RET90", "ABAP_BOOLEAN", False)] + DRAFT_ETAG)),
    (D, tabl("ZDH_DTYPET", "DocHub document type text", [
        ("CLIENT", "MANDT", True), ("DOCTYPE", "ZDH_DOCTYPE", True), ("LANG", "ZDH_LANG", True),
        ("TEXT", "ZDH_TEXT", False)])),
    (D, tabl("ZDH_DTFLD", "DocHub index field definition", [
        ("CLIENT", "MANDT", True), ("DOCTYPE", "ZDH_DOCTYPE", True), ("FIELDNAME", "ZDH_TECHNAME", True),
        ("FTYPE", "ZDH_FTYPE", False), ("FLEN", "INT4", False), ("REQUIRED", "ABAP_BOOLEAN", False),
        ("SEARCHABLE", "ABAP_BOOLEAN", False), ("FACET", "ABAP_BOOLEAN", False),
        ("VLIST", "ZDH_VLIST_ID", False), ("SEQ", "INT4", False), ("SAP_SRC", "CHAR(40)", False)])),
    (D, tabl("ZDH_DTFLDT", "DocHub index field text", [
        ("CLIENT", "MANDT", True), ("DOCTYPE", "ZDH_DOCTYPE", True), ("FIELDNAME", "ZDH_TECHNAME", True),
        ("LANG", "ZDH_LANG", True), ("TEXT", "ZDH_TEXT", False)])),
    (D, tabl("ZDH_DUPKEY", "DocHub duplicate key fields", [
        ("CLIENT", "MANDT", True), ("DOCTYPE", "ZDH_DOCTYPE", True), ("FIELDNAME", "ZDH_TECHNAME", True)])),
    (D, tabl("ZDH_VLIST", "DocHub value list", [
        ("CLIENT", "MANDT", True), ("VLIST", "ZDH_VLIST_ID", True)] + DRAFT_ETAG)),
    (D, tabl("ZDH_VLISTV", "DocHub value list entries", [
        ("CLIENT", "MANDT", True), ("VLIST", "ZDH_VLIST_ID", True), ("VAL_CODE", "ZDH_VLIST_VALUE", True),
        ("SEQ", "INT4", False)])),
    (D, tabl("ZDH_VLISTT", "DocHub value list entry text", [
        ("CLIENT", "MANDT", True), ("VLIST", "ZDH_VLIST_ID", True), ("VAL_CODE", "ZDH_VLIST_VALUE", True),
        ("LANG", "ZDH_LANG", True), ("TEXT", "ZDH_TEXT", False)])),
    (D, clas_xml("ZCL_DH_INDEX_VALIDATOR", "DocHub index value validation", tests=True)),
]
