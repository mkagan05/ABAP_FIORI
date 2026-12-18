@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub flow name'
// Ad: kullanıcı dili → en → kimlik. Her akışın v1'i vardır (oluşturma ve kopyalama v1 açar).
define view entity ZI_DH_WfFlowText
  as select from    zdh_wf         as Base
    cross join      ZI_DH_UserLang as UserLang
    left outer join zdh_wft        as TextUser on  TextUser.flow_id = Base.flow_id
                                               and TextUser.lang    = UserLang.Lang
    left outer join zdh_wft        as TextEn   on  TextEn.flow_id = Base.flow_id
                                               and TextEn.lang    = 'en'
{
  key Base.flow_id as FlowId,
      cast( coalesce( TextUser.name,
                      coalesce( TextEn.name, cast( Base.flow_id as zdh_text ) ) ) as zdh_text ) as Name
}
where Base.ver = 1
