@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Document relation'
@Metadata.allowExtensions: true
define root view entity ZC_DH_DocRelation
  provider contract transactional_query
  as projection on ZR_DH_DocRelation
{
  key DocId,
  key RelDocId,
      RelKind,
      CreatedBy,
      CreatedAt,
      _Visible
}
