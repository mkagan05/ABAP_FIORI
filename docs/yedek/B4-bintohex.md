# B4 yedeği: `bintohex` / `UNION` reddedilirse (M6 dağıtım adları)

**Ne zaman:** 15.1'de `ZI_DH_QWho` etkinleşmiyor (`bintohex` ya da `UNION` içinde kullanımı); ya da etkinleşiyor ama `ZDH_VERIFY` B4 satırı FAIL (rol/birim adları boş).
**Ne değişir:** `ZI_DH_QWho` kaldırılır; `ZC_DH_QDist.WhoText` sanal alan olur ve adı yeni `ZCL_DH_QWHO_CALC` sınıfı ABAP'ta çözer (kararlar M6, "ABAP tarafında ad çözümü"). OData'da alan adı ve tipi (`WhoText`, 80 karakter) aynı; sanal alan olduğu için sunucuda sıralanamaz/süzülemez (ekran bunu yapmıyor).

**Uygulama (3 adım):**
1. Aşağıdaki iki CDS kaynağını `abap/src/qm/`'deki aynı adlı dosyaların yerine koyun; sınıfı `abap/src/qm/zcl_dh_qwho_calc.clas.abap` olarak ekleyin; `tools/spec/t21_qm.py`'de `ddls_xml("ZI_DH_QWho", …)` satırını `clas_xml("ZCL_DH_QWHO_CALC", "DocHub distribution target text")` ile değiştirip `python3 tools/abapgit_gen.py` çalıştırın; `zi_dh_qwho.ddls.*` dosyalarını silin.
2. Sistemde: `ZCL_DH_QWHO_CALC`, `ZR_DH_QDist`, `ZC_DH_QDist`'i birlikte etkinleştirin, sonra `ZI_DH_QWho`'yu silin (SE80/ADT; artık kullanan yok) ve `ZUI_DH_QM_O4`'ü yeniden yayınlayın.
3. 15.7 adım 2'de dağıtım listesinde rol, birim ve kişi adlarının dolu geldiğini görün. (Yedekten sonra `ZDH_VERIFY`'ın `ZI_DH_QWho` satırı FAIL kalır; bu beklenir.)

## `abap/src/qm/zr_dh_qdist.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DocHub controlled document distribution'
// Dağıtım satırı: R rol, U birim (alt birimlerle), K kişi. WHO rol/birimde kimliğin onaltılık yazımı.
// B4 yedeği: hedef adı ZC_DH_QDist-WhoText sanal alanında (ZCL_DH_QWHO_CALC) çözülür.
define view entity ZR_DH_QDist
  as select from zdh_qdist
  association to parent ZR_DH_QDoc        as _QDoc    on  $projection.QdocId = _QDoc.QdocId
  association [0..*] to ZI_DH_QDocVisible as _Visible on  $projection.QdocId = _Visible.QdocId
{
  key qdoc_id as QdocId,
  key dist_id as DistId,
      kind    as Kind,
      who     as Who,
      ack_req as AckReq,
      _QDoc,
      _Visible
}
```

## `abap/src/qm/zc_dh_qdist.ddls.asddls`

```cds
@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub controlled document distribution'
@Metadata.allowExtensions: true
define view entity ZC_DH_QDist
  as projection on ZR_DH_QDist
{
  key QdocId,
  key DistId,
      Kind,
      Who,
      // B4 yedeği: ad ABAP'ta çözülür (ZI_DH_QWho kaldırıldı).
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_DH_QWHO_CALC'
      virtual WhoText : abap.char(80),
      AckReq,
      /* Associations */
      _QDoc : redirected to parent ZC_DH_QDoc,
      _Visible
}
```

## `abap/src/qm/zcl_dh_qwho_calc.clas.abap` (yeni)

```abap
"! <p class="shorttext synchronized">DocHub distribution target text</p>
"! B4 yedeği: ZC_DH_QDist-WhoText sanal alanı. ZI_DH_QWho (bintohex + UNION) yerine ad ABAP'ta
"! çözülür: R rol, U birim (WHO = kimliğin büyük harf 32 hane onaltılığı), K kişi (kullanıcı adı).
"! Metinler kullanıcı diliyle ZI_DH_RoleText / ZI_DH_OrgText / ZI_DH_WfUserVH'den gelir.
CLASS zcl_dh_qwho_calc DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.
ENDCLASS.

