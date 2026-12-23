@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub flow instance variable'
// Örnek değişkenleri (akış izleme). Değerde iş verisi olabilir: yalnız yönetici ve akış sahibi (DCL).
define view entity ZC_DH_WfVar
  as select from zdh_wf_var  as Var
    inner join   zdh_wf_inst as Inst on Inst.inst_id = Var.inst_id
    inner join   zdh_wf      as Flow on  Flow.flow_id = Inst.flow_id
                                     and Flow.ver     = Inst.ver
{
  key Var.inst_id as InstId,
  key Var.name    as Name,
      Var.value   as Value,
      Flow.owner  as FlowOwner
}
