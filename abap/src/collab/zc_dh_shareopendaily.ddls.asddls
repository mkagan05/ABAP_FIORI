@EndUserText.label: 'DocHub share opens per day'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// Son 14 gün: iç = o gün verilen kişiye özel paylaşım, dış = başarılı dış açılış.
define custom entity ZC_DH_ShareOpenDaily
{
  key StatDate : abap.dats;
      Internal : abap.int4;
      ExternalCount : abap.int4;
}
