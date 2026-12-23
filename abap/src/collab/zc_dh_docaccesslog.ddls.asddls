@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document access log'
// Belge erişim günlüğü bölümü (plan M3 Ruling 11): yalnız yönetici ve belgeyi oluşturan görür.
define view entity ZC_DH_DocAccessLog
  as select from zdh_access_log
  association [1..1] to zdh_doc        as _Doc  on $projection.DocId = _Doc.doc_id
  association [0..1] to ZI_DH_WfUserVH as _User on $projection.Uname = _User.Uname
{
  key log_id     as LogId,
      doc_id     as DocId,
      ts         as Ts,
      uname      as Uname,
      _User.Name as UserName,
      ver_no     as VerNo,
      action     as Action,
      _Doc
}
