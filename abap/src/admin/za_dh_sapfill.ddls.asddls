@EndUserText.label: 'DocHub fill from SAP parameter'
// Belge yükle "SAP'den doldur": belge türü ve SAP nesne anahtarı (M7d Ruling 13).
define abstract entity ZA_DH_SapFill
{
  Doctype : zdh_doctype;
  ObjKey  : abap.char(70);
}
