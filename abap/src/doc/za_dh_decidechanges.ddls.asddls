@EndUserText.label: 'DocHub decide tracked changes parameter'
define abstract entity ZA_DH_DecideChanges
{
  // Virgülle ayrılmış değişiklik kimlikleri (w:id); boş = tümü
  Ids    : abap.string(0);
  Accept : abap_boolean;
  Note   : abap.char(200);
  // Ekranın baktığı sürüm (CurVer); farklıysa karar uygulanmaz (133). 0 = denetlenmez.
  VerNo  : abap.int4;
}
