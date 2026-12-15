@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Field restriction'
define view entity ZR_DH_FieldRule
  as select from zdh_fld_rule
  association to parent ZR_DH_Role as _Role on $projection.RoleId = _Role.RoleId
{
  key role_id            as RoleId,
  key doctype            as Doctype,
  key fieldname          as Fieldname,
      fld_rule           as RuleCode,
      _Role
}
