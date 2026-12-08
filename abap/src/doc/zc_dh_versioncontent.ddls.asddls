@EndUserText.label: 'DocHub version content'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CONTENT'
// GET VersionContent(DocId=..,VerNo=..,Download=false)/Content → ikili içerik.
// Download=true indirme (KVKK günlüğünde DOWN), false önizleme (PREV).
// Okuma yetkisi yoksa kayıt dönmez; içerik saklama yerinden hiç okunmaz.
define custom entity ZC_DH_VersionContent
{
  key DocId    : sysuuid_x16;
  key VerNo    : abap.int4;
  key Download : abap_boolean;
      FileName : abap.char(255);
      @Semantics.mimeType: true
      Mime     : abap.char(128);
      @Semantics.largeObject: { mimeType: 'Mime', fileName: 'FileName', contentDispositionPreference: #INLINE }
      Content  : abap.rawstring(0);
}
