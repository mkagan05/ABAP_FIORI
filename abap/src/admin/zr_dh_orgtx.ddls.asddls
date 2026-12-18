@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Org unit text'
define view entity ZR_DH_OrgTx
  as select from zdh_orgt
  association to parent ZR_DH_Org as _Org on $projection.OrgId = _Org.OrgId
{
  key org_id             as OrgId,
  key lang               as Lang,
      text               as Text,
      _Org
}
