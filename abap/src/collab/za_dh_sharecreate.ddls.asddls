@EndUserText.label: 'DocHub share request'
// Paylaşım penceresi (üç sekme). Alıcılar: e-postada virgül ya da noktalı virgülle adresler, kişiye özelde
// kullanıcı adları; bağlantıda boş. Parola düz metin yalnız bu istekte gelir, özetlenip atılır.
define abstract entity ZA_DH_ShareCreate
{
  DocId      : sysuuid_x16;
  Kind       : abap.char(1);
  Recipients : abap.char(1000);
  Perm       : abap.char(1);
  ExpiresAt  : timestampl;
  Password   : abap.char(128);
  MaxViews   : abap.int4;
  Watermark  : abap_boolean;
  OtpReq     : abap_boolean;
  NotifyRead : abap_boolean;
  Subject    : abap.char(120);
  Message    : abap.char(1000);
}
