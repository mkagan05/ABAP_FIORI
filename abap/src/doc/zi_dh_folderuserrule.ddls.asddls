@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub folder rules per user'
// ZDH_FOLDER_EFF satırlarını kullanıcıya indirger: kullanıcı satırları doğrudan,
// rol satırları rolü geçerli ve kilitsiz taşıyan her kullanıcıya (ZI_DH_RoleCover). M7d Ruling 8: klasörün
// birimi varsa rol kuralı yalnız o birimi kapsayan atamaya uygulanır (ZCL_DH_FOLDER_ACL_CALC=>is_blocked ile aynı).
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
  select from  zdh_folder_eff  as Eff
    inner join zdh_folder      as Folder on Folder.folder_id = Eff.folder_id
    inner join zdh_role        as Role   on Role.code = Eff.principal
    inner join ZI_DH_RoleCover as Cover  on Cover.RoleId = Role.role_id
{
  key Eff.folder_id                                  as FolderId,
  key cast( Cover.Uname as zdh_principal )           as Principal,
  key Eff.principal_kind                             as Kind,
      0                                              as UserBlock,
      0                                              as UserRule,
      case Eff.blocked when 'X' then 1 else 0 end    as RoleBlock,
      case Eff.blocked when 'X' then 0 else 1 end    as RoleAllow
}
where Eff.principal_kind = 'R'
  and ( Folder.org_id = hextobin( '00000000000000000000000000000000' ) or Folder.org_id = Cover.OrgId )
