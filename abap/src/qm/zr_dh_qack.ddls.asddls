@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub read acknowledgement'
// Okuma onayı (plan M6 Ruling 2, 4). Gecikti saklanmaz: bekliyor ve son tarih geçmişse StatusShown = L.
define root view entity ZR_DH_QAck
  as select from zdh_qack
  association [0..*] to ZI_DH_QDocCh   as _Ch       on $projection.QdocId = _Ch.QdocId
  association [0..1] to ZR_DH_QDoc     as _QDoc     on $projection.QdocId = _QDoc.QdocId
  association [0..1] to ZI_DH_WfUserVH as _User     on $projection.Uname = _User.Uname
{
  key qdoc_id  as QdocId,
  key rev      as Rev,
  key uname    as Uname,
      due_date as DueDate,
      status   as Status,
      cast( case when status = 'P' and due_date <> '00000000' and due_date < $session.system_date
                 then 'L' else status end as abap.char(1) ) as StatusShown,
      ack_at   as AckAt,
      cast( case when uname = $session.user then 'X' else ' ' end as abap_boolean ) as IsMine,
      _Ch,
      _QDoc,
      _User
}
