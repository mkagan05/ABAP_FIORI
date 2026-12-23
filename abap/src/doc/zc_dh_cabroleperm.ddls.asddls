@EndUserText.label: 'DocHub cabinet role permission'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CABFOLDER'
// M7d Ruling 12: görünür kabinet köklerinin rol izinleri (ZDH_ROLE_APP AREA 'CAB'). RootId süzgeci zorunlu.
define custom entity ZC_DH_CabRolePerm
{
  key RootId   : sysuuid_x16;
  key RoleId   : sysuuid_x16;
      RoleText : zdh_text;
      Bits     : abap.int4;
}
