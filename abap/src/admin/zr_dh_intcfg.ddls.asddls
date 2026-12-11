@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Integration'
define root view entity ZR_DH_IntCfg
  as select from zdh_int_cfg
{
  key code               as Code,
      status             as Status,
      dest               as Dest,
      settings           as Settings,
      sort               as Sort
}
