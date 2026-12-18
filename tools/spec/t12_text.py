import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import ddls_xml, clas_xml  # noqa: E402
C, D = "core", "doc"
OBJECTS = [
    (C, ddls_xml("ZI_DH_UserLang", "DocHub language of the session user")),
    (C, ddls_xml("ZI_DH_UserAddr", "DocHub user full name")),
    (D, ddls_xml("ZI_DH_DocTypeText", "DocHub document type text")),
    (D, ddls_xml("ZI_DH_FieldText", "DocHub index field text")),
    (D, ddls_xml("ZI_DH_FolderText", "DocHub folder text")),
    (C, ddls_xml("ZI_DH_OrgText", "DocHub org unit text")),
    (C, ddls_xml("ZI_DH_RoleText", "DocHub role text")),
    (D, ddls_xml("ZI_DH_VListText", "DocHub value list entry text")),
    (D, clas_xml("ZCL_DH_TEXT_CDS_TEST", "DocHub text CDS unit tests", tests=True)),
]
