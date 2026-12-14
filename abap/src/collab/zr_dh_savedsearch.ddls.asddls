@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Saved search'
define root view entity ZR_DH_SavedSearch
  as select from zdh_saved_srch
{
  key srch_id            as SrchId,
      uname              as Uname,
      name               as Name,
      criteria           as Criteria,
      shared             as Shared,
      created_at         as CreatedAt
}
