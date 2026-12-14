@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Folder'
define root view entity ZR_DH_Folder
  as select from zdh_folder
  composition [0..*] of ZR_DH_FolderAcl as _FolderAcl
  composition [0..*] of ZR_DH_FolderTx as _FolderTx
{
  key folder_id          as FolderId,
      parent_id          as ParentId,
      tpl_id             as TplId,
      org_id             as OrgId,
      code               as Code,
      lvl_seq            as LvlSeq,
      meta               as Meta,
      no_inherit         as NoInherit,
      _FolderAcl,
      _FolderTx
}
