@EndUserText.label: 'DocHub document tracking event'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Belge "Takip" olayları (plan M3 Ruling 9), DocId süzgeciyle; belgeyi göremeyen kişiye boş döner.
define custom entity ZC_DH_DocTrack
{
  key DocId    : sysuuid_x16;
  key EventNo  : abap.int4;
      EventAt  : timestampl;
      // UPLOAD INDEX VERSION CO CI FLOW DECIDE MAIL LINK OPEN COMMENT
      Kind     : abap.char(10);
      Uname    : syuname;
      UserName : abap.char(80);
      Detail   : abap.char(255);
      OpenCount : abap.int4;
}
