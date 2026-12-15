@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub quality documents visible to a user'
// Kontrollü doküman × kullanıcı (plan M6 Ruling 4): bağlı belge görünürse; yürürlükten kalkmış (W)
// doküman yalnız belgede CH yetkisi olana. DCL'ler bu görünüme _Visible ilişkisiyle bağlanır.
define view entity ZI_DH_QDocVisible
  as select from zdh_qdoc         as Q
    inner join   ZI_DH_DocVisible as Vis on Vis.DocId = Q.doc_id
{
  key Q.qdoc_id as QdocId,
  key Vis.Uname as Uname
}
where Q.status <> 'W'
union
  select from ZI_DH_QDocCh as Ch
{
  key Ch.QdocId as QdocId,
  key Ch.Uname  as Uname
}
