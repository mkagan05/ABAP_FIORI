@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Field restriction'
@Metadata.allowExtensions: true
define view entity ZC_DH_FieldRule
  as projection on ZR_DH_FieldRule
{
  key RoleId,
  key Doctype,
  key Fieldname,
      RuleCode,
      _Role : redirected to parent ZC_DH_Role
}
