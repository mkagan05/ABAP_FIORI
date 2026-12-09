@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub flow instance'
// Örnek + akış adı, belge, açık adım ve atanan (paralelde ilk). Eylemler motorla (unmanaged save).
define root view entity ZR_DH_FlowInstance
  as select from    zdh_wf_inst         as Inst
    left outer join ZI_DH_WfFlowText    as FlowText on FlowText.FlowId = Inst.flow_id
    left outer join zdh_doc             as Doc      on Doc.doc_id = Inst.doc_id
    left outer join ZI_DH_WfInstCurrent as Cur      on Cur.InstId = Inst.inst_id
    left outer join zdh_wf_step         as Step     on  Step.flow_id = Inst.flow_id
                                                    and Step.ver     = Inst.ver
                                                    and Step.step_id = Cur.StepId
    left outer join user_addr           as Asg      on Asg.bname = Cur.Assignee
  association [0..*] to ZI_DH_DocVisible as _Visible on _Visible.DocId = $projection.DocId
{
  key Inst.inst_id    as InstId,
      Inst.flow_id    as FlowId,
      FlowText.Name   as FlowName,
      Inst.ver        as Ver,
      Inst.doc_id     as DocId,
      Doc.title       as DocTitle,
      Doc.doctype     as Doctype,
      Inst.status     as Status,
      Cur.StepId      as StepId,
      Step.name       as StepName,
      Cur.Assignee    as Assignee,
      Asg.name_textc  as AssigneeName,
      Cur.OpenTasks   as OpenTasks,
      Inst.started_by as StartedBy,
      Inst.started_at as StartedAt,
      Inst.ended_at   as EndedAt,
      Inst.round      as Round,
      _Visible
}
