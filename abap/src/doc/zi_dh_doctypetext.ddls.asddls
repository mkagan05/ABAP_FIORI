@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub document type text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_DocTypeText
  as select from    zdh_dtype      as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_dtypet     as TextUser on TextUser.doctype = Base.doctype
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_dtypet     as TextEn   on TextEn.doctype = Base.doctype
                                                    and TextEn.lang = 'en'
{
  key Base.doctype      as Doctype,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.doctype as zdh_text ) ) ) as zdh_text ) as Text
}
