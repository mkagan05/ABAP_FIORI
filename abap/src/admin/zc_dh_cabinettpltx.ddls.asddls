@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet template text'
@Metadata.allowExtensions: true
define view entity ZC_DH_CabinetTplTx
  as projection on ZR_DH_CabinetTplTx
{
  key TplId,
  key Lang,
      Text,
      Descr,
      _CabinetTpl : redirected to parent ZC_DH_CabinetTpl
}
