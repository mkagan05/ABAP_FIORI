@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub documents visible to a user'
// Belge × kullanıcı: belgenin birimi ve türü için RD izni, gizlilik seviyesi yeterli ve
// (belge hiçbir klasörde değil ya da engellenmemiş en az bir klasörde).
// DCL'ler bu görünüme _Visible ilişkisiyle bağlanır.
define view entity ZI_DH_DocVisible
  as select from    zdh_doc         as Doc
    inner join      ZI_DH_UserScope as Scope     on  Scope.OrgId     =  Doc.org_id
                                                 and Scope.Action    =  'RD'
                                                 and Scope.ConfLevel >= Doc.conf_level
                                                 and ( Scope.Doctype = Doc.doctype or Scope.Doctype = '*' )
    left outer join zdh_folder_doc  as FolderDoc on  FolderDoc.doc_id = Doc.doc_id
{
  key Doc.doc_id  as DocId,
  key Scope.Uname as Uname
}
where FolderDoc.folder_id is null
union
  select from       zdh_doc             as Doc
    inner join      ZI_DH_UserScope     as Scope     on  Scope.OrgId     =  Doc.org_id
                                                     and Scope.Action    =  'RD'
                                                     and Scope.ConfLevel >= Doc.conf_level
                                                     and ( Scope.Doctype = Doc.doctype or Scope.Doctype = '*' )
    inner join      zdh_folder_doc      as FolderDoc on  FolderDoc.doc_id = Doc.doc_id
    left outer join ZI_DH_FolderBlocked as Blocked   on  Blocked.FolderId = FolderDoc.folder_id
                                                     and Blocked.Uname    = Scope.Uname
{
  key Doc.doc_id  as DocId,
  key Scope.Uname as Uname
}
where Blocked.FolderId is null
