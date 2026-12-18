@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub folders per cabinet template'
// Şablonla açılmış klasör sayısı (Kabinet şablonları ekranı, M7c Ruling 7).
define view entity ZI_DH_CabTplFolders
  as select from zdh_folder
{
  key tpl_id   as TplId,
      count(*) as FolderCount
}
where tpl_id <> hextobin( '00000000000000000000000000000000' )
group by tpl_id
