@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub correspondence history'
// Evrak geçmişi (Ruling 1); ekran RegId süzgeciyle okur.
define view entity ZC_DH_RegLog
  as select from zdh_reg_log
  association [0..1] to ZI_DH_WfUserVH   as _User     on $projection.Uname = _User.Uname
  association [0..1] to ZI_DH_WfUserVH   as _RespUser on $projection.Resp = _RespUser.Uname
  association [0..1] to ZI_DH_OrgText    as _OrgText  on $projection.OrgId = _OrgText.OrgId
  association [0..*] to ZI_DH_RegVisible as _Visible  on $projection.RegId = _Visible.RegId
{
  key reg_id         as RegId,
  key log_no         as LogNo,
      ts             as Ts,
      event          as Event,
      uname          as Uname,
      _User.Name     as UserName,
      org_id         as OrgId,
      _OrgText.Text  as OrgPath,
      resp           as Resp,
      _RespUser.Name as RespName,
      note           as Note,
      _Visible
}
