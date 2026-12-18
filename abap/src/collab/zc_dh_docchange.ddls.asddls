@EndUserText.label: 'DocHub tracked change'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// DOCX bekleyen değişiklikleri (plan M4 Ruling 8), DocId süzgeciyle; VerNo verilmezse güncel sürüm.
// Belgeyi göremeyen kişiye ya da DOCX olmayan dosyada boş döner.
define custom entity ZC_DH_DocChange
{
  key DocId     : sysuuid_x16;
  key VerNo     : abap.int4;
  key ChangeId  : abap.char(20);
      // I ekleme / D silme
      Kind      : abap.char(1);
      Author    : abap.char(80);
      ChangedAt : timestampl;
      Text      : abap.string(0);
      Para      : abap.int4;
}
