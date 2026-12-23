@EndUserText.label: 'DocHub share created'
// Url yalnız bu yanıtta (jeton saklanmaz); onay bekleyen e-posta paylaşımında boş (onayda gönderilir).
define abstract entity ZA_DH_ShareResult
{
  ShareId   : sysuuid_x16;
  Kind      : abap.char(1);
  Recipient : abap.char(241);
  Status    : abap.char(1);
  Url       : abap.char(512);
}
