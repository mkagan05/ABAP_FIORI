@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user info'
// Kişi ekranı için salt okunur bilgiler: SAP tam adı, son giriş, arayüz dili, DocHub kilidi.
define view entity ZI_DH_UserInfo
  as select from    zdh_user      as Usr
    left outer join ZI_DH_UserAddr as Addr on Addr.bname = Usr.uname
    left outer join usr02         as Logon on Logon.bname = Usr.uname
    left outer join zdh_user_pref as Pref on Pref.uname = Usr.uname
    left outer join zdh_user_lock as Lck on Lck.uname = Usr.uname
{
  key Usr.uname       as Uname,
      Addr.name_textc as Name,
      Logon.trdat     as LastLogon,
      Pref.lang       as Lang,
      cast( case when Lck.uname is null then ' ' else 'X' end as abap_boolean preserving type ) as Locked,
      Lck.reason      as LockReason
}
