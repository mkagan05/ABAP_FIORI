@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Document type text'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocTypeTx
  as projection on ZR_DH_DocTypeTx
{
  key Doctype,
  key Lang,
      Text,
      _DocType : redirected to parent ZC_DH_DocType
}
