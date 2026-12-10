@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub read acknowledgement'
@Metadata.allowExtensions: true
define root view entity ZC_DH_QAck
  provider contract transactional_query
  as projection on ZR_DH_QAck
{
  key QdocId,
  key Rev,
  key Uname,
      _User.Name           as UserName,
      _QDoc.Code           as QdocCode,
      _QDoc._Doc.title     as QdocTitle,
      _QDoc.DocId          as DocId,
      DueDate,
      Status,
      StatusShown,
      AckAt,
      IsMine,
      /* Associations */
      _Ch
}
