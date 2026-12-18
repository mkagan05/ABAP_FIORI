@EndUserText.label: 'DocHub report: index quality'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Tür başına zorunlu indeksi eksik etkin belge. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptQuality
{
  key Doctype   : zdh_doctype;
      DocCount  : abap.int4;
      Missing   : abap.int4;
      Ratio     : abap.dec(7,2);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
}
