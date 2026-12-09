@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Substitution'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Subst
  provider contract transactional_query
  as projection on ZR_DH_Subst
{
  key Uname,
  key DateFrom,
      Subst,
      DateTo
}
