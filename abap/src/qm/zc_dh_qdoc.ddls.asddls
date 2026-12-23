@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub controlled document'
@Metadata.allowExtensions: true
define root view entity ZC_DH_QDoc
  provider contract transactional_query
  as projection on ZR_DH_QDoc
{
  key QdocId,
      Code,
      DocId,
      _Doc.title          as DocTitle,
      Cat,
      ProcCode,
      OrgId,
      _Org.Text           as OrgPath,
      Rev,
      Status,
      EffDate,
      ReviewMonths,
      NextReview,
      ReviewLate,
      ReviewSoon,
      AckReq,
      CrId,
      _Cr.cr_no           as CrNo,
      WdReason,
      Owner,
      _OwnerUser.Name     as OwnerName,
      _Count.AckDone      as AckDone,
      _Count.AckTotal     as AckTotal,
      _Count.AckLate      as AckLate,
      _MyCh.CanEdit       as CanEdit,
      CreatedAt,
      ChangedAt,
      /* Associations */
      _Dist : redirected to composition child ZC_DH_QDist,
      _Visible
}
