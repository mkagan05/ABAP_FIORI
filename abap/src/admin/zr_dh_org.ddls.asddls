@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Organization unit'
define root view entity ZR_DH_Org
  as select from zdh_org
  composition [0..*] of ZR_DH_OrgTx as _OrgTx
{
  key org_id             as OrgId,
      parent_id          as ParentId,
      code               as Code,
      kind               as Kind,
      manager            as Manager,
      cost_center        as CostCenter,
      comp_code          as CompCode,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _OrgTx
}
