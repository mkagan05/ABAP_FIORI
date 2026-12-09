@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Tag'
define root view entity ZR_DH_Tag
  as select from zdh_tag
  association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId
{
  key doc_id             as DocId,
  key tag                as Tag,
      created_by         as CreatedBy,
      created_at         as CreatedAt,
      _Visible
}
