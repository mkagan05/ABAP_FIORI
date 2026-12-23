@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user name (value help)'
@ObjectModel.resultSet.sizeCategory: #XS
@Search.searchable: true
// Görev devretme, vekâlet ve örnek devri için kullanıcı seçimi: SAP kullanıcı adı ve tam ad.
// Kilitli kullanıcılar listelenmez (USR02-UFLAG = 0).
define view entity ZI_DH_WfUserVH
  as select from ZI_DH_UserAddr as Addr
    inner join   usr02     as Logon on Logon.bname = Addr.bname
{
      @Search.defaultSearchElement: true
  key Addr.bname      as Uname,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      Addr.name_textc as Name
}
where Logon.uflag = 0
