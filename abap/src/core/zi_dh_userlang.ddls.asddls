@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub language of the session user'
// ZCL_DH_LANGUAGE=>get_user_language'ın CDS karşılığı: ZDH_USER_PREF.lang; yoksa ZDH_CONFIG DEFAULT_LANG
// (satır var ama dili boşsa yok sayılır: yalnız varsayılan klasör kaydedilmiş olabilir); yoksa DEFAULT_LANG
// (küçük harf tr/en/ru/uz); yoksa oturum dili T→tr, R→ru, diğer → en. T000 yalnız tek satırlık kaynak.
define view entity ZI_DH_UserLang
  as select from    t000
    left outer join zdh_user_pref as Pref on  Pref.uname = $session.user
                                          and Pref.lang  <> ''
    left outer join zdh_config    as Cfg  on  Cfg.conf_key = 'DEFAULT_LANG'
                                          and (    Cfg.conf_value = 'tr' or Cfg.conf_value = 'en'
                                                or Cfg.conf_value = 'ru' or Cfg.conf_value = 'uz' )
{
  key $session.user as Uname,
  cast( coalesce( Pref.lang,
                  coalesce( cast( substring( Cfg.conf_value, 1, 2 ) as zdh_lang ),
                            case when $session.system_language = 'T' then 'tr'
                                 when $session.system_language = 'R' then 'ru'
                                 else 'en'
                            end ) ) as zdh_lang ) as Lang
}
