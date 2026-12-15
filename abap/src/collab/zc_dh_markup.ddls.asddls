@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Markup'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Markup
  provider contract transactional_query
  as projection on ZR_DH_Markup
{
  key MarkId,
      DocId,
      VerNo,
      PageNo,
      Kind,
      Geom,
      Color,
      Text,
      Stamp,
      CreatedBy,
      CreatedAt,
      IsMine,
      _CreatedByUser.Name as CreatedByName,
      _Visible,
      _CreatedByUser
}
