@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value text'
define view entity ZR_DH_ValueListTx
  as select from zdh_vlistt
  association to parent ZR_DH_ValueList as _ValueList on $projection.Vlist = _ValueList.Vlist
{
  key vlist              as Vlist,
  key val_code           as ValCode,
  key lang               as Lang,
      text               as Text,
      _ValueList
}
