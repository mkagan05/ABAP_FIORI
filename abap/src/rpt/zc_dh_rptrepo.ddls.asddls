@EndUserText.label: 'DocHub report: repository usage'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Depo başına belge, bayt ve son ayın büyümesi. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptRepo
{
  key RepoId    : zdh_repo_id;
      DocCount  : abap.int4;
      Bytes     : abap.int8;
      GrowthPct : abap.dec(5,1);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      Doctype     : zdh_doctype;
}
