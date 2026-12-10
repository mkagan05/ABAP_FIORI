@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user authorization scope'
// Kullanıcı × belge türü × işlem × birim × en yüksek gizlilik. Kapsam türleri, geçerlilik ve kilit
// ZI_DH_RoleCover'da (M7a Ruling 3). Parametresizdir: tüketen görünüm/sınıf kullanıcıya göre süzer.
define view entity ZI_DH_UserScope
  as select from ZI_DH_RoleCover as Cover
    inner join   zdh_role_perm   as Perm on Perm.role_id = Cover.RoleId
{
  key Cover.Uname            as Uname,
  key Perm.doctype           as Doctype,
  key Perm.action            as Action,
  key Cover.OrgId            as OrgId,
      max( Cover.ConfLevel ) as ConfLevel
}
group by Cover.Uname, Perm.doctype, Perm.action, Cover.OrgId
