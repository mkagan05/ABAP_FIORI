@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Tag'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Tag
  provider contract transactional_query
  as projection on ZR_DH_Tag
{
  key DocId,
  key Tag,
      CreatedBy,
      CreatedAt,
      _Visible
}
