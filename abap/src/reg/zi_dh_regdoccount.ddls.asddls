@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub registry attachment count'
define view entity ZI_DH_RegDocCount
  as select from zdh_reg_doc
{
  key reg_id                      as RegId,
      count( * ) as AttCount
}
group by reg_id
