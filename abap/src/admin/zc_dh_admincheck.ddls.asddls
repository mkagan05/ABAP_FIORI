@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub administrator check'
define view entity ZC_DH_AdminCheck
  as select from t000
{
  key mandt as Client
}
where mandt = $session.client
