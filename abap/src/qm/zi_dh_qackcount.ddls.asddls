@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub read acknowledgement counts'
// Güncel revizyonun okuma onayı sayıları (plan M6 Ruling 7). Gecikti: bekliyor ve son tarihi geçmiş.
define view entity ZI_DH_QAckCount
  as select from zdh_qack as Ack
    inner join   zdh_qdoc as Q on  Q.qdoc_id = Ack.qdoc_id
                               and Q.rev     = Ack.rev
{
  key Ack.qdoc_id as QdocId,
      cast( sum( case when Ack.status = 'D' then 1 else 0 end ) as abap.int4 ) as AckDone,
      cast( count( * ) as abap.int4 )                                          as AckTotal,
      cast( sum( case when Ack.status = 'P' and Ack.due_date < $session.system_date
                      then 1 else 0 end ) as abap.int4 )                       as AckLate
}
group by Ack.qdoc_id
