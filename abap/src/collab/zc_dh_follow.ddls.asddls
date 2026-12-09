@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Follow'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Follow
  provider contract transactional_query
  as projection on ZR_DH_Follow
{
  key Uname,
  key ObjKind,
  key ObjId,
      CreatedAt
}
