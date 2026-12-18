@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Index field text'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocTypeFieldTx
  as projection on ZR_DH_DocTypeFieldTx
{
  key Doctype,
  key Fieldname,
  key Lang,
      Text,
      _DocType : redirected to parent ZC_DH_DocType
}
