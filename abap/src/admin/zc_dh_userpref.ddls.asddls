@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'User preference'
@Metadata.allowExtensions: true
define root view entity ZC_DH_UserPref
  provider contract transactional_query
  as projection on ZR_DH_UserPref
{
  key Uname,
      Lang,
      DefaultFolder,
      LocalLastChanged,
      LastChanged
}
