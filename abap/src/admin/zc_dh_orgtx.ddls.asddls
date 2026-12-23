@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Org unit text'
@Metadata.allowExtensions: true
define view entity ZC_DH_OrgTx
  as projection on ZR_DH_OrgTx
{
  key OrgId,
  key Lang,
      Text,
      _Org : redirected to parent ZC_DH_Org
}
