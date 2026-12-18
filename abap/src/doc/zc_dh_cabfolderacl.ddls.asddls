@EndUserText.label: 'DocHub cabinet folder rule'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_CABFOLDER'
// M7d Ruling 12: görünür klasörlerin erişim kuralları (ZDH_FOLDER_ACL), salt okunur. FolderId süzgeci zorunlu.
define custom entity ZC_DH_CabFolderAcl
{
  key FolderId      : sysuuid_x16;
  key PrincipalKind : zdh_principal_kind;
  key Principal     : zdh_principal;
  key Effect        : zdh_acl_effect;
      PrincipalText : zdh_text;
      Inherit       : abap_boolean;
}
