@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub effective field rule per user'
// M7a Ruling 6: kişi × belge türü × alan için rollerdeki alan kuralı. Rnk 1 salt okunur (R), 2 maskele (M), 3 gizle (H);
// en kısıtsız kural (en küçük Rnk) seçilir. Kural yalnız RuleRoles = Roles iken geçerlidir: kişinin kuralı
// olmayan bir rolü alanı serbest bırakır (ZCL_DH_AUTH->field_rule ile aynı). '*' türündeki kural her türe uygulanır.
define view entity ZI_DH_UserFieldRule
  as select from zdh_user_role       as UserRole
    inner join   zdh_fld_rule        as FldRule on FldRule.role_id = UserRole.role_id
    inner join   zdh_dtype           as DType on  DType.doctype = FldRule.doctype
                                             or FldRule.doctype  = '*'
    inner join   ZI_DH_UserRoleCount as Cnt   on Cnt.Uname = UserRole.uname
{
  key UserRole.uname                                           as Uname,
  key DType.doctype                                            as Doctype,
  key FldRule.fieldname                                           as Fieldname,
      Cnt.Roles                                                as Roles,
      count( distinct UserRole.role_id ) as RuleRoles,
      cast( min( case FldRule.fld_rule when 'R' then 1
                                when 'M' then 2
                                else 3 end ) as abap.int4 )   as Rnk
}
where ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
group by UserRole.uname, DType.doctype, FldRule.fieldname, Cnt.Roles
