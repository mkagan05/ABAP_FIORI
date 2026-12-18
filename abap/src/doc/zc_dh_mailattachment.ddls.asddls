@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub e-mail attachment'
// İçerik Edm.Binary; liste okumasında istemci Content'i seçmez ($select), "Al" tek postanın eklerini okur.
define view entity ZC_DH_MailAttachment
  as select from zdh_mail_att
  association [0..*] to ZI_DH_MailVisible as _Visible on $projection.MailId = _Visible.MailId
{
  key mail_id   as MailId,
  key att_no    as AttNo,
      file_name as FileName,
      mime      as Mime,
      file_size as FileSize,
      content   as Content,
      _Visible
}
