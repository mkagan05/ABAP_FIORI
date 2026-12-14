@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub document'
@Metadata.allowExtensions: true
@ObjectModel.semanticKey: ['Title']
define root view entity ZC_DH_Document
  provider contract transactional_query
  as projection on ZR_DH_Document
  // M7a Ruling 6: maskelenmiş dizin değerleri (salt okunur; ham değer ZC_DH_DocIndex'te verilmez).
  association [0..*] to ZC_DH_DocIndexMasked as _IndexMasked on $projection.DocId = _IndexMasked.DocId
{
  key DocId,
      @ObjectModel.text.element: ['DocTypeText']
      Doctype,
      _DocTypeText.Text as DocTypeText,
      // Belge türüne atanmış akış; nesne sayfasında "Akış başlat" yalnız doluysa görünür.
      _DocType.WfId     as WfId,
      Title,
      @ObjectModel.text.element: ['OrgText']
      OrgId,
      _OrgText.Text     as OrgText,
      ConfLevel,
      Status,
      CurVer,
      TrashedAt,
      CheckedOutBy,
      _CoUser.Name      as CheckedOutByName,
      CheckedOutAt,
      CheckedOutByMe,
      FinalLock,
      Hold,
      HoldReason,
      HoldBy,
      _HoldUser.Name    as HoldByName,
      HoldAt,
      CreatedBy,
      CreatedAt,
      ChangedBy,
      ChangedAt,
      LocalLastChanged,
      _Versions : redirected to composition child ZC_DH_DocVersion,
      _Index    : redirected to composition child ZC_DH_DocIndex,
      _Folders  : redirected to composition child ZC_DH_DocFolder,
      _Objects  : redirected to composition child ZC_DH_DocObject,
      _IndexMasked,
      _Visible,
      _Editor,
      _DocTypeText,
      _OrgText
}
