@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Folder access rule'
define view entity ZR_DH_FolderAcl
  as select from zdh_folder_acl
  association to parent ZR_DH_Folder as _Folder on $projection.FolderId = _Folder.FolderId
{
  key folder_id          as FolderId,
  key principal_kind     as PrincipalKind,
  key principal          as Principal,
  key effect             as Effect,
      inherit            as Inherit,
      _Folder
}
