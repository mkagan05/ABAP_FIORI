@EndUserText.label: 'DocHub report: access heatmap'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Gün (1 = Pazartesi) × saat erişim. Yalnız yönetici. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptActivity
{
  key Weekday   : abap.int1;
  key HourOfDay : abap.int1;
      Views     : abap.int4;
      Downloads : abap.int4;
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
