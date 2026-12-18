@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value'
define view entity ZR_DH_ValueListValue
  as select from zdh_vlistv
  association to parent ZR_DH_ValueList as _ValueList on $projection.Vlist = _ValueList.Vlist
{
  key vlist              as Vlist,
  key val_code           as ValCode,
      seq                as Seq,
      _ValueList
}
