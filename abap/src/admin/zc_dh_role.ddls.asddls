@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Role'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Role
  provider contract transactional_query
  as projection on ZR_DH_Role
{
  key RoleId,
      Code,
      LocalLastChanged,
      LastChanged,
      _RolePerm : redirected to composition child ZC_DH_RolePerm,
      _RoleTx : redirected to composition child ZC_DH_RoleTx,
      _RoleApp : redirected to composition child ZC_DH_RoleApp,
      _FieldRule : redirected to composition child ZC_DH_FieldRule
}
