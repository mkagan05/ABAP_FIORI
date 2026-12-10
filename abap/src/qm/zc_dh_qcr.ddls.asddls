@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub change request'
@Metadata.allowExtensions: true
define root view entity ZC_DH_QCr
  provider contract transactional_query
  as projection on ZR_DH_QCr
{
  key CrId,
      CrNo,
      QdocId,
      _QDoc.Code            as QdocCode,
      _QDoc._Doc.title      as QdocTitle,
      Reason,
      Prio,
      Status,
      Text,
      CreatedBy,
      _CrUser.Name          as CreatedByName,
      CreatedAt,
      DecBy,
      _DecUser.Name         as DecByName,
      DecAt,
      DecNote,
      cast( case when Status = 'N' and _MyDec.Uname is not null then 'X' else ' ' end as abap_boolean ) as CanDecide,
      /* Associations */
      _Visible
}
