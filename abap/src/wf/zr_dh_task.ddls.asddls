@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub flow task'
// Görev + adım, akış, belge ve gönderen. Kararlar motorla (unmanaged save, Ruling 3).
define root view entity ZR_DH_Task
  as select from    zdh_wf_task      as Task
    inner join      zdh_wf_inst      as Inst     on Inst.inst_id = Task.inst_id
    left outer join zdh_wf_step      as Step     on  Step.flow_id = Inst.flow_id
                                                 and Step.ver     = Inst.ver
                                                 and Step.step_id = Task.step_id
    left outer join ZI_DH_WfFlowText as FlowText on FlowText.FlowId = Inst.flow_id
    left outer join zdh_doc          as Doc      on Doc.doc_id = Inst.doc_id
    left outer join user_addr        as Sender   on Sender.bname = Inst.started_by
  association [0..*] to ZI_DH_TaskVisible as _Visible on _Visible.TaskId = $projection.TaskId
{
  key Task.task_id        as TaskId,
      Task.inst_id        as InstId,
      Task.step_id        as StepId,
      Step.name           as StepName,
      Step.kind           as StepKind,
      Step.decisions      as Decisions,
      Inst.flow_id        as FlowId,
      FlowText.Name       as FlowName,
      Inst.ver            as FlowVer,
      Inst.doc_id         as DocId,
      Doc.title           as DocTitle,
      Doc.doctype         as Doctype,
      Task.assignee       as Assignee,
      Task.orig_assignee  as OrigAssignee,
      Inst.started_by     as FromUser,
      Sender.name_textc   as FromName,
      Task.status         as Status,
      Task.prio           as Prio,
      Task.opened_at      as OpenedAt,
      Task.due_at         as DueAt,
      Task.decision       as Decision,
      Task.note           as Note,
      Task.decided_at     as DecidedAt,
      _Visible
}
