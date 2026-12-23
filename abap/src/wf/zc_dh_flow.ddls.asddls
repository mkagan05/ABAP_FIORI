@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub flow definition'
// Akış tanımları herkese okunur (gizli bilgi yok); yazma ve eylemler yalnız yönetici.
define root view entity ZC_DH_Flow
  provider contract transactional_query
  as projection on ZR_DH_Flow
{
  key FlowId,
  key Ver,
      Status,
      Name,
      Doctypes,
      Owner,
      ChangedBy,
      ChangedAt,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual Running  : abap.int4,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual AvgHours : abap.dec( 11, 1 ),
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual SlaPct   : abap.dec( 7, 1 ),
      // SAP (func dolu) ya da kod adımı var: yalnız yönetici yayınlar (ZCL_DH_WF_DESIGN=>needs_admin).
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_WF_CALC'
      virtual NeedsAdmin : abap_boolean
}
