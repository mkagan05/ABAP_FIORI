@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'User lock'
define view entity ZR_DH_UserLock
  as select from zdh_user_lock
  association to parent ZR_DH_User as _User on $projection.Uname = _User.Uname
{
  key uname              as Uname,
      locked_by          as LockedBy,
      locked_at          as LockedAt,
      reason             as Reason,
      _User
}
