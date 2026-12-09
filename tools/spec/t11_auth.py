import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, ddls_xml, suso  # noqa: E402
C, D = "core", "doc"
OBJECTS = [
    (C, suso("ZDH_APP", "DocHub application access", ["ACTVT"], ["02", "16"])),
    (C, ddls_xml("ZI_DH_UserScope", "DocHub user authorization scope")),
    (D, ddls_xml("ZI_DH_FolderUserRule", "DocHub folder rules per user")),
    (D, ddls_xml("ZI_DH_FolderUserAgg", "DocHub folder rules per user aggregated")),
    (D, ddls_xml("ZI_DH_FolderBlocked", "DocHub folders blocked for a user")),
    (D, ddls_xml("ZI_DH_DocVisible", "DocHub documents visible to a user")),
    (D, ddls_xml("ZI_DH_DocEditor", "DocHub documents a user may change")),
    (C, clas_xml("ZCL_DH_AUTH", "DocHub authorization", tests=True)),
]
