import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import DRAFT_ETAG, tabl, clas_xml  # noqa: E402

C = "core"
OBJECTS = [
    (C, tabl("ZDH_CONFIG", "DocHub settings (key-value)", [
        ("CLIENT", "MANDT", True), ("CONF_KEY", "CHAR(30)", True), ("CONF_VALUE", "CHAR(255)", False)] + DRAFT_ETAG)),
    (C, tabl("ZDH_REPO", "DocHub content repositories", [
        ("CLIENT", "MANDT", True), ("REPO_ID", "ZDH_REPO_ID", True), ("DESCR", "ZDH_TEXT", False),
        ("STORAGE_KIND", "ZDH_STORAGE_KIND", False), ("ACTIVE", "ABAP_BOOLEAN", False),
        # M7b Ruling 1: içerik sunucusu (ZDH_SERVER) ve güvenlik kipi (S imzalı URL, E imzalı URL · şifreli).
        ("SERVER_ID", "CHAR(20)", False), ("SEC_MODE", "CHAR(1)", False)] + DRAFT_ETAG)),
    (C, tabl("ZDH_USER_PREF", "DocHub user preferences", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("LANG", "ZDH_LANG", False),
        ("DEFAULT_FOLDER", "ZDH_UUID", False)] + DRAFT_ETAG)),
    (C, clas_xml("ZCL_DH_CONFIG", "DocHub settings access", tests=True)),
    (C, clas_xml("ZCL_DH_LANGUAGE", "DocHub user language", tests=True)),
]
