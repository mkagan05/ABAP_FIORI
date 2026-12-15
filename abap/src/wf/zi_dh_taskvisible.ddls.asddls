@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub tasks visible to a user'
// Görev × kullanıcı: atanan kişi ve bugün geçerli vekili (spec: vekâlet; Review Focus 1).
// ZC_DH_Task'ın DCL'i bu görünüme _Visible ilişkisiyle bağlanır.
define view entity ZI_DH_TaskVisible
  as select from zdh_wf_task as Task
{
  key Task.task_id  as TaskId,
  key Task.assignee as Uname
}
union
  select from zdh_wf_task as Task
    inner join zdh_subst  as Subst on  Subst.uname     =  Task.assignee
                                   and Subst.date_from <= $session.system_date
                                   and Subst.date_to   >= $session.system_date
{
  key Task.task_id as TaskId,
  key Subst.subst  as Uname
}
