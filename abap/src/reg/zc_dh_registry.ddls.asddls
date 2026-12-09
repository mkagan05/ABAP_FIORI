@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub correspondence'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Registry
  provider contract transactional_query
  as projection on ZR_DH_Registry
{
  key RegId,
      RegNo,
      Dir,
      RegDate,
      Party,
      ExtNo,
      Subject,
      Rtype,
      Channel,
      OrgId,
      _Path.OrgPath       as OrgPath,
      Resp,
      _RespUser.Name      as RespName,
      DueRule,
      DueDate,
      Status,
      StatusShown,
      IsOverdue,
      OverdueDays,
      ConfLevel,
      RefId,
      _Ref.reg_no         as RefNo,
      FolderId,
      _Path.FolderPath    as FolderPath,
      _Main.doc_id        as MainDocId,
      cast( coalesce( _Count.AttCount, 0 ) as abap.int4 ) as AttCount,
      CreatedBy,
      _CreatedByUser.Name as CreatedByName,
      CreatedAt,
      ChangedAt,
      /* Associations */
      _Visible
}
