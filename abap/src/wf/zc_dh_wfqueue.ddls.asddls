@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub flow system step queue'
// Sistem adımı kuyruğu (akış izleme): örneği gören okur (DCL: _Visible). LAST_ERROR'da parametre değeri yoktur.
define view entity ZC_DH_WfQueue
  as select from    zdh_wf_queue as Queue
    inner join      zdh_wf_inst  as Inst on Inst.inst_id = Queue.inst_id
    left outer join zdh_wf_step  as Step on  Step.flow_id = Inst.flow_id
                                         and Step.ver     = Inst.ver
                                         and Step.step_id = Queue.step_id
  association [0..*] to ZI_DH_DocVisible as _Visible on _Visible.DocId = $projection.DocId
{
  key Queue.queue_id    as QueueId,
      Queue.inst_id     as InstId,
      Inst.doc_id       as DocId,
      Queue.step_id     as StepId,
      Step.name         as StepName,
      Queue.kind        as Kind,
      Queue.round       as Round,
      Queue.status      as Status,
      Queue.attempts    as Attempts,
      Queue.next_at     as NextAt,
      Queue.last_error  as LastError,
      Queue.created_at  as CreatedAt,
      Queue.finished_at as FinishedAt,
      _Visible
}
