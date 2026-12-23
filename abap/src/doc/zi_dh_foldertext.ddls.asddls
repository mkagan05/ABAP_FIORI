@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folder text'
// Metin: kullanıcı dili → en → teknik ad (spec §16).
define view entity ZI_DH_FolderText
  as select from    zdh_folder     as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_foldert    as TextUser on TextUser.folder_id = Base.folder_id
                                                    and TextUser.lang = UserLang.Lang
    left outer join zdh_foldert    as TextEn   on TextEn.folder_id = Base.folder_id
                                                    and TextEn.lang = 'en'
{
  key Base.folder_id    as FolderId,
      cast( coalesce( TextUser.text,
                      coalesce( TextEn.text, cast( Base.code as zdh_text ) ) ) as zdh_text ) as Text
}
