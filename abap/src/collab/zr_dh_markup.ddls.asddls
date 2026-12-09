@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Markup'
define root view entity ZR_DH_Markup
  as select from zdh_markup
  association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId
  association [0..1] to ZI_DH_WfUserVH as _CreatedByUser on $projection.CreatedBy = _CreatedByUser.Uname
{
  key mark_id            as MarkId,
      doc_id             as DocId,
      ver_no             as VerNo,
      page               as Page,
      kind               as Kind,
      geom               as Geom,
      color              as Color,
      text               as Text,
      stamp              as Stamp,
      created_by         as CreatedBy,
      created_at         as CreatedAt,
      // Arayüz: yalnız sahibinin işaretinde sil düğmesi açık (sunucu 131 ile yine denetler)
      cast( case when created_by = $session.user then 'X' else ' ' end as abap_boolean ) as IsMine,
      _Visible,
      _CreatedByUser
}
