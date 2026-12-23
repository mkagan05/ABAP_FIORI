@EndUserText.label: 'DocHub flows started and completed'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_WF'
// Akış izleme (yalnız yönetici; diğerlerine boş). Hesap: ZCL_DH_WF_STAT.
define custom entity ZC_DH_FlowDaily
{
  key StatDate  : abap.dats;
      Started   : abap.int4;
      Completed : abap.int4;
}
