@EndUserText.label: 'DocHub duplicate hit'
// Kind: H = aynı içerik, K = aynı indeks anahtarı. Visible = false ise DocId ve Title boş.
define abstract entity ZA_DH_DupHit
{
  Kind    : abap.char(1);
  Visible : abap_boolean;
  DocId   : sysuuid_x16;
  Title   : abap.char(120);
}
