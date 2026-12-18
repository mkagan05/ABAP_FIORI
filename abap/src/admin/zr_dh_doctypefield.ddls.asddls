@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Index field'
define view entity ZR_DH_DocTypeField
  as select from zdh_dtfld
  association to parent ZR_DH_DocType as _DocType on $projection.Doctype = _DocType.Doctype
{
  key doctype            as Doctype,
  key fieldname          as Fieldname,
      ftype              as Ftype,
      flen               as Flen,
      required           as Required,
      searchable         as Searchable,
      facet              as Facet,
      vlist              as Vlist,
      seq                as Seq,
      sap_src            as SapSrc,
      _DocType
}
