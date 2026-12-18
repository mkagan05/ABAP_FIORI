import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, intf_xml  # noqa: E402
C = "core"
OBJECTS = [
    (C, tabl("ZDH_CONTENT_DEV", "DocHub content in database (dev/test only)", [
        ("CLIENT", "MANDT", True), ("STORAGE_ID", "CHAR(40)", True), ("CONTENT", "RAWSTRING", False),
        ("MIME", "CHAR(128)", False)])),
    (C, intf_xml("ZIF_DH_STORAGE", "DocHub content storage")),
    (C, clas_xml("ZCL_DH_STORAGE_DB", "DocHub storage: database (dev/test)", tests=True)),
    (C, clas_xml("ZCL_DH_STORAGE_CS", "DocHub storage: SAP Content Server")),
    (C, clas_xml("ZCL_DH_STORAGE_FACTORY", "DocHub storage factory", tests=True)),
]
