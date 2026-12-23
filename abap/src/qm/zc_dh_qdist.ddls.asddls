@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub controlled document distribution'
@Metadata.allowExtensions: true
define view entity ZC_DH_QDist
  as projection on ZR_DH_QDist
{
  key QdocId,
  key DistId,
      Kind,
      Who,
      _Who.Text as WhoText,
      AckReq,
      /* Associations */
      _QDoc : redirected to parent ZC_DH_QDoc,
      _Visible
}
