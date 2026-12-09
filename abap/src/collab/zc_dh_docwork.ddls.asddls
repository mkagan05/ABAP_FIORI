@EndUserText.label: 'DocHub document work status'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// İnceleme ekranı ve OnlyOffice düğmeleri için belge durumu (plan M4 Task 4), DocId süzgeciyle.
define custom entity ZC_DH_DocWork
{
  key DocId            : sysuuid_x16;
      CurVer           : abap.int4;
      VerLabel         : abap.char(10);
      CheckedOutBy     : syuname;
      CheckedOutByName : abap.char(80);
      FinalLocked      : abap_boolean;
      // Süresi dolmamış açık OnlyOffice oturumu var
      EditSession      : abap_boolean;
      // DOCX XLSX PPTX PDF IMAGE OTHER
      FileKind         : abap.char(5);
      PendingChanges   : abap.int4;
      CanEdit          : abap_boolean;
      InFinalFlow      : abap_boolean;
}
