@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub e-mail inbox'
// Belge yükle ekranındaki E-posta kutusu: kuralın türü, birimi ve klasörü "Al" ile forma geçer.
define root view entity ZC_DH_MailInbox
  provider contract transactional_query
  as projection on ZR_DH_MailIn
  association [0..*] to ZC_DH_MailAttachment as _Attachments on $projection.MailId = _Attachments.MailId
{
  key MailId,
      RuleId,
      FromAddr,
      Subject,
      ReceivedAt,
      Status,
      DoneBy,
      DoneAt,
      DocIds,
      _Rule.doctype       as Doctype,
      _Rule.org_id        as OrgId,
      _Rule.folder_id     as FolderId,
      _AttCount.AttCount  as AttCount,
      _Visible,
      _Attachments
}
