@EndUserText.label: 'DocHub document tracking summary'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Takip özeti: şu an kimde (açık görevin atanan kişisi ve adımı), adımda geçen saat, SLA, sürüm, teslim.
define custom entity ZC_DH_DocTrackSummary
{
  key DocId           : sysuuid_x16;
      Holder          : syuname;
      HolderName      : abap.char(80);
      StepName        : abap.char(80);
      HoursInStep     : abap.int4;
      SlaHours        : abap.int4;
      CurVer          : abap.int4;
      CheckedOutBy    : syuname;
      CheckedOutByName : abap.char(80);
}
