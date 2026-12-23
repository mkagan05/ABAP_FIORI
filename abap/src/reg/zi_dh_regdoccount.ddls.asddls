@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub registry attachment count'
// Her kayıt için bir satır (ek yoksa 0): projeksiyon coalesce kullanamaz, yol doğrudan okunur.
define view entity ZI_DH_RegDocCount
  as select from    zdh_reg     as Reg
    left outer join zdh_reg_doc as Att on Att.reg_id = Reg.reg_id
{
  key Reg.reg_id as RegId,
      cast( sum( case when Att.reg_id is null then 0 else 1 end ) as abap.int4 ) as AttCount
}
group by Reg.reg_id
