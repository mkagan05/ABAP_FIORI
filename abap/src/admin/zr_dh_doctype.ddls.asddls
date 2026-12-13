@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Document type'
define root view entity ZR_DH_DocType
  as select from zdh_dtype
  composition [0..*] of ZR_DH_DocTypeField as _DocTypeField
  composition [0..*] of ZR_DH_DocTypeDupKey as _DocTypeDupKey
  composition [0..*] of ZR_DH_DocTypeTx as _DocTypeTx
  composition [0..*] of ZR_DH_DocTypeFieldTx as _DocTypeFieldTx
{
  key doctype            as Doctype,
      repo_id            as RepoId,
      retention_months   as RetentionMonths,
      kvkk               as Kvkk,
      conf_default       as ConfDefault,
      version_mode       as VersionMode,
      active             as Active,
      ret_action         as RetAction,
      wf_id              as WfId,
      wf_start           as WfStart,
      sap_obj            as SapObj,
      sap_obj_text       as SapObjText,
      ret_start          as RetStart,
      legal_basis        as LegalBasis,
      hold_allowed       as HoldAllowed,
      formats            as Formats,
      max_mb             as MaxMb,
      max_versions       as MaxVersions,
      mute_assign        as MuteAssign,
      mute_sla           as MuteSla,
      notif_ret90        as NotifRet90,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged,
      _DocTypeField,
      _DocTypeDupKey,
      _DocTypeTx,
      _DocTypeFieldTx
}
