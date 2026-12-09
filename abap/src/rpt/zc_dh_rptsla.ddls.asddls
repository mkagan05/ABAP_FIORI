@EndUserText.label: 'DocHub report: workflow SLA'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Dönemde biten görevler adım başına: ortalama, SLA, gecikme oranı. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptSla
{
  key StepName  : zdh_text;
      AvgHours  : abap.dec(11,1);
      SlaHours  : abap.int4;
      LatePct   : abap.dec(7,1);
      Done      : abap.int4;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      Doctype     : zdh_doctype;
}
