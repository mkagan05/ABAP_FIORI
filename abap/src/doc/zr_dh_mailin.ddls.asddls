@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub e-mail intake queue'
// Plan M8 Task 6: kuyruk satırı yalnız eylemlerle değişir (markImported, dismiss); satırı SO50 çıkışı yazar.
define root view entity ZR_DH_MailIn
  as select from zdh_mail_in
  association [0..1] to zdh_mail_rule      as _Rule     on $projection.RuleId = _Rule.rule_id
  association [0..1] to ZI_DH_MailAttCount as _AttCount on $projection.MailId = _AttCount.MailId
  association [0..*] to ZI_DH_MailVisible  as _Visible  on $projection.MailId = _Visible.MailId
{
  key mail_id     as MailId,
      rule_id     as RuleId,
      from_addr   as FromAddr,
      subject     as Subject,
      received_at as ReceivedAt,
      status      as Status,
      done_by     as DoneBy,
      done_at     as DoneAt,
      doc_ids     as DocIds,
      _Rule,
      _AttCount,
      _Visible
}
