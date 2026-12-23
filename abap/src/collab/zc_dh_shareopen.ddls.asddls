@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub share open'
// Paylaşım açılış günlüğü: sonuç O açıldı, B engellendi (neden: PASSWORD, OTP, EXPIRED, LIMIT, REVOKED…).
define view entity ZC_DH_ShareOpen
  as select from zdh_share_open
  association [1..1] to ZR_DH_Share as _Share on $projection.ShareId = _Share.ShareId
{
  key share_id as ShareId,
  key open_no  as OpenNo,
      opened_at as OpenedAt,
      ip       as Ip,
      open_result as Outcome,
      reason   as Reason,
      _Share
}
