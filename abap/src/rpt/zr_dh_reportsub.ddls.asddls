@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Report subscription'
define root view entity ZR_DH_ReportSub
  as select from zdh_rpt_sub
{
  key sub_id             as SubId,
      uname              as Uname,
      report             as Report,
      filter             as Filter,
      weekday            as Weekday,
      send_hour          as SendHour,
      active             as Active
}
