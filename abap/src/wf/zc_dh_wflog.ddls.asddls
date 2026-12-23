@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub flow instance history'
// Örnek geçmişi (belge zaman çizelgesi); belgeyi görebilen okur.
define view entity ZC_DH_WfLog
  as select from    zdh_wf_log  as Log
    inner join      zdh_wf_inst as Inst  on Inst.inst_id = Log.inst_id
    left outer join zdh_wf_step as Step  on  Step.flow_id = Inst.flow_id
                                         and Step.ver     = Inst.ver
                                         and Step.step_id = Log.step_id
    left outer join ZI_DH_UserAddr as Actor on Actor.bname = Log.uname
  association [0..*] to ZI_DH_DocVisible as _Visible on _Visible.DocId = $projection.DocId
{
  key Log.inst_id      as InstId,
  key Log.log_no       as LogNo,
      Inst.doc_id      as DocId,
      Inst.flow_id     as FlowId,
      Log.logged_at    as LoggedAt,
      Log.step_id      as StepId,
      Step.name        as StepName,
      Log.event        as Event,
      Log.uname        as Uname,
      Actor.name_textc as UserName,
      Log.detail       as Detail,
      _Visible
}
