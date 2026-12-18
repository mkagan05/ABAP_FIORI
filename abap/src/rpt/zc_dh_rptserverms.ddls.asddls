@EndUserText.label: 'DocHub report: server response time'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Gün × içerik sunucusu: ortalama yanıt süresi (ms) ve çağrı sayısı. Yönetici olmayana boş.
define custom entity ZC_DH_RptServerMs
{
  key StatDate : abap.dats;
  key ServerId : abap.char(20);
      AvgMs    : abap.int4;
      Calls    : abap.int4;
}
