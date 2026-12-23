@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub masked or hidden fields per user'
// M7a: kişi × belge türü × alan, alan kuralı maskele (M) ya da gizle (H) olanlar. Arama, facet ve
// indeks filtresi bu alanların değerini kullanmaz (değer sızmasın, varlık sorgusu yapılamasın).
define view entity ZI_DH_UserMaskedField
  as select from ZI_DH_UserFieldRule
{
  key Uname,
  key Doctype,
  key Fieldname
}
where RuleRoles = Roles
  and Rnk       >= 2
