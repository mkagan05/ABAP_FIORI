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
      _OrgTx
}
