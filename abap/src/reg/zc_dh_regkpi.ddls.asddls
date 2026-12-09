@EndUserText.label: 'DocHub correspondence KPIs'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REG'
// Evrak ekranı kartları (plan M5 Ruling 12): yalnız kullanıcının gördüğü evrak (ZC_DH_Registry DCL'i).
define custom entity ZC_DH_RegKpi
{
  key Id                : abap.char(1);
      TodayIn           : abap.int4;
      YesterdayIn       : abap.int4;
      Waiting           : abap.int4;
      DueThisWeek       : abap.int4;
      Overdue           : abap.int4;
      OldestOverdueDays : abap.int4;
      MonthOut          : abap.int4;
      PendingOut        : abap.int4;
}
