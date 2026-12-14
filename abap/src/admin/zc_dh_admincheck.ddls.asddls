@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub administrator check'
// T000 istemciye bağlıdır: örtük istemci süzgeci tek satır bırakır. İstemci alanı ve $session.client bilerek
// kullanılmaz (view entity'de örtük istemci işleme); anahtar ZI_DH_UserLang ile aynı kalıptır.
define view entity ZC_DH_AdminCheck
  as select from t000
{
  key $session.user as Uname
}
