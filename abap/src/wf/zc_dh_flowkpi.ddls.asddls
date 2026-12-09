@EndUserText.label: 'DocHub flow monitor KPIs'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_WF'
// Akış izleme (yalnız yönetici; diğerlerine boş). Hesap: ZCL_DH_WF_STAT.
define custom entity ZC_DH_FlowKpi
{
  key Id           : abap.char( 1 );
      Open         : abap.int4;
      StartedToday : abap.int4;
      AvgHours     : abap.dec( 11, 1 );
      SlaPct       : abap.dec( 7, 1 );
      LateSteps    : abap.int4;
      TopLateStep  : zdh_text;
}
