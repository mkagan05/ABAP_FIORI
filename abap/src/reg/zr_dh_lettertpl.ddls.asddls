@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub outgoing letter template'
// Plan M8 Task 3: okuma herkese açık (şablon gizli bilgi değildir); değişiklik yalnız yönetici (BDEF).
define root view entity ZR_DH_LetterTpl
  as select from zdh_ltr_tpl
{
  key tpl_id             as TplId,
      name               as Name,
      descr              as Descr,
      file_name          as FileName,
      content            as Content,
      active             as Active,
      @Semantics.user.lastChangedBy: true
      changed_by         as ChangedBy,
      @Semantics.systemDateTime.lastChangedAt: true
      changed_at         as ChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed as LocalLastChanged
}
