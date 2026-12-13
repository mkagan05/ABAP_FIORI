@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Document type'
@Metadata.allowExtensions: true
define root view entity ZC_DH_DocType
  provider contract transactional_query
  as projection on ZR_DH_DocType
{
  key Doctype,
      RepoId,
      RetentionMonths,
      Kvkk,
      ConfDefault,
      VersionMode,
      Active,
      RetAction,
      WfId,
      WfStart,
      SapObj,
      SapObjText,
      RetStart,
      LegalBasis,
      HoldAllowed,
      Formats,
      MaxMb,
      MaxVersions,
      MuteAssign,
      MuteSla,
      NotifRet90,
      LocalLastChanged,
      LastChanged,
      _DocTypeField : redirected to composition child ZC_DH_DocTypeField,
      _DocTypeDupKey : redirected to composition child ZC_DH_DocTypeDupKey,
      _DocTypeTx : redirected to composition child ZC_DH_DocTypeTx,
      _DocTypeFieldTx : redirected to composition child ZC_DH_DocTypeFieldTx
}
