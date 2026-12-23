@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folder rules per user aggregated'
define view entity ZI_DH_FolderUserAgg
  as select from ZI_DH_FolderUserRule
{
  key FolderId,
  key Principal,
      max( UserRule )  as HasUserRule,
      max( UserBlock ) as UserBlock,
      max( RoleAllow ) as RoleAllow,
      max( RoleBlock ) as RoleBlock
}
group by FolderId, Principal
