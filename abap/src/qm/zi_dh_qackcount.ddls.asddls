@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub read acknowledgement counts'
// Güncel revizyonun okuma onayı sayıları (plan M6 Ruling 7). Gecikti: bekliyor ve son tarihi geçmiş.
// Her doküman için bir satır (onay yoksa 0): projeksiyon coalesce/case kullanamaz, yol doğrudan okunur.
define view entity ZI_DH_QAckCount
  as select from    zdh_qdoc as Q
    left outer join zdh_qack as Ack on  Ack.qdoc_id = Q.qdoc_id
                                    and Ack.rev     = Q.rev
{
  key Q.qdoc_id as QdocId,
      cast( sum( case when Ack.status = 'D' then 1 else 0 end ) as abap.int4 ) as AckDone,
      cast( sum( case when Ack.status is null then 0 else 1 end ) as abap.int4 ) as AckTotal,
      cast( sum( case when Ack.status = 'P' and Ack.due_date < $session.system_date
                      then 1 else 0 end ) as abap.int4 )                       as AckLate
}
group by Q.qdoc_id
