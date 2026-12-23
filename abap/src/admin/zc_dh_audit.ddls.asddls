@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub audit log'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
define view entity ZC_DH_Audit
  as select from zdh_audit
{
  key log_id     as LogId,
      @UI.lineItem: [{ position: 10 }]
      @UI.selectionField: [{ position: 10 }]
      ts         as Ts,
      @UI.lineItem: [{ position: 20 }]
      @UI.selectionField: [{ position: 20 }]
      uname      as Uname,
      @UI.lineItem: [{ position: 30 }]
      @UI.selectionField: [{ position: 30 }]
      obj_type   as ObjType,
      @UI.lineItem: [{ position: 40 }]
      @UI.selectionField: [{ position: 40 }]
      obj_id     as ObjId,
      @UI.lineItem: [{ position: 50 }]
      @UI.selectionField: [{ position: 50 }]
      action     as Action,
      @UI.lineItem: [{ position: 60 }]
      @UI.selectionField: [{ position: 60 }]
      detail     as Detail
}
