@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value list'
@Metadata.allowExtensions: true
define root view entity ZC_DH_ValueList
  provider contract transactional_query
  as projection on ZR_DH_ValueList
{
  key Vlist,
      LocalLastChanged,
      LastChanged,
      _ValueListValue : redirected to composition child ZC_DH_ValueListValue,
      _ValueListTx : redirected to composition child ZC_DH_ValueListTx
}
