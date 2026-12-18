@EndUserText.label: 'DocHub external share rules'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_COLLAB'
// "Dış paylaşım kuralları" kartı (plan M3 Ruling 3): ZDH_CONFIG değerleri, yoksa varsayılanlar.
define custom entity ZC_DH_ShareRules
{
  key Id          : abap.char(1);
      MaxDays     : abap.int4;
      Domains     : abap.char(255);
      ExtMaxConf  : abap.int4;
      NoPwMaxConf : abap.int4;
      ApproveConf : abap.int4;
      LinksActive : abap_boolean;
      // Paylaşım penceresinin varsayılan süresi (ZDH_CONFIG SHARE_DEFAULT_DAYS, M7b)
      DefaultDays : abap.int4;
}
