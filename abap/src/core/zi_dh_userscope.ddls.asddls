@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user authorization scope'
// Kullanıcı × belge türü × işlem × birim (alt birimler incl_sub ile açılmış) × en yüksek gizlilik.
// Parametresizdir: tüm kullanıcılar; tüketen görünüm/sınıf kullanıcıya göre süzer.
define view entity ZI_DH_UserScope
  as select from zdh_user_role as UserRole
    inner join   zdh_role_perm as Perm on Perm.role_id = UserRole.role_id
    inner join   zdh_org_flat  as Flat on Flat.ancestor_id = UserRole.org_id
{
  key UserRole.uname              as Uname,
  key Perm.doctype                as Doctype,
  key Perm.action                 as Action,
  key Flat.org_id                 as OrgId,
      max( UserRole.conf_level )  as ConfLevel
}
where UserRole.incl_sub = 'X'
   or Flat.depth        = 0
group by UserRole.uname, Perm.doctype, Perm.action, Flat.org_id
