@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Repository'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Repo
  provider contract transactional_query
  as projection on ZR_DH_Repo
{
  key RepoId,
      Descr,
      StorageKind,
      Active,
      ServerId,
      SecMode,
      LocalLastChanged,
      LastChanged
}
