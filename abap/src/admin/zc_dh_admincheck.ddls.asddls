@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub administrator check'
// Tek satırlık kaynak T002'dir (SPRAS = oturum dili). T000 istemciler arası tablodur, her istemci için bir
// satır verir; kullanılmaz. Anahtar ZI_DH_UserLang ile aynı kalıptır.
define view entity ZC_DH_AdminCheck
  as select from t002
{
  key $session.user as Uname
}
where
  spras = $session.system_language
