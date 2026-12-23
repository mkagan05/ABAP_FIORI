@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub user full name'
// USER_ADDR bir DDIC veritabanı görünümüdür ve view entity'nin veri kaynağı olamaz; burada aynı birleştirme
// (USR21 + ADRP, geçerli kişi satırı) tablolar üzerinden kurulur. Alan adları USER_ADDR ile aynıdır.
define view entity ZI_DH_UserAddr
  as select from    usr21 as Usr
    left outer join adrp  as Pers on  Pers.persnumber = Usr.persnumber
                                  and Pers.date_from  = '00010101'
                                  and Pers.nation     = ''
{
  key Usr.bname      as bname,
      Pers.name_text as name_textc
}
