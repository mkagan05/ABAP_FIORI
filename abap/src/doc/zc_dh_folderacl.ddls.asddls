@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Folder access rule'
@Metadata.allowExtensions: true
define view entity ZC_DH_FolderAcl
  as projection on ZR_DH_FolderAcl
{
  key FolderId,
  key PrincipalKind,
  key Principal,
  key Effect,
      Inherit,
      _Folder : redirected to parent ZC_DH_Folder
}
