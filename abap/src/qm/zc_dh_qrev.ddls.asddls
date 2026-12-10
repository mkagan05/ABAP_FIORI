@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub controlled document revisions'
// Revizyon geçmişi (salt okunur). Özet boşsa nihai sürümle yürürlüğe girmiştir: istemci "Nihai sürüm" yazar.
define view entity ZC_DH_QRev
  as select from zdh_qrev
  association [0..*] to ZI_DH_QDocVisible as _Visible  on $projection.QdocId = _Visible.QdocId
  association [0..1] to ZI_DH_WfUserVH    as _RelUser  on $projection.RelBy = _RelUser.Uname
{
  key qdoc_id       as QdocId,
  key rev           as Rev,
      eff_from      as EffFrom,
      eff_to        as EffTo,
      summary       as Summary,
      rel_by        as RelBy,
      _RelUser.Name as RelByName,
      rel_at        as RelAt,
      _Visible
}
