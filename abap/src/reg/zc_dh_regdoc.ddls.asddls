@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub correspondence files'
// Evrakın dosyaları (asıl + ekler); ekran RegId süzgeciyle okur. Belgeyi açmak belge yetkisine bağlıdır.
define view entity ZC_DH_RegDoc
  as select from    zdh_reg_doc as Link
    inner join      zdh_doc     as Doc on Doc.doc_id = Link.doc_id
    left outer join zdh_doc_ver as Ver on  Ver.doc_id = Link.doc_id
                                       and Ver.ver_no = Doc.cur_ver
  association [0..*] to ZI_DH_RegVisible as _Visible on $projection.RegId = _Visible.RegId
{
  key Link.reg_id    as RegId,
  key Link.doc_id    as DocId,
      Link.is_main   as IsMain,
      Doc.title      as Title,
      Doc.doctype    as Doctype,
      Doc.cur_ver    as CurVer,
      Ver.file_name  as FileName,
      Ver.mime       as Mime,
      Ver.file_size  as FileSize,
      _Visible
}
