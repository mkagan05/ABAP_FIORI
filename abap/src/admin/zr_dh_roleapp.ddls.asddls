@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role application permission'
define view entity ZR_DH_RoleApp
  as select from zdh_role_app
  association to parent ZR_DH_Role as _Role on $projection.RoleId = _Role.RoleId
{
  key role_id            as RoleId,
  key area               as Area,
  key code               as Code,
      value              as Value,
      _Role
}
