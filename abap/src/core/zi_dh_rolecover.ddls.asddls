@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub org units covered by a role assignment'
// M7a Ruling 3: rol atamasının kapsadığı birimler. Dört dal: B (birim + INCL_SUB; boş kapsam eski kayıt),
// O (ana birim ve altı), S (ana birimin üst düzeyi ve altı), A (tüm birimler). Yalnız geçerlilik içindeki
// atamalar; DocHub'da kilitli kişi hiç satır almaz. Ana birimi olmayan kişide O ve S satır vermez.
// Belge yetkisi (ZI_DH_UserScope), erişim listesi, akış rol ataması ve kalite dağıtımı bunu okur.
define view entity ZI_DH_RoleCover
  as select from zdh_user_role as UserRole
    inner join   zdh_org_flat  as Flat on Flat.ancestor_id = UserRole.org_id
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname      as Uname,
  key UserRole.role_id    as RoleId,
  key Flat.org_id         as OrgId,
      UserRole.conf_level as ConfLevel,
      UserRole.scope      as Scope
}
where ( UserRole.scope = 'B' or UserRole.scope = '' )
  and ( UserRole.incl_sub = 'X' or Flat.depth = 0 )
  and ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
union
  select from zdh_user_role as UserRole
    inner join zdh_user      as Home on Home.uname = UserRole.uname
    inner join zdh_org_flat  as Flat on Flat.ancestor_id = Home.org_id
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname      as Uname,
  key UserRole.role_id    as RoleId,
  key Flat.org_id         as OrgId,
      UserRole.conf_level as ConfLevel,
      UserRole.scope      as Scope
}
where UserRole.scope = 'O'
  and ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
union
  select from zdh_user_role as UserRole
    inner join zdh_user      as Home on Home.uname = UserRole.uname
    inner join zdh_org       as Unit on Unit.org_id = Home.org_id
    inner join zdh_org_flat  as Flat on Flat.ancestor_id = Unit.parent_id
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname      as Uname,
  key UserRole.role_id    as RoleId,
  key Flat.org_id         as OrgId,
      UserRole.conf_level as ConfLevel,
      UserRole.scope      as Scope
}
where UserRole.scope = 'S'
  and ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
union
  // Kendi sektörü, kullanıcının birimi en üst düzeydeyse (üst birimi yok): sektör kendi birimidir.
  select from zdh_user_role as UserRole
    inner join zdh_user      as Home on Home.uname = UserRole.uname
    inner join zdh_org       as Unit on Unit.org_id = Home.org_id
    inner join zdh_org_flat  as Flat on Flat.ancestor_id = Unit.org_id
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname      as Uname,
  key UserRole.role_id    as RoleId,
  key Flat.org_id         as OrgId,
      UserRole.conf_level as ConfLevel,
      UserRole.scope      as Scope
}
where UserRole.scope = 'S'
  and Unit.parent_id = hextobin( '00000000000000000000000000000000' )
  and ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
union
  select from zdh_user_role as UserRole
    inner join ZI_DH_OrgAll  as AllOrg on AllOrg.Scope = UserRole.scope
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname      as Uname,
  key UserRole.role_id    as RoleId,
  key AllOrg.OrgId        as OrgId,
      UserRole.conf_level as ConfLevel,
      UserRole.scope      as Scope
}
where UserRole.scope = 'A'
  and ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
