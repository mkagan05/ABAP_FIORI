@EndUserText.label: 'DocHub connection test summary'
// Tüm sunucuların testi: çevrimiçi, uyarı ve çevrimdışı sayıları (M7b).
define abstract entity ZA_DH_TestSum
{
  Ok   : abap.int4;
  Warn : abap.int4;
  Fail : abap.int4;
}
