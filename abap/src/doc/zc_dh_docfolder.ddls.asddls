@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document folder link'
define view entity ZC_DH_DocFolder
  as projection on ZR_DH_DocFolder
{
  key DocId,
      @ObjectModel.text.element: ['FolderText']
  key FolderId,
      _FolderText.Text as FolderText,
      _Document : redirected to parent ZC_DH_Document,
      _FolderText
}
