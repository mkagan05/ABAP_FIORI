@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub change request deciders'
// Talep kararı (plan M6 Ruling 4): sahip birimin yöneticisi ya da belgede CH.
define view entity ZI_DH_QDecider
  as select from zdh_qdoc as Q
    inner join   zdh_org  as Org on Org.org_id = Q.org_id
{
  key Q.qdoc_id   as QdocId,
  key Org.manager as Uname
}
where Org.manager <> ''
union
  select from ZI_DH_QDocCh as Ch
{
  key Ch.QdocId as QdocId,
  key Ch.Uname  as Uname
}
