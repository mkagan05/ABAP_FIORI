@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Comment'
define root view entity ZR_DH_Comment
  as select from zdh_comment
  association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId
  association [0..1] to ZI_DH_WfUserVH as _UnameUser on $projection.Uname = _UnameUser.Uname
{
  key comment_id         as CommentId,
      doc_id             as DocId,
      uname              as Uname,
      created_at         as CreatedAt,
      text               as Text,
      mentions           as Mentions,
      _Visible,
      _UnameUser
}
