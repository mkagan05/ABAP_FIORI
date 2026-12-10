@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Organization unit'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Org
  provider contract transactional_query
  as projection on ZR_DH_Org
{
  key OrgId,
      ParentId,
      Code,
      Kind,
      Manager,
      CostCenter,
      CompCode,
      LocalLastChanged,
      LastChanged,
      _OrgTx : redirected to composition child ZC_DH_OrgTx
}
