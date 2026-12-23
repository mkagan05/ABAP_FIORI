@EndUserText.label: 'DocHub new version parameter'
define abstract entity ZA_DH_NewVersion
{
  FileName  : abap.char(255);
  @Semantics.mimeType: true
  Mime      : abap.char(128);
  // Edm.Binary (base64): eylem gövdesinde gelir
  Content   : abap.rawstring(0);
  DupReason : abap.string(0);
}
