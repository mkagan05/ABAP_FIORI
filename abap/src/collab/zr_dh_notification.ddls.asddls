@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub notification'
// Uygulama içi bildirim (plan M3 Ruling 8): tür + parametreler (JSON dizi), metin istemcide kullanıcının dilinde.
define root view entity ZR_DH_Notification
  as select from zdh_notif
{
  key notif_id   as NotifId,
      uname      as Uname,
      kind       as Kind,
      params     as Params,
      link       as Link,
      created_at as CreatedAt,
      is_read    as IsRead
}
