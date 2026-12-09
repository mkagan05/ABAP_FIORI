@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document unit manager'
// Belgenin biriminin yöneticisi: onay bekleyen paylaşımı yönetici görür ve karar verir (plan M3 Ruling 4).
define view entity ZI_DH_DocManager
  as select from zdh_doc as Doc
    inner join   zdh_org as Org on Org.org_id = Doc.org_id
{
  key Doc.doc_id  as DocId,
      Org.manager as Manager
}
