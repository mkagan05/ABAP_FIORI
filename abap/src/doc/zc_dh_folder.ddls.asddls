@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Folder'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Folder
  provider contract transactional_query
  as projection on ZR_DH_Folder
{
  key FolderId,
      ParentId,
      TplId,
      OrgId,
      Code,
      LvlSeq,
      Meta,
      NoInherit,
      _FolderAcl : redirected to composition child ZC_DH_FolderAcl,
      _FolderTx : redirected to composition child ZC_DH_FolderTx
}
