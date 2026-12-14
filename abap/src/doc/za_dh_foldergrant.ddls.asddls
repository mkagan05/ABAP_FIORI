@EndUserText.label: 'DocHub folder access parameter'
define abstract entity ZA_DH_FolderGrant
{
  FolderId      : sysuuid_x16;
  PrincipalKind : abap.char(1);
  Principal     : abap.char(40);
  Effect        : abap.char(1);
}
