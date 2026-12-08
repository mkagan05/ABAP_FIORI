@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Folder text'
define view entity ZR_DH_FolderTx
  as select from zdh_foldert
  association to parent ZR_DH_Folder as _Folder on $projection.FolderId = _Folder.FolderId
{
  key folder_id          as FolderId,
  key lang               as Lang,
      text               as Text,
      _Folder
}
