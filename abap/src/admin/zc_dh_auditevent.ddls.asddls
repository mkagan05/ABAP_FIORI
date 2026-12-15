@AccessControl.authorizationCheck: #MANDATORY
@Metadata.ignorePropagatedAnnotations: true
@EndUserText.label: 'DocHub audit event'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
// Kod: V görüntüledi, D indirdi, U yükledi, E indeks değiştirdi, F onayladı/karar verdi, P yazdırdı,
// ! erişim reddedildi, R rol atadı, O diğer. Target: belge başlığı (belge olaylarında).
define view entity ZC_DH_AuditEvent
  as select from    zdh_audit as Aud
    left outer join zdh_doc   as Doc on Doc.doc_id = Aud.obj_id
{
  key Aud.log_id   as LogId,
      Aud.ts       as Ts,
      Aud.uname    as Uname,
      cast( case
        when Aud.action = 'DENY' then '!'
        when Aud.action = 'NEWVER' or Aud.action = 'UP' then 'U'
        when Aud.obj_type = 'DOC' and Aud.action = 'CREATE' then 'U'
        when Aud.action = 'INDEX_ADD' or Aud.action = 'INDEX_CHG' or Aud.action = 'INDEX_DEL' then 'E'
        when Aud.obj_type = 'USERROLE' and Aud.action = 'CREATE' then 'R'
        when Aud.action = 'DECIDE' or Aud.action = 'APPROVE' then 'F'
        when Aud.action = 'PRINT' then 'P'
        else 'O'
      end as abap.char(1) ) as Code,
      Aud.action   as Action,
      Aud.obj_type as ObjType,
      Aud.obj_id   as ObjId,
      Doc.title    as Target,
      Aud.channel  as Channel,
      Aud.ip       as Ip
}
union all
  select from       zdh_access_log as Acc
    left outer join zdh_doc        as Doc on Doc.doc_id = Acc.doc_id
{
  key Acc.log_id                              as LogId,
      Acc.ts                                  as Ts,
      Acc.uname                               as Uname,
      cast( case when Acc.action = 'DOWN' or Acc.action = 'MPDF' then 'D' else 'V' end as abap.char(1) ) as Code,
      cast( Acc.action as abap.char(10) )     as Action,
      cast( 'DOC' as abap.char(10) )          as ObjType,
      Acc.doc_id                              as ObjId,
      Doc.title                               as Target,
      Acc.channel                             as Channel,
      Acc.ip                                  as Ip
}
union all
  select from       zdh_wf_task as Task
    inner join      zdh_wf_inst as Inst on Inst.inst_id = Task.inst_id
    left outer join zdh_doc     as Doc  on Doc.doc_id = Inst.doc_id
{
  key Task.task_id                            as LogId,
      Task.decided_at                         as Ts,
      Task.decided_by                         as Uname,
      cast( 'F' as abap.char(1) )             as Code,
      cast( Task.decision as abap.char(10) )  as Action,
      cast( 'WF' as abap.char(10) )           as ObjType,
      Inst.doc_id                             as ObjId,
      Doc.title                               as Target,
      cast( 'F' as abap.char(1) )             as Channel,
      cast( ' ' as abap.char(45) )            as Ip
}
where Task.decided_at > 0
