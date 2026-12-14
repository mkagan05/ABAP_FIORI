@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document'
define root view entity ZR_DH_Document
  as select from zdh_doc
  composition [0..*] of ZR_DH_DocVersion  as _Versions
  composition [0..*] of ZR_DH_DocIndex    as _Index
  composition [0..*] of ZR_DH_DocFolder   as _Folders
  composition [0..*] of ZR_DH_DocObject   as _Objects
  association [0..*] to ZI_DH_DocVisible  as _Visible     on $projection.DocId = _Visible.DocId
  association [0..*] to ZI_DH_DocEditor   as _Editor      on $projection.DocId = _Editor.DocId
  association [0..1] to ZI_DH_DocTypeText as _DocTypeText on $projection.Doctype = _DocTypeText.Doctype
  association [0..1] to ZI_DH_OrgText     as _OrgText     on $projection.OrgId = _OrgText.OrgId
  association [0..1] to ZR_DH_DocType     as _DocType     on $projection.Doctype = _DocType.Doctype
  association [0..1] to ZI_DH_WfUserVH    as _CoUser      on $projection.CheckedOutBy = _CoUser.Uname
  association [0..1] to ZI_DH_WfUserVH    as _HoldUser    on $projection.HoldBy = _HoldUser.Uname
{
  key doc_id             as DocId,
      doctype            as Doctype,
      title              as Title,
      title_s            as TitleSearch,
      org_id             as OrgId,
      conf_level         as ConfLevel,
      status             as Status,
      cur_ver            as CurVer,
      trashed_at         as TrashedAt,
      // Çöpe atılmadan önceki durum (A ya da D): geri yükleme buna döner.
      status_prev        as StatusPrev,
      // Teslim al / teslim et (plan M3 Ruling 7)
      co_by              as CheckedOutBy,
      co_at              as CheckedOutAt,
      cast( case when co_by = $session.user then 'X' else ' ' end as abap_boolean preserving type ) as CheckedOutByMe,
      // Nihai sürüm kilidi (plan M4 Ruling 7): yeni sürüm ve indeks değişikliği 129
      final_lock         as FinalLock,
      // Hukuki kilit (plan M8 Task 1): çöpe atma, kalıcı silme ve imha 172
      hold               as Hold,
      hold_reason        as HoldReason,
      hold_by            as HoldBy,
      hold_at            as HoldAt,
      @Semantics.user.createdBy: true
      created_by         as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at         as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      changed_by         as ChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      changed_at         as ChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      last_changed       as LastChanged,
      _Versions,
      _Index,
      _Folders,
      _Objects,
      _Visible,
      _Editor,
      _DocTypeText,
      _OrgText,
      _DocType,
      _CoUser,
      _HoldUser
}
