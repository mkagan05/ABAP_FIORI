@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document version'
@Metadata.allowExtensions: true
define view entity ZC_DH_DocVersion
  as projection on ZR_DH_DocVersion
{
  key DocId,
  key VerNo,
      FileName,
      Mime,
      FileSize,
      Sha256,
      RepoId,
      StorageId,
      Content,
      DupReason,
      UploadedBy,
      UploadedAt,
      VerLabel,
      IsInterim,
      IsLocked,
      Note,
      _Document : redirected to parent ZC_DH_Document
}
