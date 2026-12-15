@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document index value'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocIndex
  as projection on ZR_DH_DocIndex
{
  key DocId,
      @ObjectModel.text.element: ['FieldText']
  key Fieldname,
      _FieldText.Text as FieldText,
      Doctype,
      ValueC,
      ValueN,
      ValueD,
      ValueStr,
      // 1 salt okunur; 2 ve 3 (maskele, gizle) satırlar DCL ile verilmez.
      _Rule.Rnk as RuleRank,
      _Document : redirected to parent ZC_DH_Document,
      _FieldText
}
