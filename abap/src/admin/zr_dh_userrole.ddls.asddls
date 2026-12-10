@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'User role assignment'
define root view entity ZR_DH_UserRole
  as select from zdh_user_role
{
  key uname              as Uname,
  key role_id            as RoleId,
  key org_id             as OrgId,
      incl_sub           as InclSub,
      conf_level         as ConfLevel,
      scope              as Scope,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
