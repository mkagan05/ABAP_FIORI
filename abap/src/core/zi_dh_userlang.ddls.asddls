@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub language of the session user'
// ZCL_DH_LANGUAGE=>get_user_language'ın CDS karşılığı: ZDH_USER_PREF.lang; yoksa ZDH_CONFIG DEFAULT_LANG
// (satır var ama dili boşsa yok sayılır: yalnız varsayılan klasör kaydedilmiş olabilir); yoksa DEFAULT_LANG
// (küçük harf tr/en/ru/uz); yoksa oturum dili T→tr, R→ru, diğer → en.
// 7.57'de oturum değişkeni CASE koşulunda kullanılamıyor: oturum dili T002'den okunur.
// Tek satırlık kaynak T002'dir (anahtar SPRAS = oturum dili). T000 kullanılmaz: istemciler arası tablodur,
// her istemci için bir satır verir ve bu görünüme dayanan bütün metin görünümlerini çoğaltırdı.
define view entity ZI_DH_UserLang
  as select from    t002          as Sess
    left outer join zdh_user_pref as Pref on  Pref.uname = $session.user
                                          and Pref.lang  <> ''
    left outer join zdh_config    as Cfg  on  Cfg.conf_key = 'DEFAULT_LANG'
                                          and (    Cfg.conf_value = 'tr' or Cfg.conf_value = 'en'
                                                or Cfg.conf_value = 'ru' or Cfg.conf_value = 'uz' )
{
  key $session.user as Uname,
  cast( coalesce( Pref.lang,
                  coalesce( cast( substring( Cfg.conf_value, 1, 2 ) as zdh_lang ),
                            case Sess.laiso when 'TR' then 'tr'
                                            when 'RU' then 'ru'
                                            else 'en'
                            end ) ) as zdh_lang ) as Lang
}
where
  Sess.spras = $session.system_language
