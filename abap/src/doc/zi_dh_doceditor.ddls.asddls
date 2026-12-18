@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub documents a user may change'
// Belge × kullanıcı: belgenin birimi ve türü için CH izni ve yeterli gizlilik seviyesi; ya da
// süresi dolmamış "Düzenleyebilir" (E) belgeye özel izin (zcl_dh_auth=>can_doc 'CH'; gizlilik seviyesi
// ZI_DH_DocVisible'daki gibi aranır).
// Ara sürümlerin görünürlüğü buna bağlanır (plan M4 Ruling 7); klasör engeli ZI_DH_DocVisible'da kalır.
define view entity ZI_DH_DocEditor
  as select from zdh_doc         as Doc
    inner join   ZI_DH_UserScope as Scope on  Scope.OrgId     =  Doc.org_id
                                          and Scope.Action    =  'CH'
                                          and Scope.ConfLevel >= Doc.conf_level
                                          and ( Scope.Doctype = Doc.doctype or Scope.Doctype = '*' )
{
  key Doc.doc_id  as DocId,
  key Scope.Uname as Uname
}
union
  select from       zdh_doc_grant as DocGrant
    left outer join zdh_user_lock as UserLock on UserLock.uname = DocGrant.uname
{
  key DocGrant.doc_id as DocId,
  key DocGrant.uname  as Uname
}
where DocGrant.valid_to >= $session.system_date
  and DocGrant.perm     =  'E'
  and UserLock.uname    is null
