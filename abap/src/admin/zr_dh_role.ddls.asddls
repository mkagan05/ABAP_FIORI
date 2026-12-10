@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role'
define root view entity ZR_DH_Role
  as select from zdh_role
  composition [0..*] of ZR_DH_RolePerm as _RolePerm
  composition [0..*] of ZR_DH_RoleTx as _RoleTx
  composition [0..*] of ZR_DH_RoleApp as _RoleApp
  composition [0..*] of ZR_DH_FieldRule as _FieldRule
{
  key role_id            as RoleId,
      code               as Code,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _RolePerm,
      _RoleTx,
      _RoleApp,
      _FieldRule
}
