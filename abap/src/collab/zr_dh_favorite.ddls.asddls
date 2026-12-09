@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Favorite'
define root view entity ZR_DH_Favorite
  as select from zdh_fav
{
  key uname              as Uname,
  key doc_id             as DocId,
      created_at         as CreatedAt
}
