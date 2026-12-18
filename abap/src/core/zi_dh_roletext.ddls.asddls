@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub role text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_RoleText
  as select from    zdh_role       as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_rolet      as TextUser on TextUser.role_id = Base.role_id
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_rolet      as TextEn   on TextEn.role_id = Base.role_id
                                                    and TextEn.lang = 'en'
{
  key Base.role_id      as RoleId,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.code as zdh_text ) ) ) as zdh_text ) as Text
}
