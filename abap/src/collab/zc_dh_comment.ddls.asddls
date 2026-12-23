@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Comment'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Comment
  provider contract transactional_query
  as projection on ZR_DH_Comment
{
  key CommentId,
      DocId,
      Uname,
      CreatedAt,
      Text,
      Mentions,
      _UnameUser.Name as UserName,
      _Visible,
      _UnameUser
}
