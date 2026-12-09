@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub registry unit and folder path'
// Liste ve ayrıntıdaki birim yolu (üst birim / birim) ve klasör yolu (kök / yıl / ay), kullanıcı dilinde.
define view entity ZI_DH_RegPath
  as select from    zdh_reg          as Reg
    left outer join zdh_org          as Org   on Org.org_id = Reg.org_id
    left outer join ZI_DH_OrgText    as OrgT  on OrgT.OrgId = Reg.org_id
    left outer join ZI_DH_OrgText    as ParT  on ParT.OrgId = Org.parent_id
    left outer join zdh_folder       as Fld   on Fld.folder_id = Reg.folder_id
    left outer join ZI_DH_FolderText as FldT  on FldT.FolderId = Reg.folder_id
    left outer join zdh_folder       as Yr    on Yr.folder_id = Fld.parent_id
    left outer join ZI_DH_FolderText as YrT   on YrT.FolderId = Fld.parent_id
    left outer join ZI_DH_FolderText as RootT on RootT.FolderId = Yr.parent_id
{
  key Reg.reg_id as RegId,
      cast( case when ParT.Text is null then OrgT.Text
                 else concat_with_space( concat( ParT.Text, ' /' ), OrgT.Text, 1 ) end as abap.char(200) ) as OrgPath,
      cast( case when RootT.Text is not null
                 then concat_with_space( concat_with_space( concat( RootT.Text, ' /' ), concat( YrT.Text, ' /' ), 1 ),
                                         FldT.Text, 1 )
                 when YrT.Text is not null then concat_with_space( concat( YrT.Text, ' /' ), FldT.Text, 1 )
                 else FldT.Text end as abap.char(200) ) as FolderPath
}
