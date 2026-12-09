@EndUserText.label: 'DocHub decide tracked changes parameter'
define abstract entity ZA_DH_DecideChanges
{
  // Virgülle ayrılmış değişiklik kimlikleri (w:id); boş = tümü
  Ids    : abap.string(0);
  Accept : abap_boolean;
  Note   : abap.char(200);
}
