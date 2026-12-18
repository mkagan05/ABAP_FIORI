@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub registry permissions per user'
// C3 (M7a Ruling 5): kişinin geçerli ve kilitsiz rol atamalarındaki evrak (REG) izinleri, rollerin birleşimi.
// SeeConf = G "Gizli evrakı görür", SeeAll = A "Tüm birimlerin evrakını görür" (1/0). Hiçbir rolünde REG satırı
// olmayan kişi burada satır almaz; ZI_DH_RegVisible onun için eski (M5) kuralı uygular.
define view entity ZI_DH_UserRegApp
  as select from    zdh_user_role as UserRole
    inner join      zdh_role_app  as App  on  App.role_id = UserRole.role_id
                                          and App.area    = 'REG'
    left outer join zdh_user_lock as Lock on Lock.uname = UserRole.uname
{
  key UserRole.uname                                                         as Uname,
      cast( max( case when App.code = 'G' then 1 else 0 end ) as abap.int4 ) as SeeConf,
      cast( max( case when App.code = 'A' then 1 else 0 end ) as abap.int4 ) as SeeAll
}
where ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
  and Lock.uname is null
group by UserRole.uname
