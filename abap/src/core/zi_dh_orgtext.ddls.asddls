@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub org unit text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_OrgText
  as select from    zdh_org        as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_orgt       as TextUser on TextUser.org_id = Base.org_id
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_orgt       as TextEn   on TextEn.org_id = Base.org_id
                                                    and TextEn.lang = 'en'
{
  key Base.org_id       as OrgId,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.code as zdh_text ) ) ) as zdh_text ) as Text
}
