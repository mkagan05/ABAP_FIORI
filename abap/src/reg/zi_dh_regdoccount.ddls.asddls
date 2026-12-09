@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub registry attachment count'
define view entity ZI_DH_RegDocCount
  as select from zdh_reg_doc
{
  key reg_id                      as RegId,
      cast( count( * ) as abap.int4 ) as AttCount
}
group by reg_id
