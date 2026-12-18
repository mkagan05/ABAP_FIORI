@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Saved search'
@Metadata.allowExtensions: true
define root view entity ZC_DH_SavedSearch
  provider contract transactional_query
  as projection on ZR_DH_SavedSearch
{
  key SrchId,
      Uname,
      Name,
      Criteria,
      Shared,
      CreatedAt
}
