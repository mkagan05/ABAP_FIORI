@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub share'
// Paylaşım (plan M3 Ruling 1–6). Jeton, parola ve kodun özetleri görünümde yoktur.
// EffStatus: A ve bitişi geçmiş → E (süresi doldu).
define root view entity ZR_DH_Share
  as select from zdh_share
  association [0..1] to zdh_doc          as _Doc           on $projection.TargetId = _Doc.doc_id
  association [0..1] to ZI_DH_FolderText as _FolderText    on $projection.TargetId = _FolderText.FolderId
  association [0..1] to ZI_DH_DocManager as _DocManager    on $projection.TargetId = _DocManager.DocId
  association [0..1] to ZI_DH_WfUserVH   as _CreatedByUser on $projection.CreatedBy = _CreatedByUser.Uname
{
  key share_id    as ShareId,
      target_kind as TargetKind,
      target_id   as TargetId,
      kind        as Kind,
      recipient   as Recipient,
      perm        as Perm,
      expires_at  as ExpiresAt,
      has_pw      as HasPassword,
      max_views   as MaxViews,
      views       as Views,
      watermark   as Watermark,
      otp_req     as OtpReq,
      notify_read as NotifyRead,
      status      as Status,
      cast( case when status = 'A' and cast( expires_at as abap.dec(15,0) ) < tstmp_current_utctimestamp()
                 then 'E' else status end as abap.char(1) ) as EffStatus,
      subject     as Subject,
      message     as Message,
      created_by  as CreatedBy,
      created_at  as CreatedAt,
      decided_by  as DecidedBy,
      decided_at  as DecidedAt,
      // Klasör paylaşımında başlık klasör adıdır (kullanıcı dilinde).
      cast( case when target_kind = 'F' then _FolderText.Text else _Doc.title end as abap.char(120) ) as DocTitle,
      _Doc.doctype as DocType,
      _Doc,
      _DocManager,
      _CreatedByUser
}
