@EndUserText.label: 'DocHub flow function parameter'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_WF_FUNC_Q'
// SAP fonksiyonunun (FuncName) ya da kod sınıfının (ClassName) parametreleri; biri filtrede zorunlu, yoksa boş.
// Fonksiyon: Kind I/E/C/T, Fields yapı/tablo alanları (JSON dizi). Sınıf: Kind I/O, Type S/N/D/B.
// Hesap: ZCL_DH_WF_IFACE; sınıf yalnız izin listesindeyse oluşturulur.
define custom entity ZC_DH_WfFuncParam
{
  key FuncName  : abap.char( 30 );
  key ClassName : abap.char( 30 );
  key Param     : abap.char( 30 );
      Kind      : abap.char( 1 );
      Type      : abap.char( 132 );
      Optional  : abap_boolean;
      Fields    : abap.string( 0 );
}
