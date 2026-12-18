@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Document type text'
define view entity ZR_DH_DocTypeTx
  as select from zdh_dtypet
  association to parent ZR_DH_DocType as _DocType on $projection.Doctype = _DocType.Doctype
{
  key doctype            as Doctype,
  key lang               as Lang,
      text               as Text,
      _DocType
}
