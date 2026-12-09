@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub open step of a flow instance'
// Örneğin açık görevleri: paralel adımda birden çok kişi olabilir, izleme ekranı ilkini gösterir.
define view entity ZI_DH_WfInstCurrent
  as select from zdh_wf_task
{
  key inst_id         as InstId,
      min( step_id )  as StepId,
      min( assignee ) as Assignee,
      count( * )      as OpenTasks
}
where status = 'O'
group by inst_id
