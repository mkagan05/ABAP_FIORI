@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role'
define root view entity ZR_DH_Role
  as select from zdh_role
  composition [0..*] of ZR_DH_RolePerm as _RolePerm
  composition [0..*] of ZR_DH_RoleTx as _RoleTx
{
  key role_id            as RoleId,
      code               as Code,
      _RolePerm,
      _RoleTx
}
