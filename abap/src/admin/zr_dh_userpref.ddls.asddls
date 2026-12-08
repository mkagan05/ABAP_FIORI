@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'User preference'
define root view entity ZR_DH_UserPref
  as select from zdh_user_pref
{
  key uname              as Uname,
      lang               as Lang,
      default_folder     as DefaultFolder,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
