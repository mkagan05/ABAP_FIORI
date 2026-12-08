@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Folder text'
@Metadata.allowExtensions: true
define view entity ZC_DH_FolderTx
  as projection on ZR_DH_FolderTx
{
  key FolderId,
  key Lang,
      Text,
      _Folder : redirected to parent ZC_DH_Folder
}
