@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Content server'
define root view entity ZR_DH_Server
  as select from zdh_server
{
  key server_id          as ServerId,
      host               as Host,
      dest               as Dest,
      descr              as Descr,
      version            as Version,
      cert_to            as CertTo,
      disk_pct           as DiskPct,
      status             as Status,
      last_test_at       as LastTestAt,
      last_ms            as LastMs
}
