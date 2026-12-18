@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub flow instance'
// Belgeyi görebilen örneği görür (DCL: _Visible); hatırlat/devret yalnız yönetici ya da akış sahibi.
define root view entity ZC_DH_FlowInstance
  provider contract transactional_query
  as projection on ZR_DH_FlowInstance
{
  key InstId,
      FlowId,
      FlowName,
      Ver,
      DocId,
      DocTitle,
      Doctype,
      Status,
      StepId,
      StepName,
      Assignee,
      AssigneeName,
      OpenTasks,
      StartedBy,
      StartedAt,
      EndedAt,
      Round,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual AgeHours : abap.dec( 11, 1 ),
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual SlaState : abap.char( 1 ),
      _Visible
}
