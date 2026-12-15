@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub distribution target text'
// Dağıtım hedefinin adı: WHO rol ve birimde kimliğin büyük harf onaltılık yazımı (32), kişide kullanıcı adı.
define view entity ZI_DH_QWho
  as select from ZI_DH_RoleText as Role
{
  key cast( 'R' as abap.char(1) )                            as Kind,
  key cast( bintohex( Role.RoleId ) as abap.char(40) )       as Who,
      cast( Role.Text as abap.char(80) )                     as Text
}
union
  select from ZI_DH_OrgText as Org
{
  key cast( 'U' as abap.char(1) )                            as Kind,
  key cast( bintohex( Org.OrgId ) as abap.char(40) )         as Who,
      cast( Org.Text as abap.char(80) )                      as Text
}
union
  select from ZI_DH_WfUserVH as Usr
{
  key cast( 'K' as abap.char(1) )                            as Kind,
  key cast( Usr.Uname as abap.char(40) )                     as Who,
      cast( Usr.Name as abap.char(80) )                      as Text
}
