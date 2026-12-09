@EndUserText.label: 'DocHub document paragraph text'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Sürüm karşılaştırması için paragraf metinleri, kabul edilmiş görünüm (plan M4 Ruling 9);
// DocId ve VerNo süzgeciyle (VerNo yoksa güncel). Ara sürüm yalnız CH hakkı olana.
define custom entity ZC_DH_DocText
{
  key DocId  : sysuuid_x16;
  key VerNo  : abap.int4;
  key ParaNo : abap.int4;
      Text   : abap.string(0);
}
