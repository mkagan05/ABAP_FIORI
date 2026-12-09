@EndUserText.label: 'DocHub flow validation issue'
define abstract entity ZA_DH_WfIssue
{
  Severity : abap.char( 1 );
  Msgno    : symsgno;
  StepId   : zdh_wf_step_id;
  Message  : abap.char( 220 );
}
