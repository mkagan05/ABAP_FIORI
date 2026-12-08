@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Repository'
define root view entity ZR_DH_Repo
  as select from zdh_repo
{
  key repo_id            as RepoId,
      descr              as Descr,
      storage_kind       as StorageKind,
      active             as Active
}
