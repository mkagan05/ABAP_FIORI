@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role text'
@Metadata.allowExtensions: true
define view entity ZC_DH_RoleTx
  as projection on ZR_DH_RoleTx
{
  key RoleId,
  key Lang,
      Text,
      Descr,
      _Role : redirected to parent ZC_DH_Role
}
