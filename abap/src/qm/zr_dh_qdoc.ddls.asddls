@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub controlled document'
// Kontrollü doküman (plan M6 Ruling 1–4). Gözden geçirme gecikti/yaklaşıyor hesaplanır (yalnız E).
define root view entity ZR_DH_QDoc
  as select from zdh_qdoc
  composition [0..*] of ZR_DH_QDist         as _Dist
  association [0..*] to ZI_DH_QDocVisible   as _Visible   on  $projection.QdocId = _Visible.QdocId
  association [0..1] to ZI_DH_QDocCh        as _MyCh      on  $projection.QdocId = _MyCh.QdocId
                                                          and _MyCh.Uname        = $session.user
  association [0..1] to ZI_DH_QAckCount     as _Count     on  $projection.QdocId = _Count.QdocId
  association [0..1] to zdh_doc             as _Doc       on  $projection.DocId = _Doc.doc_id
  association [0..1] to ZI_DH_OrgText       as _Org       on  $projection.OrgId = _Org.OrgId
  association [0..1] to zdh_qcr             as _Cr        on  $projection.CrId = _Cr.cr_id
  association [0..1] to ZI_DH_WfUserVH      as _OwnerUser on  $projection.Owner = _OwnerUser.Uname
{
  key qdoc_id       as QdocId,
      code          as Code,
      doc_id        as DocId,
      cat           as Cat,
      proc_code     as ProcCode,
      org_id        as OrgId,
      rev           as Rev,
      status        as Status,
      eff_date      as EffDate,
      review_months as ReviewMonths,
      next_review   as NextReview,
      cast( case when status = 'E' and next_review <> '00000000' and next_review < $session.system_date
                 then 'X' else ' ' end as abap_boolean ) as ReviewLate,
      cast( case when status = 'E' and next_review >= $session.system_date
                      and dats_days_between( $session.system_date, next_review ) <= 30
                 then 'X' else ' ' end as abap_boolean ) as ReviewSoon,
      ack_req       as AckReq,
      cr_id         as CrId,
      wd_reason     as WdReason,
      owner         as Owner,
      created_by    as CreatedBy,
      created_at    as CreatedAt,
      // C10: ETag alanı (etag master ChangedAt); yönetilen güncellemede çerçeve doldurur, eylemler apply_* ile yazar.
      @Semantics.user.lastChangedBy: true
      changed_by    as ChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      changed_at    as ChangedAt,
      _Dist,
      _Visible,
      _MyCh,
      _Count,
      _Doc,
      _Org,
      _Cr,
      _OwnerUser
}
