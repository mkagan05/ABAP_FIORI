@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet level'
@Metadata.allowExtensions: true
define view entity ZC_DH_CabinetLevel
  as projection on ZR_DH_CabinetLevel
{
  key TplId,
  key Seq,
      NamePattern,
      Doctypes,
      _CabinetTpl : redirected to parent ZC_DH_CabinetTpl
}
