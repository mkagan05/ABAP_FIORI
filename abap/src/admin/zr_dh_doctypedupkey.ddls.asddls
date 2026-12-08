@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Duplicate key field'
define view entity ZR_DH_DocTypeDupKey
  as select from zdh_dupkey
  association to parent ZR_DH_DocType as _DocType on $projection.Doctype = _DocType.Doctype
{
  key doctype            as Doctype,
  key fieldname          as Fieldname,
      _DocType
}
