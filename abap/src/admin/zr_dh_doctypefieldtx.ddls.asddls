@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Index field text'
define view entity ZR_DH_DocTypeFieldTx
  as select from zdh_dtfldt
  association to parent ZR_DH_DocType as _DocType on $projection.Doctype = _DocType.Doctype
{
  key doctype            as Doctype,
  key fieldname          as Fieldname,
  key lang               as Lang,
      text               as Text,
      _DocType
}
