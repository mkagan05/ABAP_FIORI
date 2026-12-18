@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value text'
@Metadata.allowExtensions: true
define view entity ZC_DH_ValueListTx
  as projection on ZR_DH_ValueListTx
{
  key Vlist,
  key ValCode,
  key Lang,
      Text,
      _ValueList : redirected to parent ZC_DH_ValueList
}
