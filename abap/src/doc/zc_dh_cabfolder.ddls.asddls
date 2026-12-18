@EndUserText.label: 'DocHub cabinet folder'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CABFOLDER'
// M7d Ruling 6: kullanıcıya açık klasör ağacı. Görünürlük sağlayıcıda (ZCL_DH_CAB_AUTH=>visible_folders):
// kökte V biti ve klasör kurallarıyla engelli olmama; yönetici hepsini görür. Perms = kökteki V/C/U/A/X bitleri.
define custom entity ZC_DH_CabFolder
{
  key FolderId  : sysuuid_x16;
      ParentId  : sysuuid_x16;
      RootId    : sysuuid_x16;
      TplId     : sysuuid_x16;
      TplName   : zdh_text;
      LvlSeq    : abap.int4;
      LvlName   : abap.char(40);
      Name      : zdh_text;
      Meta      : abap.sstring(1333);
      NoInherit : abap_boolean;
      OrgId     : sysuuid_x16;
      SapMatch  : abap_boolean;
      DynAuth   : abap_boolean;
      DocCount  : abap.int4;
      Perms     : abap.int4;
}
