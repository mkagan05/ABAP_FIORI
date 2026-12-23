@EndUserText.label: 'DocHub review version list'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// İnceleme ekranının sürüm listesi (plan M4 Ruling 7): ara sürümler yalnız belgede CH hakkı
// olana (ZC_DH_DocVersion DCL'iyle aynı kural); etiketsiz eski sürüm v<VerNo>.
define custom entity ZC_DH_CollabVersion
{
  key DocId          : sysuuid_x16;
  key VerNo          : abap.int4;
      VerLabel       : abap.char(10);
      IsInterim      : abap_boolean;
      IsLocked       : abap_boolean;
      IsCurrent      : abap_boolean;
      Note           : abap.char(255);
      FileName       : abap.char(255);
      UploadedBy     : syuname;
      UploadedByName : abap.char(80);
      UploadedAt     : timestampl;
}
