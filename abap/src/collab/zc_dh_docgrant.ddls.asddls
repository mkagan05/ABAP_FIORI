@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document grant'
// Belgeye özel izinler (salt okuma; oluşturma Share ile). Belgeyi gören görür.
define view entity ZC_DH_DocGrant
  as select from zdh_doc_grant
  association [0..*] to ZI_DH_DocVisible as _Visible   on $projection.DocId = _Visible.DocId
  association [0..1] to ZI_DH_WfUserVH   as _User      on $projection.Uname = _User.Uname
  association [0..1] to ZI_DH_WfUserVH   as _GrantedBy on $projection.GrantedBy = _GrantedBy.Uname
{
  key doc_id          as DocId,
  key uname           as Uname,
      _User.Name      as UserName,
      perm            as Perm,
      valid_to        as ValidTo,
      granted_by      as GrantedBy,
      _GrantedBy.Name as GrantedByName,
      granted_at      as GrantedAt,
      share_id        as ShareId,
      _Visible
}
