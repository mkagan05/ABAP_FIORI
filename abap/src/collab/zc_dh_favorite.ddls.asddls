@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Favorite'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Favorite
  provider contract transactional_query
  as projection on ZR_DH_Favorite
{
  key Uname,
  key DocId,
      CreatedAt
}
