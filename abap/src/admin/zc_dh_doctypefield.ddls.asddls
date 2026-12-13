@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Index field'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocTypeField
  as projection on ZR_DH_DocTypeField
{
  key Doctype,
  key Fieldname,
      Ftype,
      Flen,
      Required,
      Searchable,
      Facet,
      Vlist,
      Seq,
      SapSrc,
      _DocType : redirected to parent ZC_DH_DocType
}
