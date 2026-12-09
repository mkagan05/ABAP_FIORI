@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Report subscription'
@Metadata.allowExtensions: true
define root view entity ZC_DH_ReportSub
  provider contract transactional_query
  as projection on ZR_DH_ReportSub
{
  key SubId,
      Uname,
      Report,
      Filter,
      Weekday,
      Hour,
      Active,
      LocalLastChanged,
      LastChanged
}
