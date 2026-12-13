@EndUserText.label: 'DocHub SAP object parameter'
// SAP'den alan öner: SAP tablosu (nesne türü) ve öneri yapılan belge türü (M7c Ruling 4).
define abstract entity ZA_DH_SapObj
{
  SapObj  : abap.char(30);
  Doctype : zdh_doctype;
}
