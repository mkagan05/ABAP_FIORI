@EndUserText.label: 'DocHub report: access by user'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'
// Kişi başına erişim ve yükleme. Yalnız yönetici. Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.
define custom entity ZC_DH_RptActivityUser
{
  key Uname     : syuname;
      Name      : ad_namtext;
      Views     : abap.int4;
      Downloads : abap.int4;
      Uploads   : abap.int4;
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
