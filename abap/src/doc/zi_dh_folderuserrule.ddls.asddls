@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folder rules per user'
// ZDH_FOLDER_EFF satırlarını kullanıcıya indirger: kullanıcı satırları doğrudan,
// rol satırları rolün atandığı her kullanıcıya.
define view entity ZI_DH_FolderUserRule
  as select from zdh_folder_eff as Eff
{
  key Eff.folder_id                                  as FolderId,
  key Eff.principal                                  as Principal,
  key Eff.principal_kind                             as Kind,
      case Eff.blocked when 'X' then 1 else 0 end    as UserBlock,
      1                                              as UserRule,
      0                                              as RoleBlock,
      0                                              as RoleAllow
}
where Eff.principal_kind = 'U'
union all
  select from  zdh_folder_eff as Eff
    inner join zdh_role       as Role     on Role.code = Eff.principal
    inner join zdh_user_role  as UserRole on UserRole.role_id = Role.role_id
{
  key Eff.folder_id                                  as FolderId,
  key cast( UserRole.uname as zdh_principal )        as Principal,
  key Eff.principal_kind                             as Kind,
      0                                              as UserBlock,
      0                                              as UserRule,
      case Eff.blocked when 'X' then 1 else 0 end    as RoleBlock,
      case Eff.blocked when 'X' then 0 else 1 end    as RoleAllow
}
where Eff.principal_kind = 'R'
