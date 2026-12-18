@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub field rules of the session user'
// M7a Ruling 6: oturum kişisinin geçerli alan kuralları (tüm rollerinde kural olan alanlar; Rnk 1 R, 2 M, 3 H).
define view entity ZI_DH_MyFieldRule
  as select from ZI_DH_UserFieldRule
{
  key Doctype,
  key Fieldname,
      Rnk
}
where Uname     = $session.user
  and RuleRoles = Roles
