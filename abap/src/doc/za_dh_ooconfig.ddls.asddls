@EndUserText.label: 'DocHub OnlyOffice editor configuration'
define abstract entity ZA_DH_OoConfig
{
  // İmzalı OnlyOffice yapılandırması (JSON; "token" alanıyla)
  Config    : abap.string(0);
  // Document Server'ın api.js adresi
  ApiUrl    : abap.string(0);
  SessionId : sysuuid_x16;
}
