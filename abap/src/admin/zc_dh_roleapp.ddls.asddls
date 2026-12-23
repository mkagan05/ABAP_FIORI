@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role application permission'
@Metadata.allowExtensions: true
define view entity ZC_DH_RoleApp
  as projection on ZR_DH_RoleApp
{
  key RoleId,
  key Area,
  key Code,
      Value,
      _Role : redirected to parent ZC_DH_Role
}
