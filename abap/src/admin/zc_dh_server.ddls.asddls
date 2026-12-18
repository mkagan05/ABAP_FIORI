@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'Content server'
@Metadata.allowExtensions: true
define root view entity ZC_DH_Server
  provider contract transactional_query
  as projection on ZR_DH_Server
{
  key ServerId,
      Host,
      Dest,
      Descr,
      Version,
      CertTo,
      DiskPct,
      Status,
      LastTestAt,
      LastMs
}
