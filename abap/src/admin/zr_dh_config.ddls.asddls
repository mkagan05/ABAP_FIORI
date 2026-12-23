@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Setting'
define root view entity ZR_DH_Config
  as select from zdh_config
{
  key conf_key           as ConfKey,
      conf_value         as ConfValue,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
