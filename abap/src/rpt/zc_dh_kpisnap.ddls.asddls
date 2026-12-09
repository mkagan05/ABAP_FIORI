@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub KPI snapshot'
// Gece işi ZDH_KPI_JOB'un toplu değerleri; belge ayrıntısı içermez, herkes okur.
define view entity ZC_DH_KpiSnap
  as select from zdh_kpi_snap
{
  key snap_date as SnapDate,
  key kpi       as Kpi,
      value     as Value
}
