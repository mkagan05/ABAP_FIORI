@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub integration call log'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
define view entity ZC_DH_IntLog
  as select from zdh_int_log
{
  key log_id     as LogId,
      @UI.lineItem: [{ position: 10 }]
      @UI.selectionField: [{ position: 10 }]
      ts         as Ts,
      @UI.lineItem: [{ position: 20 }]
      @UI.selectionField: [{ position: 20 }]
      code       as Code,
      @UI.lineItem: [{ position: 30 }]
      @UI.selectionField: [{ position: 30 }]
      op         as Op,
      @UI.lineItem: [{ position: 40 }]
      @UI.selectionField: [{ position: 40 }]
      ms         as Ms,
      @UI.lineItem: [{ position: 50 }]
      @UI.selectionField: [{ position: 50 }]
      log_result as Outcome,
      @UI.lineItem: [{ position: 60 }]
      @UI.selectionField: [{ position: 60 }]
      msg        as Msg,
      @UI.lineItem: [{ position: 70 }]
      @UI.selectionField: [{ position: 70 }]
      server_id  as ServerId
}
