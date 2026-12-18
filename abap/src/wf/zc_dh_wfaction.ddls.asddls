@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Allowed code step class'
@Metadata.allowExtensions: true
define root view entity ZC_DH_WfAction
  provider contract transactional_query
  as projection on ZR_DH_WfAction
{
  key ClassName,
      Active,
      Descr,
      ChangedBy,
      ChangedAt
}
