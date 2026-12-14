@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'E-mail intake rule'
define root view entity ZR_DH_MailRule
  as select from zdh_mail_rule
{
  key rule_id            as RuleId,
      address            as Address,
      doctype            as Doctype,
      org_id             as OrgId,
      folder_id          as FolderId,
      active             as Active,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed       as LastChanged
}
