@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet template'
define root view entity ZR_DH_CabinetTpl
  as select from zdh_cab_tpl
  composition [0..*] of ZR_DH_CabinetLevel as _CabinetLevel
{
  key tpl_id             as TplId,
      code               as Code,
      _CabinetLevel
}
