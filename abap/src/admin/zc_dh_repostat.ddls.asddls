@EndUserText.label: 'DocHub repository statistics'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Depo başına belge, bayt, son 30 günün büyümesi (%), belge türü sayısı ve sunucu durumu.
define custom entity ZC_DH_RepoStat
{
  key RepoId       : zdh_repo_id;
      Descr        : zdh_text;
      ServerId     : abap.char(20);
      SecMode      : abap.char(1);
      ServerStatus : abap.char(1);
      Docs         : abap.int4;
      Bytes        : abap.int8;
      Growth       : abap.dec(10,2);
      Doctypes     : abap.int4;
}
