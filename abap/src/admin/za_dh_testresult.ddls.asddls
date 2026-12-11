@EndUserText.label: 'DocHub integration test result'
// Sonuç S başarılı, E hata, P planlı; ileti kodu istemcide çevrilir (M7b Ruling 6).
define abstract entity ZA_DH_TestResult
{
  Result  : abap.char(1);
  Ms      : abap.int4;
  Message : abap.char(255);
}
