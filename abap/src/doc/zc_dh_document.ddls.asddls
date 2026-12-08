@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document'
@Metadata.allowExtensions: true
@ObjectModel.semanticKey: ['Title']
define root view entity ZC_DH_Document
  provider contract transactional_query
  as projection on ZR_DH_Document
{
  key DocId,
      @ObjectModel.text.element: ['DocTypeText']
      Doctype,
      _DocTypeText.Text as DocTypeText,
      Title,
      @ObjectModel.text.element: ['OrgText']
      OrgId,
      _OrgText.Text     as OrgText,
      ConfLevel,
      Status,
      CurVer,
      TrashedAt,
      CreatedBy,
      CreatedAt,
      ChangedBy,
      ChangedAt,
      LocalLastChanged,
      _Versions : redirected to composition child ZC_DH_DocVersion,
      _Index    : redirected to composition child ZC_DH_DocIndex,
      _Folders  : redirected to composition child ZC_DH_DocFolder,
      _Objects  : redirected to composition child ZC_DH_DocObject,
      _Visible,
      _DocTypeText,
      _OrgText
}
