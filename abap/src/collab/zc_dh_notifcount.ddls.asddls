@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub unread notifications'
// Zil rozeti: okunmamış bildirim sayısı (satır yoksa 0).
define view entity ZC_DH_NotifCount
  as select from zdh_notif
{
  key uname    as Uname,
      count(*) as Unread
}
where is_read = ''
group by uname
