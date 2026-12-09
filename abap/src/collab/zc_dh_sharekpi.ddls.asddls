@EndUserText.label: 'DocHub share KPIs'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Paylaşımlar ekranı göstergeleri: kişinin paylaşımları (yönetici hepsi); hafta = son 7 gün.
define custom entity ZC_DH_ShareKpi
{
  key Id             : abap.char(1);
      Active         : abap.int4;
      External       : abap.int4;
      Expiring       : abap.int4;
      OpensWeek      : abap.int4;
      RecipientsWeek : abap.int4;
      BlockedWeek    : abap.int4;
}
