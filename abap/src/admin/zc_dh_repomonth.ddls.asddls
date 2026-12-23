@EndUserText.label: 'DocHub repository monthly growth'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Son 12 ay, sunucu başına o ay yüklenen bayt (büyüme grafiği; tahmin istemcide).
define custom entity ZC_DH_RepoMonth
{
  key ServerId : abap.char(20);
  key YearMonth : abap.char(6);
      Bytes    : abap.int8;
}
