@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub value list entry text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_VListText
  as select from    zdh_vlistv     as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_vlistt     as TextUser on TextUser.vlist = Base.vlist
                                                    and TextUser.val_code = Base.val_code
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_vlistt     as TextEn   on TextEn.vlist = Base.vlist
                                                    and TextEn.val_code = Base.val_code
                                                    and TextEn.lang = 'en'
{
  key Base.vlist        as Vlist,
  key Base.val_code     as ValCode,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.val_code as zdh_text ) ) ) as zdh_text ) as Text
}
