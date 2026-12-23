@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Allowed code step class'
define root view entity ZR_DH_WfAction
  as select from zdh_wf_action
{
  key classname          as ClassName,
      active             as Active,
      descr              as Descr,
      changed_by         as ChangedBy,
      changed_at         as ChangedAt
}
