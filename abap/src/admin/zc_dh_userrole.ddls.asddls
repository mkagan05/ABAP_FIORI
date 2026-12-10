@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'User role assignment'
@Metadata.allowExtensions: true
define root view entity ZC_DH_UserRole
  provider contract transactional_query
  as projection on ZR_DH_UserRole
{
  key Uname,
  key RoleId,
  key OrgId,
      InclSub,
      ConfLevel,
      Scope,
      ValidFrom,
      ValidTo,
      LocalLastChanged,
      LastChanged
}
