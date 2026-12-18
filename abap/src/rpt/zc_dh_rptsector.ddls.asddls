@EndUserText.label: 'DocHub report: sector by type'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Sektör × tür (dönem içi). Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptSector
{
  key SectorId   : sysuuid_x16;
  key Doctype    : zdh_doctype;
      SectorText : zdh_text;
      DocCount   : abap.int4;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
}
