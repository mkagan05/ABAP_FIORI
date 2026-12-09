@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dashboard layout'
define root view entity ZR_DH_Dash
  as select from zdh_dash
{
  key uname              as Uname,
      hidden             as Hidden,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
