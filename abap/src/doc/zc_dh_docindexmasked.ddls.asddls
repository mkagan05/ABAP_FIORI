@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub masked document index value'
@Metadata.allowExtensions: true
// M7a Ruling 6: oturum kişisinin rollerinde "maskele" (M) kuralı geçerli olan dizin değerleri; yalnız son 4 karakter
// açık (4 ve daha kısa değer tümüyle *). Maske sabit dört yıldızdır: lpad( ) uzunluğu sabit ister, ayrıca değerin
// uzunluğu da belli olmaz. Bu satırların ham değeri ZC_DH_DocIndex'te DCL ile hiç verilmez.
define view entity ZC_DH_DocIndexMasked
  as select from zdh_index           as Idx
    inner join   zdh_doc             as Doc  on Doc.doc_id = Idx.doc_id
    inner join   ZI_DH_MyFieldRule as Rule on  Rule.Doctype   = Doc.doctype
                                          and Rule.Fieldname = Idx.fieldname
  association [1..1] to ZR_DH_Document  as _Document  on $projection.DocId = _Document.DocId
  association [0..1] to ZI_DH_FieldText as _FieldText on  $projection.Doctype   = _FieldText.Doctype
                                                     and $projection.Fieldname = _FieldText.Fieldname
{
  key Idx.doc_id    as DocId,
      @ObjectModel.text.element: ['FieldText']
  key Idx.fieldname as Fieldname,
      _FieldText.Text as FieldText,
      Doc.doctype   as Doctype,
      cast( case when length( Idx.value_c ) > 4
                 then concat( '****', right( Idx.value_c, 4 ) )
                 else '****' end as abap.char( 255 ) ) as ValueMasked,
      _Document,
      _FieldText
}
where Rule.Rnk = 2
