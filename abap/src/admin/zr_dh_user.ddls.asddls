@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user'
define root view entity ZR_DH_User
  as select from zdh_user
  composition [0..*] of ZR_DH_UserLock as _UserLock
  association [0..1] to ZI_DH_UserInfo as _Info on _Info.Uname = $projection.Uname
{
  key uname              as Uname,
      org_id             as OrgId,
      title              as Title,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _UserLock,
      _Info
}
