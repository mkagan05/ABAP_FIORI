@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document business object link'
define view entity ZC_DH_DocObject
  as projection on ZR_DH_DocObject
{
  key DocId,
  key BoType,
  key BoKey,
      _Document : redirected to parent ZC_DH_Document
}
