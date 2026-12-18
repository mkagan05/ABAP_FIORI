@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Duplicate key field'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocTypeDupKey
  as projection on ZR_DH_DocTypeDupKey
{
  key Doctype,
  key Fieldname,
      _DocType : redirected to parent ZC_DH_DocType
}
