@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Setting'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Config
  provider contract transactional_query
  as projection on ZR_DH_Config
{
  key ConfKey,
      ConfValue,
      LocalLastChanged,
      LastChanged
}
