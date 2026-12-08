@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document folder link'
define view entity ZR_DH_DocFolder
  as select from zdh_folder_doc
  association to parent ZR_DH_Document as _Document   on $projection.DocId = _Document.DocId
  association [0..1] to ZI_DH_FolderText as _FolderText on $projection.FolderId = _FolderText.FolderId
{
  key doc_id    as DocId,
  key folder_id as FolderId,
      _Document,
      _FolderText
}
