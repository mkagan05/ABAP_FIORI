@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document version'
// Content yalnız yükleme aktarımı içindir: kaydetmede saklama yerine yazılır ve boşaltılır
// (saklama hatasında geçici olarak tabloda kalır, StorageId boş).
define view entity ZR_DH_DocVersion
  as select from zdh_doc_ver
  association to parent ZR_DH_Document as _Document on $projection.DocId = _Document.DocId
{
  key doc_id      as DocId,
  key ver_no      as VerNo,
      file_name   as FileName,
      @Semantics.mimeType: true
      mime        as Mime,
      file_size   as FileSize,
      sha256      as Sha256,
      repo_id     as RepoId,
      storage_id  as StorageId,
      // Edm.Binary (base64): ilk sürüm belgeyle aynı derin oluşturmada gelir; okuma ZC_DH_VersionContent akışıyla
      content     as Content,
      dup_reason  as DupReason,
      uploaded_by as UploadedBy,
      uploaded_at as UploadedAt,
      // Sürüm etiketi (plan M4 Ruling 7): boşsa arayüz v<VerNo> gösterir
      ver_label   as VerLabel,
      is_interim  as IsInterim,
      is_locked   as IsLocked,
      note        as Note,
      _Document
}
