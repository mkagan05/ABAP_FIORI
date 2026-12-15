@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub quality documents a user maintains'
// Kontrollü doküman × kullanıcı (plan M6 Ruling 4): bağlı belgenin birimi ve türü için CH ve yeterli
// gizlilik seviyesi; ya da belgeye özel düzenleme izni (E). Yürürlükten kalkmış doküman yalnız bunlara görünür.
define view entity ZI_DH_QDocCh
  as select from zdh_qdoc        as Q
    inner join   zdh_doc         as Doc   on Doc.doc_id = Q.doc_id
    inner join   ZI_DH_UserScope as Scope on  Scope.OrgId     =  Doc.org_id
                                          and Scope.Action    =  'CH'
                                          and Scope.ConfLevel >= Doc.conf_level
                                          and ( Scope.Doctype = Doc.doctype or Scope.Doctype = '*' )
{
  key Q.qdoc_id   as QdocId,
  key Scope.Uname as Uname
}
union
  select from zdh_qdoc      as Q
    inner join zdh_doc_grant as DocGrant on DocGrant.doc_id = Q.doc_id
    left outer join zdh_user_lock as UserLock on UserLock.uname = DocGrant.uname
{
  key Q.qdoc_id      as QdocId,
  key DocGrant.uname as Uname
}
where DocGrant.perm     =  'E'
  and DocGrant.valid_to >= $session.system_date
  and UserLock.uname    is null
