@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet template'
@Metadata.allowExtensions: true
define root view entity ZC_DH_CabinetTpl
  provider contract transactional_query
  as projection on ZR_DH_CabinetTpl
{
  key TplId,
      Code,
      PublishedAt,
      PublishedBy,
      LocalLastChanged,
      LastChanged,
      _Folders.FolderCount as FolderCount,
      _Folders,
      _CabinetLevel : redirected to composition child ZC_DH_CabinetLevel,
      _CabinetTplTx : redirected to composition child ZC_DH_CabinetTplTx
}
