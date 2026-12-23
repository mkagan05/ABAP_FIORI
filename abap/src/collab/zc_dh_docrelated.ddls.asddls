@EndUserText.label: 'DocHub related documents'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// İlişkili belgeler (plan M3 Ruling 12): M elle (iki yönlü), S aynı SAP nesnesi, C aynı kabinet klasörü.
// Sınırlı sayı ve ilgili belgenin görünürlüğü satır başına denetlendiğinden birleşim görünümü değil sorgu.
define custom entity ZC_DH_DocRelated
{
  key DocId    : sysuuid_x16;
  key RelDocId : sysuuid_x16;
      Source   : abap.char(1);
      RelKind  : abap.char(40);
      Title    : abap.char(120);
      Doctype  : abap.char(20);
}
