@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Allowed SAP function'
@Metadata.allowExtensions: true
define root view entity ZC_DH_WfFunc
  provider contract transactional_query
  as projection on ZR_DH_WfFunc
{
  key FuncName,
      Active,
      Descr,
      ChangedBy,
      ChangedAt
}
