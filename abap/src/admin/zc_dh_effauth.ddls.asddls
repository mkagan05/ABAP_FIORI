@EndUserText.label: 'DocHub effective authorization'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_AUTH'
// Etkin izin matrisi (plan M7a Ruling 4): kişi × belge türü × dokuz eylem; Uname süzgeci zorunlu.
define custom entity ZC_DH_EffAuth
{
  key Uname    : syuname;
  key Doctype  : zdh_doctype;
  key Action   : zdh_action;
      Allowed  : abap_boolean;
      Locked   : abap_boolean;
      Sources  : abap.char(1000);
}
