@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folders blocked for a user'
// Spec §15.2: kullanıcı kuralı varsa o belirler; yoksa rollerinden biri engelliyorsa klasör engellidir
// (engel izinden önce gelir; ZCL_DH_FOLDER_ACL_CALC=>is_blocked ile aynı).
define view entity ZI_DH_FolderBlocked
  as select from ZI_DH_FolderUserAgg
{
  key FolderId,
  key Principal as Uname
}
where ( HasUserRule = 1 and UserBlock = 1 )
   or ( HasUserRule = 0 and RoleBlock = 1 )
