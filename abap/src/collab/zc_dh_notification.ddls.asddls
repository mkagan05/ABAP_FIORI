@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub notification'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Notification
  provider contract transactional_query
  as projection on ZR_DH_Notification
{
  key NotifId,
      Uname,
      Kind,
      Params,
      Link,
      CreatedAt,
      IsRead
}
