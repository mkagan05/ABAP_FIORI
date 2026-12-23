@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cabinet template'
define root view entity ZR_DH_CabinetTpl
  as select from zdh_cab_tpl
  composition [0..*] of ZR_DH_CabinetLevel as _CabinetLevel
  composition [0..*] of ZR_DH_CabinetTplTx as _CabinetTplTx
  association [0..1] to ZI_DH_CabTplFolders as _Folders on _Folders.TplId = $projection.TplId
{
  key tpl_id             as TplId,
      code               as Code,
      published_at       as PublishedAt,
      published_by       as PublishedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _CabinetLevel,
      _CabinetTplTx,
      _Folders
}
