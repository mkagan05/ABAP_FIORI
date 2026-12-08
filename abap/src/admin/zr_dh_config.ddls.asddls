@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Setting'
define root view entity ZR_DH_Config
  as select from zdh_config
{
  key conf_key           as ConfKey,
      conf_value         as ConfValue
}
