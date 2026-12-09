@EndUserText.label: 'DocHub who can access a document'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Kimler erişebilir (plan M3 Ruling 10): kişi × kaynak (R rol, G belgeye özel, A sistem yöneticisi).
define custom entity ZC_DH_DocAccess
{
  key DocId      : sysuuid_x16;
  key Uname      : syuname;
  key SourceKind : abap.char(1);
  key RoleId     : sysuuid_x16;
      UserName   : abap.char(80);
      // RD,UP,CH,DL,SH (hepsi = tüm eylemler)
      Actions    : abap.char(20);
      AllActions : abap_boolean;
      RoleName   : abap.char(80);
      // U kendi birimi, S alt birimlerle, A tümü
      Scope      : abap.char(1);
      ValidTo    : abap.dats;
}
