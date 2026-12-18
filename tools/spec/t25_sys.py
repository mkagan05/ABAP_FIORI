"""M7b: sistem ekranları — entegrasyon yapılandırması ve çağrı günlüğü, içerik sunucuları."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, intf_xml  # noqa: E402

C = "core"
OBJECTS = [
    # Plan M7b Ruling 1: kod ALINK, CS, HR, SSO, MAIL, ESIGN, OCR, API, SCAN; ad ve açıklama istemcide.
    (C, tabl("ZDH_INT_CFG", "DocHub integration configuration", [
        ("CLIENT", "MANDT", True), ("CODE", "CHAR(10)", True), ("STATUS", "CHAR(1)", False),
        ("DEST", "CHAR(32)", False), ("SETTINGS", "CHAR(255)", False), ("SORT", "INT1", False)])),
    (C, tabl("ZDH_INT_LOG", "DocHub integration call log", [
        ("CLIENT", "MANDT", True), ("LOG_ID", "ZDH_UUID", True), ("TS", "TIMESTAMPL", False),
        ("CODE", "CHAR(10)", False), ("OP", "CHAR(80)", False), ("MS", "INT4", False),
        ("LOG_RESULT", "CHAR(1)", False), ("MSG", "CHAR(255)", False), ("SERVER_ID", "CHAR(20)", False)],
        indexes=[("TS", ["CLIENT", "TS"])])),
    (C, tabl("ZDH_SERVER", "DocHub content servers", [
        ("CLIENT", "MANDT", True), ("SERVER_ID", "CHAR(20)", True), ("HOST", "CHAR(100)", False),
        ("DEST", "CHAR(32)", False), ("DESCR", "CHAR(60)", False), ("VERSION", "CHAR(60)", False),
        ("CERT_TO", "DATS", False), ("DISK_PCT", "INT1", False), ("STATUS", "CHAR(1)", False),
        ("LAST_TEST_AT", "TIMESTAMPL", False), ("LAST_MS", "INT4", False)])),
    (C, clas_xml("ZCL_DH_INT_LOG", "DocHub integration call log", tests=True)),
    (C, intf_xml("ZIF_DH_HTTP_PROBE", "DocHub HTTP probe")),
    (C, clas_xml("ZCL_DH_HTTP_PROBE", "DocHub HTTP probe (ICM)")),
    (C, clas_xml("ZCL_DH_SERVER", "DocHub content server test", tests=True)),
    (C, clas_xml("ZCL_DH_INT_TEST", "DocHub integration connection test", tests=True)),
    (C, clas_xml("ZCL_DH_SYS_STAT", "DocHub system statistics", tests=True)),
    (C, clas_xml("ZCL_DH_Q_SYS", "DocHub system statistics query")),
]
