@EndUserText.label: 'DocHub report: monthly intake'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Ay × depo × tür belge girişi. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptVolume
{
  key Month     : abap.numc(6);
  key RepoId    : zdh_repo_id;
  key Doctype   : zdh_doctype;
      DocCount  : abap.int4;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
}
