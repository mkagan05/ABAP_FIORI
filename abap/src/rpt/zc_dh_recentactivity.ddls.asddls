@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub recent activity'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
// Belge denetim kayıtları, okuyanın görebildiği belgelerle sınırlı (erişim reddi hariç).
define view entity ZC_DH_RecentActivity
  as select from    zdh_audit        as Audit
    inner join      ZI_DH_DocVisible as Visible on Visible.DocId = Audit.obj_id
    inner join      zdh_doc          as Doc     on Doc.doc_id = Audit.obj_id
    left outer join user_addr        as Actor   on Actor.bname = Audit.uname
{
  key Audit.log_id      as LogId,
  key Visible.Uname     as Uname,
      Audit.ts          as Ts,
      Audit.uname       as Actor,
      Actor.name_textc  as ActorName,
      Audit.action      as Action,
      Audit.obj_id      as DocId,
      Doc.title         as Title,
      Doc.doctype       as Doctype
}
where Audit.obj_type = 'DOC'
  and Audit.action  <> 'DENY'
