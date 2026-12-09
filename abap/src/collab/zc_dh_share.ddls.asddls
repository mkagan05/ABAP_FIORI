@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub share'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Share
  provider contract transactional_query
  as projection on ZR_DH_Share
{
  key ShareId,
      TargetKind,
      TargetId,
      Kind,
      Recipient,
      Perm,
      ExpiresAt,
      HasPassword,
      MaxViews,
      Views,
      Watermark,
      OtpReq,
      NotifyRead,
      Status,
      EffStatus,
      Subject,
      Message,
      CreatedBy,
      _CreatedByUser.Name as CreatedByName,
      CreatedAt,
      DecidedBy,
      DecidedAt,
      DocTitle,
      DocType,
      _DocManager
}
