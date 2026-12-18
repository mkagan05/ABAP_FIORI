@EndUserText.label: 'DocHub document view registration'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CONTENT'
// Belge ayrıntısı açılınca okunur: KVKK türündeyse erişim günlüğüne VIEW yazar.
define custom entity ZC_DH_DocView
{
  key DocId  : sysuuid_x16;
      Logged : abap_boolean;
}
