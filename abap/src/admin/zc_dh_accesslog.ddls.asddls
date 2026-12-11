@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub personal data access log'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
define view entity ZC_DH_AccessLog
  as select from zdh_access_log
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
      doc_id     as DocId,
      @UI.lineItem: [{ position: 40 }]
      @UI.selectionField: [{ position: 40 }]
      ver_no     as VerNo,
      @UI.lineItem: [{ position: 50 }]
      @UI.selectionField: [{ position: 50 }]
      action     as Action,
      @UI.lineItem: [{ position: 60 }]
      @UI.selectionField: [{ position: 60 }]
      channel    as Channel,
      @UI.lineItem: [{ position: 70 }]
      @UI.selectionField: [{ position: 70 }]
      ip         as Ip
}
