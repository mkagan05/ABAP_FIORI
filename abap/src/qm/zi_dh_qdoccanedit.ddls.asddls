@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub quality doc edit flag for user'
// Oturum kullanıcısı dokümanı düzenleyebilir mi (ZI_DH_QDocCh). Her doküman için bir satır;
// projeksiyonda yol üzerinde IS NULL kullanılamadığı için bayrak burada hesaplanır.
define view entity ZI_DH_QDocCanEdit
  as select from    zdh_qdoc     as Q
    left outer join ZI_DH_QDocCh as Ch on  Ch.QdocId = Q.qdoc_id
                                       and Ch.Uname  = $session.user
{
  key Q.qdoc_id as QdocId,
      cast( case when Ch.Uname is null then ' ' else 'X' end as abap_boolean ) as CanEdit
}
