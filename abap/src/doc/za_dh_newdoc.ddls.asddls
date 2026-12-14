@EndUserText.label: 'DocHub new document parameter'
// createWithFile: belge, ilk sürüm, indeks değerleri, klasör ve SAP nesnesi bağı tek eylemde.
// IndexJson: [{"field":"VENDOR","value":"V100"}, ...] (checkDuplicate ile aynı biçim).
define abstract entity ZA_DH_NewDoc
{
  Doctype   : zdh_doctype;
  Title     : abap.char(120);
  OrgId     : sysuuid_x16;
  ConfLevel : zdh_conf_level;
  Status    : zdh_doc_status;
  FileName  : abap.char(255);
  Mime      : abap.char(128);
  // Edm.Binary (base64): eylem gövdesinde gelir
  Content   : abap.rawstring(0);
  DupReason : abap.string(0);
  FolderId  : sysuuid_x16;
  IndexJson : abap.string(0);
  BoType    : abap.char(10);
  BoKey     : abap.char(70);
}
