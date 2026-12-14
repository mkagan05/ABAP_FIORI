@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub e-mail visible to a user'
// Plan M8 Task 6 (tasarım §4): kuyruk satırını, kuralın belge türünde ve biriminde UP izni olan kişi görür.
// Kuralda birim yoksa türde herhangi bir birimde UP yeter. Yöneticiyi DCL ayrıca açar.
define view entity ZI_DH_MailVisible
  as select from zdh_mail_in     as Mail
    inner join   zdh_mail_rule   as Rule  on Rule.rule_id = Mail.rule_id
    inner join   ZI_DH_UserScope as Scope on  Scope.Action = 'UP'
                                          and ( Scope.Doctype = Rule.doctype or Scope.Doctype = '*' )
{
  key Mail.mail_id as MailId,
  key Scope.Uname  as Uname
}
where Rule.org_id = hextobin( '00000000000000000000000000000000' )
   or Scope.OrgId = Rule.org_id
group by Mail.mail_id, Scope.Uname
