@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Dashboard layout'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Dash
  provider contract transactional_query
  as projection on ZR_DH_Dash
{
  key Uname,
      Hidden,
      LocalLastChanged,
      LastChanged
}
