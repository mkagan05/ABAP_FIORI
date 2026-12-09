@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub flow definition'
// Akış sürümleri; ad tüm sürümlerde ortak (ZDH_WFT). Yazma ZCL_DH_WF_DESIGN ile (unmanaged save).
define root view entity ZR_DH_Flow
  as select from    zdh_wf           as Flow
    left outer join ZI_DH_WfFlowText as Text on Text.FlowId = Flow.flow_id
{
  key Flow.flow_id    as FlowId,
  key Flow.ver        as Ver,
      Flow.status     as Status,
      Text.Name       as Name,
      Flow.doctypes   as Doctypes,
      Flow.owner      as Owner,
      Flow.changed_by as ChangedBy,
      Flow.changed_at as ChangedAt
}
