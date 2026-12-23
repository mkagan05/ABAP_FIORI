@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Integration'
@Metadata.allowExtensions: true
define root view entity ZC_DH_IntCfg
  provider contract transactional_query
  as projection on ZR_DH_IntCfg
{
  key Code,
      Status,
      Dest,
      Settings,
      Sort
}
