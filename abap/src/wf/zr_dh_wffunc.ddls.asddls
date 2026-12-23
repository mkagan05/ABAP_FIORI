@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Allowed SAP function'
define root view entity ZR_DH_WfFunc
  as select from zdh_wf_func
{
  key funcname           as FuncName,
      active             as Active,
      descr              as Descr,
      changed_by         as ChangedBy,
      changed_at         as ChangedAt
}
