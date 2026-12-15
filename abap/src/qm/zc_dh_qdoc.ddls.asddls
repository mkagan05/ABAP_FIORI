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
      cast( coalesce( _Count.AckDone, 0 ) as abap.int4 )  as AckDone,
      cast( coalesce( _Count.AckTotal, 0 ) as abap.int4 ) as AckTotal,
      cast( coalesce( _Count.AckLate, 0 ) as abap.int4 )  as AckLate,
      cast( case when _MyCh.Uname is null then ' ' else 'X' end as abap_boolean ) as CanEdit,
      CreatedAt,
      ChangedAt,
      /* Associations */
      _Dist : redirected to composition child ZC_DH_QDist,
      _Visible
}
