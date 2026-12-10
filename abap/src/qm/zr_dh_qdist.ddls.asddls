@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub controlled document distribution'
// Dağıtım satırı: R rol, U birim (alt birimlerle), K kişi. WHO rol/birimde kimliğin onaltılık yazımı.
define view entity ZR_DH_QDist
  as select from zdh_qdist
  association to parent ZR_DH_QDoc        as _QDoc    on  $projection.QdocId = _QDoc.QdocId
  association [0..*] to ZI_DH_QDocVisible as _Visible on  $projection.QdocId = _Visible.QdocId
  association [0..1] to ZI_DH_QWho        as _Who     on  $projection.Kind = _Who.Kind
                                                      and $projection.Who  = _Who.Who
{
  key qdoc_id as QdocId,
  key dist_id as DistId,
      kind    as Kind,
      who     as Who,
      ack_req as AckReq,
      _QDoc,
      _Visible,
      _Who
}
