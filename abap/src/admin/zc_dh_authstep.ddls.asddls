@EndUserText.label: 'DocHub authorization explanation'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_AUTH'
// Yedi adımlı yetki açıklaması: Uname, Doctype, Action süzgeçleri; DocNo (belge kimliği ya da başlığı) isteğe bağlı.
define custom entity ZC_DH_AuthStep
{
  key Uname    : syuname;
  key Doctype  : zdh_doctype;
  key Action   : zdh_action;
  key StepNo   : abap.int4;
      Outcome  : abap.char(1);
      Detail   : abap.char(255);
      Verdict  : abap.char(1);
      DocNo    : abap.char(120);
      DocId    : sysuuid_x16;
      DocTitle : abap.char(120);
      OrgId    : sysuuid_x16;
}
