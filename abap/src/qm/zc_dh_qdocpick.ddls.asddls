@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub documents to link'
@Search.searchable: true
// Kontrollü dokümana bağlanacak belge seçimi: görünen, çöp kutusunda olmayan belgeler.
define view entity ZC_DH_QDocPick
  as select from zdh_doc
  association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId
{
      @Search.defaultSearchElement: true
  key doc_id  as DocId,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      title   as Title,
      doctype as Doctype,
      org_id  as OrgId,
      _Visible
}
where trashed_at = 0
