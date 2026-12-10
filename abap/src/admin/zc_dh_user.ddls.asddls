@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub user'
@Metadata.allowExtensions: true
define root view entity ZC_DH_User
  provider contract transactional_query
  as projection on ZR_DH_User
{
  key Uname,
      OrgId,
      Title,
      LocalLastChanged,
      LastChanged,
      _Info.Name as Name,
      _Info.LastLogon as LastLogon,
      _Info.Lang as Lang,
      _Info.Locked as Locked,
      _Info.LockReason as LockReason,
      _Info,
      _UserLock : redirected to composition child ZC_DH_UserLock
}
