@EndUserText.label: 'DocHub recycle bin'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Kişinin görebildiği çöp kutusu belgeleri (yönetici hepsini); DaysLeft en az 0 (M7b Ruling 5).
define custom entity ZC_DH_Trash
{
  key DocId     : sysuuid_x16;
      Title     : abap.char(120);
      Doctype   : zdh_doctype;
      TrashedBy : syuname;
      TrashedAt : timestampl;
      DaysLeft  : abap.int4;
}
