@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub language of the session user'
// ZCL_DH_LANGUAGE=>get_user_language'ın CDS karşılığı: ZDH_USER_PREF.lang;
// yoksa oturum dili T→tr, R→ru, diğer → en. T000 yalnız tek satırlık kaynak olarak kullanılır.
define view entity ZI_DH_UserLang
  as select from    t000
    left outer join zdh_user_pref as Pref on Pref.uname = $session.user
{
  $session.user as Uname,
  cast( coalesce( Pref.lang,
                  case $session.system_language
                    when 'T' then 'tr'
                    when 'R' then 'ru'
                    else 'en'
                  end ) as zdh_lang ) as Lang
}
