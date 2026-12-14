import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, intf_xml, doma, dtel  # noqa: E402
C, D = "core", "doc"
OBJECTS = [
    (C, intf_xml("ZIF_DH_VISIBILITY", "DocHub document visibility check")),
    (D, doma("ZDH_DOC_STATUS", "DocHub document status", "CHAR", 1,
             values=[("A", "Active"), ("T", "Trash"), ("X", "Being purged"), ("D", "Draft")])),
    (D, dtel("ZDH_DOC_STATUS", "DocHub document status", domain="ZDH_DOC_STATUS")),
    (D, tabl("ZDH_DOC", "DocHub document", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("DOCTYPE", "ZDH_DOCTYPE", False),
        ("TITLE", "CHAR(120)", False), ("TITLE_S", "CHAR(120)", False), ("ORG_ID", "ZDH_UUID", False), ("CONF_LEVEL", "ZDH_CONF_LEVEL", False),
        ("STATUS", "ZDH_DOC_STATUS", False), ("CUR_VER", "INT4", False), ("TRASHED_AT", "TIMESTAMPL", False),
        ("STATUS_PREV", "ZDH_DOC_STATUS", False),
        ("CO_BY", "SYUNAME", False), ("CO_AT", "TIMESTAMPL", False), ("FINAL_LOCK", "ABAP_BOOLEAN", False),
        ("HOLD", "ABAP_BOOLEAN", False), ("HOLD_REASON", "CHAR(120)", False), ("HOLD_BY", "SYUNAME", False),
        ("HOLD_AT", "TIMESTAMPL", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False),
        ("LOCAL_LAST_CHANGED", "TIMESTAMPL", False), ("LAST_CHANGED", "TIMESTAMPL", False)],
        indexes=[("TYP", ["CLIENT", "DOCTYPE"]), ("ORG", ["CLIENT", "ORG_ID"])])),
    (D, tabl("ZDH_DOC_VER", "DocHub document version", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("VER_NO", "INT4", True),
        ("FILE_NAME", "CHAR(255)", False), ("MIME", "CHAR(128)", False), ("FILE_SIZE", "INT8", False),
        ("SHA256", "ZDH_SHA256", False), ("REPO_ID", "ZDH_REPO_ID", False), ("STORAGE_ID", "CHAR(40)", False),
        ("CONTENT", "RAWSTRING", False), ("DUP_REASON", "STRING", False),
        ("UPLOADED_BY", "SYUNAME", False), ("UPLOADED_AT", "TIMESTAMPL", False),
        ("VER_LABEL", "CHAR(10)", False), ("IS_INTERIM", "ABAP_BOOLEAN", False), ("IS_LOCKED", "ABAP_BOOLEAN", False),
        ("NOTE", "CHAR(255)", False)],
        indexes=[("SHA", ["CLIENT", "SHA256"])])),
    (D, tabl("ZDH_DOC_OBJ", "DocHub document business object link", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("BO_TYPE", "CHAR(10)", True),
        ("BO_KEY", "CHAR(70)", True)],
        indexes=[("BO", ["CLIENT", "BO_TYPE", "BO_KEY"])])),
    (D, tabl("ZDH_FOLDER_DOC", "DocHub folder content", [
        ("CLIENT", "MANDT", True), ("FOLDER_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", True)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (D, tabl("ZDH_INDEX", "DocHub document index value", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("FIELDNAME", "ZDH_TECHNAME", True),
        ("VALUE_C", "CHAR(255)", False), ("VALUE_N", "DEC(31,10)", False), ("VALUE_D", "DATS", False),
        ("VALUE_S", "CHAR(255)", False)],
        indexes=[("SRC", ["CLIENT", "FIELDNAME", "VALUE_S"])])),
    (D, clas_xml("ZCL_DH_DUPLICATE", "DocHub duplicate detection", tests=True)),
    (D, clas_xml("ZCL_DH_VERSION", "DocHub version labels", tests=True)),
]
