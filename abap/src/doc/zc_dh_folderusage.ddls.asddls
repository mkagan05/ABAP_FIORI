@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub folder usage'
// Klasör × kullanıcı: görünür etkin belge sayısı ve güncel sürümlerin toplam boyutu.
define view entity ZC_DH_FolderUsage
  as select from    zdh_folder_doc   as FolderDoc
    inner join      ZI_DH_DocVisible as Visible on Visible.DocId = FolderDoc.doc_id
    inner join      zdh_doc          as Doc     on Doc.doc_id = FolderDoc.doc_id
    left outer join zdh_doc_ver      as Ver     on  Ver.doc_id = Doc.doc_id
                                                and Ver.ver_no = Doc.cur_ver
{
  key FolderDoc.folder_id               as FolderId,
  key Visible.Uname                     as Uname,
      count( distinct FolderDoc.doc_id ) as DocCount,
      sum( Ver.file_size )              as TotalSize
}
where Doc.status = 'A'
group by FolderDoc.folder_id, Visible.Uname