CLASS zcl_dh_qwho_calc IMPLEMENTATION.
  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    IF it_requested_calc_elements IS NOT INITIAL.
      et_requested_orig_elements = VALUE #( ( `KIND` ) ( `WHO` ) ).
    ENDIF.
  ENDMETHOD.

  METHOD if_sadl_exit_calc_element_read~calculate.
    TYPES tt_uuid TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    TYPES tt_uname TYPE SORTED TABLE OF syuname WITH UNIQUE KEY table_line.
    DATA lt_role TYPE tt_uuid.
    DATA lt_org TYPE tt_uuid.
    DATA lt_user TYPE tt_uname.
    FIELD-SYMBOLS <lv_kind> TYPE any.
    FIELD-SYMBOLS <lv_who> TYPE any.
    FIELD-SYMBOLS <lv_text> TYPE any.

    " 1. Satırlardaki kimlikleri topla.
    LOOP AT it_original_data ASSIGNING FIELD-SYMBOL(<ls_orig>).
      UNASSIGN: <lv_kind>, <lv_who>.
      ASSIGN COMPONENT 'KIND' OF STRUCTURE <ls_orig> TO <lv_kind>.
      ASSIGN COMPONENT 'WHO' OF STRUCTURE <ls_orig> TO <lv_who>.
      IF <lv_kind> IS NOT ASSIGNED OR <lv_who> IS NOT ASSIGNED.
        RETURN.
      ENDIF.
      DATA(lv_who) = condense( CONV string( <lv_who> ) ).
      CASE <lv_kind>.
        WHEN 'R'.
          INSERT CONV zdh_uuid( lv_who ) INTO TABLE lt_role.
        WHEN 'U'.
          INSERT CONV zdh_uuid( lv_who ) INTO TABLE lt_org.
        WHEN 'K'.
          INSERT CONV syuname( to_upper( lv_who ) ) INTO TABLE lt_user.
      ENDCASE.
    ENDLOOP.

    " 2. Metinleri tek seferde oku.
    IF lt_role IS NOT INITIAL.
      SELECT RoleId, Text FROM ZI_DH_RoleText
        FOR ALL ENTRIES IN @lt_role WHERE RoleId = @lt_role-table_line
        INTO TABLE @DATA(lt_role_text).
      SORT lt_role_text BY RoleId.
    ENDIF.
    IF lt_org IS NOT INITIAL.
      SELECT OrgId, Text FROM ZI_DH_OrgText
        FOR ALL ENTRIES IN @lt_org WHERE OrgId = @lt_org-table_line
        INTO TABLE @DATA(lt_org_text).
      SORT lt_org_text BY OrgId.
    ENDIF.
    IF lt_user IS NOT INITIAL.
      SELECT Uname, Name FROM ZI_DH_WfUserVH
        FOR ALL ENTRIES IN @lt_user WHERE Uname = @lt_user-table_line
        INTO TABLE @DATA(lt_user_text).
      SORT lt_user_text BY Uname.
    ENDIF.

    " 3. Sanal alanı doldur.
    LOOP AT it_original_data ASSIGNING <ls_orig>.
      DATA(lv_row) = sy-tabix.
      READ TABLE ct_calculated_data INDEX lv_row ASSIGNING FIELD-SYMBOL(<ls_calc>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      UNASSIGN <lv_text>.
      ASSIGN COMPONENT 'WHOTEXT' OF STRUCTURE <ls_calc> TO <lv_text>.
      IF <lv_text> IS NOT ASSIGNED.
        RETURN.
      ENDIF.
      ASSIGN COMPONENT 'KIND' OF STRUCTURE <ls_orig> TO <lv_kind>.
      ASSIGN COMPONENT 'WHO' OF STRUCTURE <ls_orig> TO <lv_who>.
      lv_who = condense( CONV string( <lv_who> ) ).
      CASE <lv_kind>.
        WHEN 'R'.
          READ TABLE lt_role_text INTO DATA(ls_role) WITH KEY RoleId = CONV zdh_uuid( lv_who ) BINARY SEARCH.
          <lv_text> = COND #( WHEN sy-subrc = 0 THEN ls_role-Text ).
        WHEN 'U'.
          READ TABLE lt_org_text INTO DATA(ls_org) WITH KEY OrgId = CONV zdh_uuid( lv_who ) BINARY SEARCH.
          <lv_text> = COND #( WHEN sy-subrc = 0 THEN ls_org-Text ).
        WHEN 'K'.
          READ TABLE lt_user_text INTO DATA(ls_user) WITH KEY Uname = CONV syuname( to_upper( lv_who ) ) BINARY SEARCH.
          <lv_text> = COND #( WHEN sy-subrc = 0 THEN ls_user-Name ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
```
