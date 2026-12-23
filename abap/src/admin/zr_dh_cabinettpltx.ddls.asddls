@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet template text'
define view entity ZR_DH_CabinetTplTx
  as select from zdh_cab_tplt
  association to parent ZR_DH_CabinetTpl as _CabinetTpl on $projection.TplId = _CabinetTpl.TplId
{
  key tpl_id             as TplId,
  key lang               as Lang,
      text               as Text,
      descr              as Descr,
      _CabinetTpl
}
