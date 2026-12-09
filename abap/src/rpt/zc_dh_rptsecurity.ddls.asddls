@EndUserText.label: 'DocHub report: access denials'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Ay başına erişim reddi. Yalnız yönetici. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptSecurity
{
  key Month     : abap.numc(6);
      Denied    : abap.int4;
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
