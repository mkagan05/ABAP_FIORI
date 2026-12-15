@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub registry entries visible to a user'
// Evrak × kullanıcı (plan M5 Ruling 6): havale biriminde evrak türü için RD ve yeterli gizlilik seviyesi;
// ayrıca sorumlu kişi ve kaydeden. ZC_DH_Registry'nin DCL'i bu görünüme _Visible ilişkisiyle bağlanır.
// C3 (M7a Ruling 5): rollerinde evrak (REG) izni satırı olan kişide (ZI_DH_UserRegApp) gizli (2+) evrak için
// G gerekir; A kapsam dışı birimlerin evrakını da açar (türde RD ve gizlilik seviyesi yine aranır).
// REG satırı olmayan kişide eski kural değişmez.
define view entity ZI_DH_RegVisible
  as select from    zdh_reg          as Reg
    inner join      ZI_DH_UserScope  as Scope on  Scope.OrgId     =  Reg.org_id
                                              and Scope.Action    =  'RD'
                                              and Scope.ConfLevel >= Reg.conf_level
    left outer join ZI_DH_UserRegApp as App   on  App.Uname = Scope.Uname
{
  key Reg.reg_id  as RegId,
  key Scope.Uname as Uname
}
where ( ( Reg.dir = 'I' and Scope.Doctype = 'ZEV_IN' )
     or ( Reg.dir = 'O' and Scope.Doctype = 'ZEV_OUT' )
     or Scope.Doctype = '*' )
  and ( App.Uname is null or App.SeeConf = 1 or Reg.conf_level < '2' )
union
  select from zdh_reg          as Reg
    inner join ZI_DH_UserScope  as Scope on  Scope.Action    =  'RD'
                                         and Scope.ConfLevel >= Reg.conf_level
    inner join ZI_DH_UserRegApp as App   on  App.Uname  = Scope.Uname
                                         and App.SeeAll = 1
{
  key Reg.reg_id  as RegId,
  key Scope.Uname as Uname
}
where ( ( Reg.dir = 'I' and Scope.Doctype = 'ZEV_IN' )
     or ( Reg.dir = 'O' and Scope.Doctype = 'ZEV_OUT' )
     or Scope.Doctype = '*' )
  and ( App.SeeConf = 1 or Reg.conf_level < '2' )
union
  select from zdh_reg as Reg
{
  key Reg.reg_id as RegId,
  key Reg.resp   as Uname
}
where Reg.resp <> ''
union
  select from zdh_reg as Reg
{
  key Reg.reg_id     as RegId,
  key Reg.created_by as Uname
}
where Reg.created_by <> ''
