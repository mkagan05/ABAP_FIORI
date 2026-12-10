@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'User lock'
@Metadata.allowExtensions: true
define view entity ZC_DH_UserLock
  as projection on ZR_DH_UserLock
{
  key Uname,
      LockedBy,
      LockedAt,
      Reason,
      _User : redirected to parent ZC_DH_User
}
