@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Substitution'
define root view entity ZR_DH_Subst
  as select from zdh_subst
{
  key uname              as Uname,
  key date_from          as DateFrom,
      subst              as Subst,
      date_to            as DateTo
}
