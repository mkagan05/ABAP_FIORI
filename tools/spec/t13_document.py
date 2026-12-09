import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, ddls_xml, dcls_xml, bdef_xml, ddlx_xml  # noqa: E402
D = "doc"
OBJECTS = [
    (D, ddls_xml("ZR_DH_Document", "DocHub document")),
    (D, ddls_xml("ZR_DH_DocVersion", "DocHub document version")),
    (D, ddls_xml("ZR_DH_DocIndex", "DocHub document index value")),
    (D, ddls_xml("ZR_DH_DocFolder", "DocHub document folder link")),
    (D, ddls_xml("ZR_DH_DocObject", "DocHub document business object link")),
    (D, ddls_xml("ZA_DH_NewVersion", "DocHub new version parameter", "A")),
    (D, ddls_xml("ZA_DH_DecideChanges", "DocHub decide tracked changes parameter", "A")),
    (D, ddls_xml("ZA_DH_OoConfig", "DocHub OnlyOffice editor configuration", "A")),
    (D, ddls_xml("ZA_DH_EditOnline", "DocHub open in OnlyOffice parameter", "A")),
    (D, ddls_xml("ZA_DH_MarkedPdf", "DocHub marked PDF download parameter", "A")),
    (D, ddls_xml("ZA_DH_DupCheck", "DocHub duplicate check parameter", "A")),
    (D, ddls_xml("ZA_DH_DupHit", "DocHub duplicate hit", "A")),
    (D, bdef_xml("ZR_DH_Document", "DocHub document")),
    (D, clas_xml("ZBP_R_DH_DOCUMENT", "DocHub document behavior", category="00", tests=True)),
    (D, ddls_xml("ZC_DH_Document", "DocHub document", "P")),
    (D, ddls_xml("ZC_DH_DocVersion", "DocHub document version", "P")),
    (D, ddls_xml("ZC_DH_DocIndex", "DocHub document index value", "P")),
    (D, ddls_xml("ZC_DH_DocFolder", "DocHub document folder link", "P")),
    (D, ddls_xml("ZC_DH_DocObject", "DocHub document business object link", "P")),
    (D, bdef_xml("ZC_DH_Document", "DocHub document projection")),
    (D, dcls_xml("ZC_DH_Document", "DocHub document access")),
    (D, dcls_xml("ZC_DH_DocVersion", "DocHub document version access")),
    (D, dcls_xml("ZC_DH_DocIndex", "DocHub document index access")),
    (D, dcls_xml("ZC_DH_DocFolder", "DocHub document folder access")),
    (D, dcls_xml("ZC_DH_DocObject", "DocHub document object access")),
    (D, ddlx_xml("ZC_DH_Document", "DocHub document UI")),
    (D, ddlx_xml("ZC_DH_DocVersion", "DocHub document version UI")),
    (D, ddlx_xml("ZC_DH_DocIndex", "DocHub document index UI")),
]
