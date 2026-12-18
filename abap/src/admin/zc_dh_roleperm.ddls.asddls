@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role permission'
@Metadata.allowExtensions: true
define view entity ZC_DH_RolePerm
  as projection on ZR_DH_RolePerm
{
  key RoleId,
  key Doctype,
  key Action,
      _Role : redirected to parent ZC_DH_Role
}
