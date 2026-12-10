@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub valid role count per user'
// M7a Ruling 6: kişinin bugün geçerli farklı rol sayısı; alan kuralının "en serbest" hesabında payda.
define view entity ZI_DH_UserRoleCount
  as select from zdh_user_role as UserRole
{
  key UserRole.uname                                           as Uname,
      cast( count( distinct UserRole.role_id ) as abap.int4 ) as Roles
}
where ( UserRole.valid_from <= $session.system_date or UserRole.valid_from = '00000000' )
  and ( UserRole.valid_to   >= $session.system_date or UserRole.valid_to   = '00000000' )
group by UserRole.uname
