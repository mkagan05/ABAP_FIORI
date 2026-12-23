@EndUserText.label: 'DocHub duplicate check parameter'
// IndexJson: [{"field":"VENDOR","value":"V100"}, ...]
define abstract entity ZA_DH_DupCheck
{
  DocType   : zdh_doctype;
  Sha256    : zdh_sha256;
  IndexJson : abap.string(0);
}
