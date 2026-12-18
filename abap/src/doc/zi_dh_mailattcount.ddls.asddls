@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub e-mail attachment count'
define view entity ZI_DH_MailAttCount
  as select from zdh_mail_att
{
  key mail_id  as MailId,
      count(*) as AttCount
}
group by mail_id
