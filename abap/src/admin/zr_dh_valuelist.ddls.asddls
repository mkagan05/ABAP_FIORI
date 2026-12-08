@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value list'
define root view entity ZR_DH_ValueList
  as select from zdh_vlist
  composition [0..*] of ZR_DH_ValueListValue as _ValueListValue
  composition [0..*] of ZR_DH_ValueListTx as _ValueListTx
{
  key vlist              as Vlist,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _ValueListValue,
      _ValueListTx
}
