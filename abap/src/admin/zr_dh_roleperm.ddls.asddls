@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role permission'
define view entity ZR_DH_RolePerm
  as select from zdh_role_perm
  association to parent ZR_DH_Role as _Role on $projection.RoleId = _Role.RoleId
{
  key role_id            as RoleId,
  key doctype            as Doctype,
  key action             as Action,
      _Role
}
