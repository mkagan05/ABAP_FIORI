import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, doma, dtel  # noqa: E402
C = "core"
OBJECTS = [
    (C, doma("ZDH_ACTION_LOG", "DocHub access log action", "CHAR", 4,
             values=[("VIEW", "Detail view"), ("PREV", "Preview"), ("DOWN", "Download"), ("MPDF", "Marked PDF download")])),
    (C, dtel("ZDH_ACTION_LOG", "DocHub access action", domain="ZDH_ACTION_LOG")),
    (C, tabl("ZDH_AUDIT", "DocHub audit log (insert only)", [
        ("CLIENT", "MANDT", True), ("LOG_ID", "ZDH_UUID", True), ("TS", "TIMESTAMPL", False),
        ("UNAME", "SYUNAME", False), ("OBJ_TYPE", "CHAR(10)", False), ("OBJ_ID", "ZDH_UUID", False),
        ("ACTION", "CHAR(10)", False), ("DETAIL", "STRING", False),
        # M7b Ruling 3: kanal F Fiori/OData, G SAP GUI, A API/ICF, B arka plan; istemci IP'si.
        ("IP", "CHAR(45)", False), ("CHANNEL", "CHAR(1)", False)],
        indexes=[("OBJ", ["CLIENT", "OBJ_ID"])])),
    (C, tabl("ZDH_ACCESS_LOG", "DocHub personal data access log", [
        ("CLIENT", "MANDT", True), ("LOG_ID", "ZDH_UUID", True), ("TS", "TIMESTAMPL", False),
        ("UNAME", "SYUNAME", False), ("DOC_ID", "ZDH_UUID", False), ("VER_NO", "INT4", False),
        ("ACTION", "ZDH_ACTION_LOG", False), ("IP", "CHAR(45)", False), ("CHANNEL", "CHAR(1)", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (C, clas_xml("ZCL_DH_AUDIT", "DocHub audit and access logging", tests=True)),
]
