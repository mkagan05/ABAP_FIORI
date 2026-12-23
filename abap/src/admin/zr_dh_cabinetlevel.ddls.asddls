@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet level'
define view entity ZR_DH_CabinetLevel
  as select from zdh_cab_lvl
  association to parent ZR_DH_CabinetTpl as _CabinetTpl on $projection.TplId = _CabinetTpl.TplId
{
  key tpl_id             as TplId,
  key seq                as Seq,
      name_pattern       as NamePattern,
      doctypes           as Doctypes,
      lvl_name           as LvlName,
      meta               as Meta,
      open_mode          as OpenMode,
      src                as Src,
      inherit            as Inherit,
      dyn_auth           as DynAuth,
      sap_match          as SapMatch,
      auto_sub           as AutoSub,
      _CabinetTpl
}
