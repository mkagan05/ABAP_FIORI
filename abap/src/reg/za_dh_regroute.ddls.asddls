@EndUserText.label: 'DocHub correspondence route'
// Evrak eylemi route.
define abstract entity ZA_DH_RegRoute
{
  OrgId    : sysuuid_x16;
  Resp     : syuname;
  Note     : abap.char(255);
}
