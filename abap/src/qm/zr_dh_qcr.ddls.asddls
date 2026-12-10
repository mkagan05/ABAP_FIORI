@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub change request'
// Doküman değişiklik talebi (plan M6 Ruling 5). Numara kayıtta verilir.
define root view entity ZR_DH_QCr
  as select from zdh_qcr
  association [0..*] to ZI_DH_QDocVisible as _Visible  on  $projection.QdocId = _Visible.QdocId
  association [0..1] to ZI_DH_QDecider    as _MyDec    on  $projection.QdocId = _MyDec.QdocId
                                                       and _MyDec.Uname       = $session.user
  association [0..1] to ZR_DH_QDoc        as _QDoc     on  $projection.QdocId = _QDoc.QdocId
  association [0..1] to ZI_DH_WfUserVH    as _CrUser   on  $projection.CreatedBy = _CrUser.Uname
  association [0..1] to ZI_DH_WfUserVH    as _DecUser  on  $projection.DecBy = _DecUser.Uname
{
  key cr_id      as CrId,
      cr_no      as CrNo,
      qdoc_id    as QdocId,
      reason     as Reason,
      prio       as Prio,
      status     as Status,
      text       as Text,
      created_by as CreatedBy,
      created_at as CreatedAt,
      dec_by     as DecBy,
      dec_at     as DecAt,
      dec_note   as DecNote,
      changed_at as ChangedAt,
      _Visible,
      _MyDec,
      _QDoc,
      _CrUser,
      _DecUser
}
