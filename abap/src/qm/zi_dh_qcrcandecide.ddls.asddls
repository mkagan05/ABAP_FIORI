@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub change request decide flag'
// Oturum kullanıcısı açık talebe karar verebilir mi (ZI_DH_QDecider). Her talep için bir satır;
// projeksiyonda yol üzerinde IS NULL kullanılamadığı için bayrak burada hesaplanır.
define view entity ZI_DH_QCrCanDecide
  as select from    zdh_qcr        as Cr
    left outer join ZI_DH_QDecider as Dec on  Dec.QdocId = Cr.qdoc_id
                                          and Dec.Uname  = $session.user
{
  key Cr.cr_id as CrId,
      cast( case when Cr.status = 'N' and Dec.Uname is not null then 'X' else ' ' end as abap_boolean ) as CanDecide
}
