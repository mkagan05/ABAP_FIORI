@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub index field text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_FieldText
  as select from    zdh_dtfld      as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_dtfldt     as TextUser on TextUser.doctype = Base.doctype
                                                    and TextUser.fieldname = Base.fieldname
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_dtfldt     as TextEn   on TextEn.doctype = Base.doctype
                                                    and TextEn.fieldname = Base.fieldname
                                                    and TextEn.lang = 'en'
{
  key Base.doctype      as Doctype,
  key Base.fieldname    as Fieldname,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.fieldname as zdh_text ) ) ) as zdh_text ) as Text
}
