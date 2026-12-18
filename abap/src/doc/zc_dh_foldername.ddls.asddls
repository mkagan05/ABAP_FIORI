@EndUserText.label: 'DocHub visible folder name'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CABFOLDER'
// Klasör adı listesi (FolderName). Ham metin görünümü (ZI_DH_FolderText) her klasörün adını verirdi;
// burada yalnız kullanıcıya açık klasörler döner (ZCL_DH_CAB_AUTH=>visible_folders: kökte V biti, engel yok).
define custom entity ZC_DH_FolderName
{
  key FolderId : sysuuid_x16;
      Text     : zdh_text;
}
