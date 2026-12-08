@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value'
@Metadata.allowExtensions: true
define view entity ZC_DH_ValueListValue
  as projection on ZR_DH_ValueListValue
{
  key Vlist,
  key ValCode,
      Seq,
      _ValueList : redirected to parent ZC_DH_ValueList
}
