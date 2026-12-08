@EndUserText.label: 'DocHub facet count'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_FACET'
// Arama ile aynı filtreler (IndexFilter dahil, süzülebilir alan olarak);
// sonuç: alan × değer × görünür belge sayısı (alan başına ilk 20).
define custom entity ZC_DH_FacetCount
{
  key Field       : zdh_techname;
  key Value       : abap.char(255);
      ValueText   : zdh_text;
      Cnt         : abap.int4;
      DocType     : zdh_doctype;
      FolderId    : sysuuid_x16;
      Status      : zdh_doc_status;
      IndexFilter : abap.sstring(1333);
}
