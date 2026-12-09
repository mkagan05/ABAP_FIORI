@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Document relation'
define root view entity ZR_DH_DocRelation
  as select from zdh_doc_rel
  association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId
{
  key doc_id             as DocId,
  key rel_doc_id         as RelDocId,
      rel_kind           as RelKind,
      created_by         as CreatedBy,
      created_at         as CreatedAt,
      _Visible
}
