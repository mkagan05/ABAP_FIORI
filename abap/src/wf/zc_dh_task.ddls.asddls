@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub flow task'
// Yalnız atanan kişi ve geçerli vekili görür (DCL: _Visible).
define root view entity ZC_DH_Task
  provider contract transactional_query
  as projection on ZR_DH_Task
{
  key TaskId,
      InstId,
      StepId,
      StepName,
      StepKind,
      Decisions,
      FlowId,
      FlowName,
      FlowVer,
      DocId,
      DocTitle,
      Doctype,
      Assignee,
      OrigAssignee,
      FromUser,
      FromName,
      Status,
      Prio,
      OpenedAt,
      DueAt,
      Decision,
      Note,
      DecidedAt,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual SlaState : abap.char( 1 ),
      _Visible
}
