@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'DocHub document index value'
// Doctype yalnız okunur: alan metni (ZI_DH_FieldText) için belgeden alınır.
define view entity ZR_DH_DocIndex
  as select from zdh_index as Idx
    inner join   zdh_doc   as Doc on Doc.doc_id = Idx.doc_id
  association to parent ZR_DH_Document  as _Document  on $projection.DocId = _Document.DocId
  association [0..1] to ZI_DH_FieldText as _FieldText on  $projection.Doctype   = _FieldText.Doctype
                                                     and $projection.Fieldname = _FieldText.Fieldname
  // M7a Ruling 6: oturum kişisinin bu alandaki kuralı (yoksa serbest).
  association [0..1] to ZI_DH_MyFieldRule as _Rule  on  $projection.Doctype   = _Rule.Doctype
                                                     and $projection.Fieldname = _Rule.Fieldname
{
  key Idx.doc_id    as DocId,
  key Idx.fieldname as Fieldname,
      Doc.doctype   as Doctype,
      Idx.value_c   as ValueC,
      Idx.value_n   as ValueN,
      Idx.value_d   as ValueD,
      Idx.value_s   as ValueStr,
      _Rule.Rnk     as RuleRank,
      _Document,
      _FieldText,
      _Rule
}
