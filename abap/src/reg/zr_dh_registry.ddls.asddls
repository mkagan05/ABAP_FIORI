@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub correspondence'
// Gelen-giden evrak (plan M5 Ruling 1–2). Süresi geçti hesaplanır: H/W, cevap tarihi bugünden önce.
define root view entity ZR_DH_Registry
  as select from zdh_reg
  association [0..*] to ZI_DH_RegVisible  as _Visible       on $projection.RegId = _Visible.RegId
  association [0..1] to ZI_DH_RegPath     as _Path          on $projection.RegId = _Path.RegId
  association [1..1] to ZI_DH_RegDocCount as _Count         on $projection.RegId = _Count.RegId
  association [0..1] to zdh_reg_doc       as _Main          on  $projection.RegId = _Main.reg_id
                                                            and _Main.is_main      = 'X'
  association [0..1] to zdh_reg           as _Ref           on $projection.RefId = _Ref.reg_id
  association [0..1] to ZI_DH_WfUserVH    as _RespUser      on $projection.Resp = _RespUser.Uname
  association [0..1] to ZI_DH_WfUserVH    as _CreatedByUser on $projection.CreatedBy = _CreatedByUser.Uname
{
  key reg_id     as RegId,
      reg_no     as RegNo,
      dir        as Dir,
      reg_date   as RegDate,
      party      as Party,
      ext_no     as ExtNo,
      subject    as Subject,
      rtype      as Rtype,
      channel    as Channel,
      org_id     as OrgId,
      resp       as Resp,
      due_rule   as DueRule,
      due_date   as DueDate,
      status     as Status,
      cast( case when ( status = 'H' or status = 'W' ) and due_date <> '00000000'
                      and due_date < $session.system_date
                 then 'X' else ' ' end as abap_boolean ) as IsOverdue,
      cast( case when ( status = 'H' or status = 'W' ) and due_date <> '00000000'
                      and due_date < $session.system_date
                 then 'X' else status end as abap.char(1) ) as StatusShown,
      cast( case when ( status = 'H' or status = 'W' ) and due_date <> '00000000'
                      and due_date < $session.system_date
                 then dats_days_between( due_date, $session.system_date ) else 0 end as abap.int4 ) as OverdueDays,
      conf_level as ConfLevel,
      ref_id     as RefId,
      folder_id  as FolderId,
      created_by as CreatedBy,
      created_at as CreatedAt,
      // C10: ETag alanı (etag master ChangedAt); yönetilen güncellemede çerçeve doldurur, eylemler apply_* ile yazar.
      @Semantics.user.lastChangedBy: true
      changed_by as ChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      changed_at as ChangedAt,
      _Visible,
      _Path,
      _Count,
      _Main,
      _Ref,
      _RespUser,
      _CreatedByUser
}
