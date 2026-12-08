@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document business object link'
// GOS bağlantısı: iş nesnesi türü (ör. BUS2081) ve anahtarı.
define view entity ZR_DH_DocObject
  as select from zdh_doc_obj
  association to parent ZR_DH_Document as _Document on $projection.DocId = _Document.DocId
{
  key doc_id  as DocId,
  key bo_type as BoType,
  key bo_key  as BoKey,
      _Document
}
