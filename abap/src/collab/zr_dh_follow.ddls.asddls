@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Follow'
define root view entity ZR_DH_Follow
  as select from zdh_follow
{
  key uname              as Uname,
  key obj_kind           as ObjKind,
  key obj_id             as ObjId,
      created_at         as CreatedAt
}
