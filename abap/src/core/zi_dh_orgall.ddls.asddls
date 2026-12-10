@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub all org units (scope A)'
// "Tümü" kapsamı için: her birim sabit 'A' ile; ZI_DH_UserScopeRaw eşitlikle birleştirir (M7a Ruling 3).
define view entity ZI_DH_OrgAll
  as select from zdh_org
{
  key org_id                    as OrgId,
      cast( 'A' as zdh_scope )  as Scope
}
