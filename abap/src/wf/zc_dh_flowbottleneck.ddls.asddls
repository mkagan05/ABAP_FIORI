@EndUserText.label: 'DocHub flow bottleneck by step'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_WF'
// Akış izleme (yalnız yönetici; diğerlerine boş). Hesap: ZCL_DH_WF_STAT.
define custom entity ZC_DH_FlowBottleneck
{
  key StepName : zdh_text;
      OnTime   : abap.int4;
      Risk     : abap.int4;
      Late     : abap.int4;
}
