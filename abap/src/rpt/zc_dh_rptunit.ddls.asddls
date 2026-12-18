@EndUserText.label: 'DocHub report: unit'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Sektör > birim: dönem içi ve son ay. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptUnit
{
  key SectorId   : sysuuid_x16;
  key OrgId      : sysuuid_x16;
      SectorText : zdh_text;
      OrgText    : zdh_text;
      DocCount   : abap.int4;
      MonthCount : abap.int4;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      Doctype     : zdh_doctype;
}
