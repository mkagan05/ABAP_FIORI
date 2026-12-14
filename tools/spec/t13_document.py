import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import clas_xml, ddls_xml, dcls_xml, bdef_xml, ddlx_xml, prog_xml, raw  # noqa: E402
D = "doc"
OBJECTS = [
    (D, ddls_xml("ZR_DH_Document", "DocHub document")),
    (D, ddls_xml("ZR_DH_DocVersion", "DocHub document version")),
    (D, ddls_xml("ZR_DH_DocIndex", "DocHub document index value")),
    (D, ddls_xml("ZR_DH_DocFolder", "DocHub document folder link")),
    (D, ddls_xml("ZR_DH_DocObject", "DocHub document business object link")),
    (D, ddls_xml("ZA_DH_NewVersion", "DocHub new version parameter", "A")),
    (D, ddls_xml("ZA_DH_NewDoc", "DocHub new document parameter", "A")),
    (D, ddls_xml("ZA_DH_DecideChanges", "DocHub decide tracked changes parameter", "A")),
    (D, ddls_xml("ZA_DH_HoldReason", "DocHub legal hold reason", "A")),
    (D, clas_xml("ZCL_DH_HOLD", "DocHub legal hold", tests=True)),
    (D, ddls_xml("ZA_DH_OoConfig", "DocHub OnlyOffice editor configuration", "A")),
    (D, ddls_xml("ZA_DH_EditOnline", "DocHub open in OnlyOffice parameter", "A")),
    (D, ddls_xml("ZA_DH_MarkedPdf", "DocHub marked PDF download parameter", "A")),
    (D, ddls_xml("ZA_DH_DupCheck", "DocHub duplicate check parameter", "A")),
    (D, ddls_xml("ZA_DH_DupHit", "DocHub duplicate hit", "A")),
    (D, bdef_xml("ZR_DH_Document", "DocHub document")),
    (D, clas_xml("ZBP_R_DH_DOCUMENT", "DocHub document behavior", category="00", tests=True)),
    # M7b Ruling 5, 8: çöp kutusu listesi, kalıcı silme isteği, süresi dolan belgelerin bildirimi.
    (D, clas_xml("ZCL_DH_TRASH", "DocHub recycle bin", tests=True)),
    (D, prog_xml("ZDH_TRASH_JOB", "DocHub recycle bin due notification", [("P_DATE", "Run date")])),
    # M7c: saklama süresi 90 gün uyarısı (ZDH_TRASH_JOB çağırır) ve indeks arama değeri yenileme işi.
    (D, clas_xml("ZCL_DH_RETENTION", "DocHub retention due notification", tests=True)),
    (D, clas_xml("ZCL_DH_INDEX_REBUILD", "DocHub index search value rebuild", tests=True)),
    (D, prog_xml("ZDH_INDEX_JOB", "DocHub index rebuild", [("P_TYPE", "Document type")])),
    (D, ddls_xml("ZC_DH_Trash", "DocHub recycle bin", "Q")),
    (D, raw("zc_dh_trash.ddls.asddls", """@EndUserText.label: 'DocHub recycle bin'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Kişinin görebildiği çöp kutusu belgeleri (yönetici hepsini); DaysLeft en az 0 (M7b Ruling 5).
define custom entity ZC_DH_Trash
{
  key DocId     : sysuuid_x16;
      Title     : abap.char(120);
      Doctype   : zdh_doctype;
      TrashedBy : syuname;
      TrashedAt : timestampl;
      DaysLeft  : abap.int4;
}
""")),
    (D, ddls_xml("ZC_DH_Document", "DocHub document", "P")),
    (D, ddls_xml("ZC_DH_DocVersion", "DocHub document version", "P")),
    (D, ddls_xml("ZC_DH_DocIndex", "DocHub document index value", "P")),
    (D, ddls_xml("ZC_DH_DocIndexMasked", "DocHub masked document index value")),
    (D, ddls_xml("ZC_DH_DocFolder", "DocHub document folder link", "P")),
    (D, ddls_xml("ZC_DH_DocObject", "DocHub document business object link", "P")),
    (D, bdef_xml("ZC_DH_Document", "DocHub document projection")),
    (D, dcls_xml("ZC_DH_Document", "DocHub document access")),
    (D, dcls_xml("ZC_DH_DocVersion", "DocHub document version access")),
    (D, dcls_xml("ZC_DH_DocIndex", "DocHub document index access")),
    (D, dcls_xml("ZC_DH_DocIndexMasked", "DocHub masked document index access")),
    (D, dcls_xml("ZC_DH_DocFolder", "DocHub document folder access")),
    (D, dcls_xml("ZC_DH_DocObject", "DocHub document object access")),
    (D, ddlx_xml("ZC_DH_Document", "DocHub document UI")),
    (D, ddlx_xml("ZC_DH_DocVersion", "DocHub document version UI")),
    (D, ddlx_xml("ZC_DH_DocIndex", "DocHub document index UI")),
    (D, ddlx_xml("ZC_DH_DocIndexMasked", "DocHub masked document index UI")),
]
