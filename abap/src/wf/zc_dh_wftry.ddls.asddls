@EndUserText.label: 'DocHub flow system step try'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_WF_TRY_Q'
// Tasarımcıda SAP/kod adımını deneme: kaydedilmiş sürümün (Flow + Ver) adımı (Step) gerçekten çağrılır,
// RFC Z_DH_WF_TRY ile ayrı oturumda (DESTINATION 'NONE') ve her zaman geri alınır. Flow, Ver, Step tek EQ
// filtresi zorunlu (yoksa boş); Vars isteğe bağlı JSON {"AD":"değer"} (değişken başlangıç değerleri).
// Yalnız yönetici: değilse tek E satırı (194), fonksiyon çağrılmaz. Değerler kaydedilmez, günlüğe yazılmaz.
// Kind: S özet, E hata, O çıktı parametresi, R RETURN iletisi (MsgType), V değişkenin sonraki değeri.
define custom entity ZC_DH_WfTry
{
  key Flow    : abap.char( 10 );
  key Ver     : abap.int4;
  key Step    : abap.char( 10 );
  key Seq     : abap.int4;
      Kind    : abap.char( 1 );
      Name    : abap.sstring( 255 );
      Value   : abap.string( 0 );
      MsgType : abap.char( 1 );
      Vars    : abap.sstring( 1333 );
}
