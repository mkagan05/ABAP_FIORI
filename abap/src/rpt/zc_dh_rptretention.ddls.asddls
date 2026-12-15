@EndUserText.label: 'DocHub report: retention due'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Saklama süresi dolacak belgeler, beş yıl. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptRetention
{
  key CalYear   : abap.numc(4);
  key Doctype   : zdh_doctype;
      Destroy   : abap.int4;
      Review    : abap.int4;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
}
