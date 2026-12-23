@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'E-mail intake rule'
@Metadata.allowExtensions: true
define root view entity ZC_DH_MailRule
  provider contract transactional_query
  as projection on ZR_DH_MailRule
{
  key RuleId,
      Address,
      Doctype,
      OrgId,
      FolderId,
      Active,
      LocalLastChanged,
      LastChanged
}
