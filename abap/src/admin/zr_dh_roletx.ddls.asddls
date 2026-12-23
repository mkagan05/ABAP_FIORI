@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role text'
define view entity ZR_DH_RoleTx
  as select from zdh_rolet
  association to parent ZR_DH_Role as _Role on $projection.RoleId = _Role.RoleId
{
  key role_id            as RoleId,
  key lang               as Lang,
      text               as Text,
      descr              as Descr,
      _Role
}
