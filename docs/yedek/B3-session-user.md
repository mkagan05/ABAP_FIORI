# B3 yedeği: ilişki koşulunda `$session.user` reddedilirse (M6 `CanEdit` / `CanDecide`)

**Ne zaman:** 15.1'de `ZR_DH_QDoc` ya da `ZR_DH_QCr` etkinleşmiyor ve hata ilişki (`association … on`) koşulundaki `$session.user`'ı gösteriyor; ya da `ZDH_VERIFY` B3 satırı FAIL.
**Ne değişir:** `_MyCh` / `_MyDec` ilişkileri kullanıcısız `[0..*]` olur; kullanıcı süzgeci projeksiyonda yol süzgecine (`_MyCh[1: Uname = $session.user]`) taşınır (kararlar M6). Alan adları ve OData sözleşmesi aynı kalır, arayüz değişmez.

**Uygulama (3 adım):**
1. Aşağıdaki dört kaynağı `abap/src/qm/` altındaki aynı adlı `.ddls.asddls` dosyalarının yerine koyun (ya da ADT'de içeriği değiştirin).
2. Sırayla etkinleştirin: `ZR_DH_QDoc`, `ZR_DH_QCr`, `ZC_DH_QDoc`, `ZC_DH_QCr` (birlikte toplu etkinleştirme de olur), ardından `ZUI_DH_QM_O4` bağlamasını yeniden yayınlayın.
3. `ZDH_VERIFY`'ı yeniden çalıştırın (B3 PASS) ve 15.7 adım 1 ile 6'yı deneyin (eylem düğmeleri yalnız yetkiliye görünür).

> Yol süzgeci de reddedilirse son çare: `CanEdit`/`CanDecide`'ı `ZCL_DH_WF_CALC` örneğindeki gibi sanal alana çevirmek (`ZCL_DH_QDM` yetki yöntemleriyle). Bu durumda bildirin.

## `abap/src/qm/zr_dh_qdoc.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub controlled document'
// Kontrollü doküman (plan M6 Ruling 1–4). Gözden geçirme gecikti/yaklaşıyor hesaplanır (yalnız E).
define root view entity ZR_DH_QDoc
  as select from zdh_qdoc
  composition [0..*] of ZR_DH_QDist         as _Dist
  association [0..*] to ZI_DH_QDocVisible   as _Visible   on  $projection.QdocId = _Visible.QdocId
  // B3 yedeği: $session.user ilişki koşulundan çıkarıldı; kullanıcı süzgeci ZC_DH_QDoc'ta yol süzgecinde.
  association [0..*] to ZI_DH_QDocCh        as _MyCh      on  $projection.QdocId = _MyCh.QdocId
  association [0..1] to ZI_DH_QAckCount     as _Count     on  $projection.QdocId = _Count.QdocId
  association [0..1] to zdh_doc             as _Doc       on  $projection.DocId = _Doc.doc_id
  association [0..1] to ZI_DH_OrgText       as _Org       on  $projection.OrgId = _Org.OrgId
  association [0..1] to zdh_qcr             as _Cr        on  $projection.CrId = _Cr.cr_id
  association [0..1] to ZI_DH_WfUserVH      as _OwnerUser on  $projection.Owner = _OwnerUser.Uname
{
  key qdoc_id       as QdocId,
      code          as Code,
      doc_id        as DocId,
      cat           as Cat,
      proc          as Proc,
      org_id        as OrgId,
      rev           as Rev,
      status        as Status,
      eff_date      as EffDate,
      review_months as ReviewMonths,
      next_review   as NextReview,
      cast( case when status = 'E' and next_review <> '00000000' and next_review < $session.system_date
                 then 'X' else ' ' end as abap_boolean ) as ReviewLate,
      cast( case when status = 'E' and next_review >= $session.system_date
                      and dats_days_between( $session.system_date, next_review ) <= 30
                 then 'X' else ' ' end as abap_boolean ) as ReviewSoon,
      ack_req       as AckReq,
      cr_id         as CrId,
      wd_reason     as WdReason,
      owner         as Owner,
      created_by    as CreatedBy,
      created_at    as CreatedAt,
      changed_by    as ChangedBy,
      changed_at    as ChangedAt,
      _Dist,
      _Visible,
      _MyCh,
      _Count,
      _Doc,
      _Org,
      _Cr,
      _OwnerUser
}
```

## `abap/src/qm/zr_dh_qcr.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub change request'
// Doküman değişiklik talebi (plan M6 Ruling 5). Numara kayıtta verilir.
define root view entity ZR_DH_QCr
  as select from zdh_qcr
  association [0..*] to ZI_DH_QDocVisible as _Visible  on  $projection.QdocId = _Visible.QdocId
  // B3 yedeği: $session.user ilişki koşulundan çıkarıldı; kullanıcı süzgeci ZC_DH_QCr'de yol süzgecinde.
  association [0..*] to ZI_DH_QDecider    as _MyDec    on  $projection.QdocId = _MyDec.QdocId
  association [0..1] to ZR_DH_QDoc        as _QDoc     on  $projection.QdocId = _QDoc.QdocId
  association [0..1] to ZI_DH_WfUserVH    as _CrUser   on  $projection.CreatedBy = _CrUser.Uname
  association [0..1] to ZI_DH_WfUserVH    as _DecUser  on  $projection.DecBy = _DecUser.Uname
{
  key cr_id      as CrId,
      cr_no      as CrNo,
      qdoc_id    as QdocId,
      reason     as Reason,
      prio       as Prio,
      status     as Status,
      text       as Text,
      created_by as CreatedBy,
      created_at as CreatedAt,
      dec_by     as DecBy,
      dec_at     as DecAt,
      dec_note   as DecNote,
      changed_at as ChangedAt,
      _Visible,
      _MyDec,
      _QDoc,
      _CrUser,
      _DecUser
}
```

## `abap/src/qm/zc_dh_qdoc.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub controlled document'
@Metadata.allowExtensions: true
define root view entity ZC_DH_QDoc
  provider contract transactional_query
  as projection on ZR_DH_QDoc
{
  key QdocId,
      Code,
      DocId,
      _Doc.title          as DocTitle,
      Cat,
      Proc,
      OrgId,
      _Org.Text           as OrgPath,
      Rev,
      Status,
      EffDate,
      ReviewMonths,
      NextReview,
      ReviewLate,
      ReviewSoon,
      AckReq,
      CrId,
      _Cr.cr_no           as CrNo,
      WdReason,
      Owner,
      _OwnerUser.Name     as OwnerName,
      cast( coalesce( _Count.AckDone, 0 ) as abap.int4 )  as AckDone,
      cast( coalesce( _Count.AckTotal, 0 ) as abap.int4 ) as AckTotal,
      cast( coalesce( _Count.AckLate, 0 ) as abap.int4 )  as AckLate,
      cast( case when _MyCh[1: Uname = $session.user].Uname is null then ' ' else 'X' end as abap_boolean ) as CanEdit,
      CreatedAt,
      ChangedAt,
      /* Associations */
      _Dist : redirected to composition child ZC_DH_QDist,
      _Visible
}
```

## `abap/src/qm/zc_dh_qcr.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub change request'
@Metadata.allowExtensions: true
define root view entity ZC_DH_QCr
  provider contract transactional_query
  as projection on ZR_DH_QCr
{
  key CrId,
      CrNo,
      QdocId,
      _QDoc.Code            as QdocCode,
      _QDoc._Doc.title      as QdocTitle,
      Reason,
      Prio,
      Status,
      Text,
      CreatedBy,
      _CrUser.Name          as CreatedByName,
      CreatedAt,
      DecBy,
      _DecUser.Name         as DecByName,
      DecAt,
      DecNote,
      cast( case when Status = 'N' and _MyDec[1: Uname = $session.user].Uname is not null then 'X' else ' ' end as abap_boolean ) as CanDecide,
      /* Associations */
      _Visible
}
```
