@EndUserText.label: 'DocHub search result'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SEARCH'
// Filtreler: DocType eq, FolderId eq (alt klasörler dahil), Status eq (varsayılan A), $search.
// İndeks koşulları: IndexFilter parametresi, JSON [{"field","op":"EQ|CP|BT|GE|LE","low","high"}].
define custom entity ZC_DH_SearchResult
  with parameters
    IndexFilter : abap.sstring(1333)
{
  key DocId       : sysuuid_x16;
      DocType     : zdh_doctype;
      DocTypeText : zdh_text;
      Title       : abap.char(120);
      OrgId       : sysuuid_x16;
      OrgText     : zdh_text;
      FolderId    : sysuuid_x16;
      CurVer      : abap.int4;
      ChangedAt   : timestampl;
      Status      : zdh_doc_status;
}
