@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub outgoing letter template'
define root view entity ZC_DH_LetterTpl
  provider contract transactional_query
  as projection on ZR_DH_LetterTpl
{
  key TplId,
      Name,
      Descr,
      FileName,
      Content,
      Active,
      ChangedBy,
      ChangedAt,
      LocalLastChanged
}
