# M1 — Ortak ekran parçaları, Gösterge paneli, Raporlar — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menüdeki “Gösterge paneli” ve “Raporlar” öğelerini “Yakında” sayfasından çıkarıp prototipteki düzende, gerçek arka uç verisiyle çalışır hale getirmek; sonraki ekranların kullanacağı KPI kutucuğu, durum rengi ve grafik seçeneği yardımcılarını `zdh.lib`'e eklemek.

**Architecture:** Arka uçta yeni `ZDOCHUB_RPT` paketi: gece KPI görüntüsü (`ZDH_KPI_SNAP` + `ZCL_DH_KPI` + iş), rapor hesapları tek sınıfta (`ZCL_DH_REPORT`, yalnız kullanıcının görebildiği belgeler), özel varlıklar (custom entity) ve tek sorgu sınıfı, yeni OData V4 servisi `ZUI_DH_RPT`. Ön uçta ekranlar `zdh.main/webapp/screens/` altında görünüm olarak; grafik seçenekleri saf fonksiyonlarla üretilir ve QUnit'le sınanır.

**Tech Stack:** ABAP 7.57 + RAP + CDS custom entity; SAPUI5 1.108, OData V4, `zdh.lib.EChart` (ECharts 6), `sap.ui.export.Spreadsheet`; karma-ui5 QUnit + OPA, sap-fe-mockserver.

**Spec:** `docs/superpowers/specs/2026-12-09-dochub-prototip-ekranlari-design.md` (§6.3, §6.4, §9.1 Gösterge paneli ve Raporlar, §13 M1). Prototip ayrıntısı: `docs/prototip-envanteri.md` bölümleri `dash`, `reports`.

## Global Constraints

- Önekler ve paketler çekirdek planla aynı (`ZDH_`, `ZCL_DH_`, `ZC_DH_`, `ZR_DH_`); yeni alt paket `ZDOCHUB_RPT`, klasör `abap/src/rpt/`.
- ABAP en fazla 7.57; `npm run -s lint:abap` (depo kökü) 0 sorun.
- ABAP nesneleri yalnız üretici ile: yeni tanım dosyası `tools/spec/t17_rpt.py`; `tools/rap/gen.py`, `tools/abapgit_gen.py` yardımcıları.
- Bu ortamda SAP yok: ABAP Unit testleri yazılır, abaplint geçer; çalıştırma kullanıcının sistemindeki kontrol noktasında.
- UI metinleri dört dilde (`i18n.properties` = en, `_tr`, `_ru`, `_uz`), Türkçe metinler prototipten birebir.
- Grafikler yalnız `zdh.lib.EChart` ile; renkler `echartsTheme` paletinden.
- Rapor ve panel verisi yalnız kullanıcının görebildiği belgelerden (`ZI_DH_DocVisible`, `Uname = sy-uname`); tek istisna KPI görüntüsü (yalnız toplam sayılar, belge bilgisi yok) — bkz. Ruling 1.
- Gizli bilgi yok; ayar anahtarları `ZDH_CONFIG`'te.
- Kayıt: `git checkout -q -- tools/__pycache__ tools/spec/__pycache__` sonra commit; sonunda `Co-Authored-By` ve `Claude-Session` satırları.
- Üretim: `python3 tools/abapgit_gen.py` (tüm `tools/spec/*.py` OBJECTS listelerini yazar); elle yazılan sınıf gövdeleri `abap/src/...clas.abap` dosyalarında.
- Doğrulama komutları: `npm run -s lint:abap` (kök), `cd ui && npm run -s lint && npm test`.

## Kapsam kararları (spec'e göre)

- **Ruling 1:** KPI görüntüsü (`ZC_DH_KpiSnap`) tüm DocHub kullanıcılarına açık: yalnız toplamlar içerir; prototip panelde şirket geneli rakam gösterir. Bedeli yanlışsa: DCL'e `ZDH_APP` koşulu eklenir, panel KPI'ları yetkisizlerde boş görünür.
- **Ruling 2:** M2'ye kalan panel parçaları: “Bekleyen onay” ve “SLA uyumu” KPI'ları, “Akış durumu” grafiği, “Bekleyen işlerim” kartı; raporlardan “Akış performansı (SLA)” verisi (rapor listede durur, veri yokken boş durum metni gösterir). M7'ye kalan: “İçerik sunucusu yanıt süresi” grafiği (`ZDH_INT_LOG` M7'de). Bunlar M1'de çizilmez; sonraki plan ekler.
- **Ruling 3:** “Düzeni kaydet” prototipte yalnız bildirim veriyor. M1'de anlamı: kişinin hangi kartları gizlediği (“Kartlar” menü düğmesi) `ZDH_DASH`'e yazılır.
- **Ruling 4:** Saklama raporu “İmha edilecek / Gözden geçirilecek” ayrımı için `ZDH_DTYPE`'a `RET_ACTION` alanı (R onaylı imha, K gözden geçir, M soğuk depo; varsayılan R) bu planda eklenir; belge türü ekranındaki düzenleme M7'de.
- **Ruling 5:** Güvenlik raporu için içerik okuma reddi `ZDH_AUDIT`'e `DENY` eylemiyle yazılır (bu planda). Başarısız SAP girişleri okunmaz (spec §12): ikinci seri çizilmez.
- **Ruling 6:** Uygulamanın açılış sayfası prototipteki gibi Gösterge paneli olur (`""` → dash). Kabuk OPA testleri buna göre güncellenir.

## Review Focus

1. **Rol ataması olmayan kullanıcı:** Raporlar ve “Son etkinlik” boş döner, hata yok; KPI'lar görünür. → Task 4 testi `no_role_sees_nothing`, Task 7 OPA boş veri senaryosu.
2. **Boş KPI görüntüsü (iş hiç çalışmamış):** Kutucuklar “—” gösterir, kıvılcım grafik çizilmez, sayfa çökmez. → Task 2 testi `empty value shows dash`, Task 7 QUnit `kpiTiles without snapshot`.
3. **Ay sınırı ve saat dilimi:** 31 Ekim 23:30 (UTC) yüklenen belge kullanıcının saat diliminde Kasım'a düşüyorsa Kasım'da sayılır. → Task 4 testi `volume_uses_user_timezone`.
4. **Sıfır boyutlu depo / sıfır belge türü:** Halka grafikte bölme hatası yok, oran %0. → Task 1 testi `donut with zero total`.
5. **Tahmin için yetersiz geçmiş (12 aydan az, ilk değer 0):** Tahmin serisi çizilmez, hata yok. → Task 8 testi `forecast needs two positive points`.

---

## Dosya yapısı

```
tools/spec/t17_rpt.py                          ABAP nesne tanımları (tablolar, sınıf iskeletleri, CDS, servis)
abap/src/rpt/                                  ZDOCHUB_RPT
  zdh_kpi_snap, zdh_dash, zdh_rpt_sub          tablolar
  zcl_dh_kpi (+tests), zdh_kpi_job             gece KPI görüntüsü
  zcl_dh_report (+tests), zcl_dh_q_report      rapor hesapları, custom entity sorgu sınıfı
  zc_dh_kpisnap, zc_dh_rpt*, zc_dh_recentactivity   CDS
  zr/zc_dh_dash, zr/zc_dh_reportsub            RAP (kendi satırı)
  zcl_dh_mail (+tests), zdh_rpt_job            abonelik e-postası
  zui_dh_rpt.srvd                              servis
abap/src/doc/zcl_dh_q_content.clas.abap        (değişir) red → DENY denetim kaydı
abap/src/doc/zdh_dtype.tabl.xml + t08/t16      (değişir) RET_ACTION
ui/zdh.lib/src/zdh/lib/pill.js                 durum kodu → renk
ui/zdh.lib/src/zdh/lib/chartOptions.js         grafik seçeneği üreticileri
ui/zdh.lib/src/zdh/lib/KpiTile.js              KPI kutucuğu kontrolü
ui/zdh.main/webapp/screens/dash/               Dash.view.xml, Dash.controller.js, DashModel.js
ui/zdh.main/webapp/screens/reports/            Reports.view.xml, Reports.controller.js, ReportModel.js, Subscribe.fragment.xml
ui/zdh.main/webapp/localService/rpt/           sahte rapor servisi (metadata + data)
ui/scripts/rpt-mock.mjs                        sahte rapor servisini üretir
docs/kurulum.md, docs/kararlar.md              işler, servis bağlaması, kararlar
```

---

### Task 1: `zdh.lib` durum rengi ve grafik seçeneği yardımcıları

**Files:**
- Create: `ui/zdh.lib/src/zdh/lib/pill.js`, `ui/zdh.lib/src/zdh/lib/chartOptions.js`
- Test: `ui/zdh.lib/test/zdh/lib/qunit/pill.qunit.js`, `ui/zdh.lib/test/zdh/lib/qunit/chartOptions.qunit.js` (+ `testsuite.qunit.js` girdileri)

**Interfaces:**
- Produces: `pill.state(sCode) → "Success"|"Warning"|"Error"|"Information"|"Indication06"|"None"`; kodlar ve tonları: good = `signed, online, active, connected, ontime, done, published, answered, sent, accepted, final, success, effective, approved`; warn = `inflow, warning, atrisk, waiting, awaitreply, awaitapproval, editing, revision`; bad = `rejected, offline, locked, late, high, overdue, error, denied, withdrawn`; info = `archived, inprogress, registered, routed, interim, new`; violet = `planned, checkedout, finalpending, designing`; diğerleri None.
- Produces: `chartOptions.spark(aValues, sColor) → option`, `stackedBar(aCategories, aSeries[{name, data}], {horizontal, unit}) → option`, `donut(aItems[{name, value}], {unit}) → option`, `line(aCategories, aSeries[{name, data, dashed, area, color}], {unit, min}) → option`, `treemap(aNodes[{name, value, children}]) → option`, `heatmap(aX, aY, aTriples[[x,y,v]], nMax) → option`, `barWithStepLine(aCategories, oBar{name,data,highlight:[idx]}, oLine{name,data}, {unit}) → option`.

- [ ] **Step 1: Write the failing tests**

```js
QUnit.test("state maps codes", (a) => {
	a.equal(pill.state("signed"), "Success"); a.equal(pill.state("inflow"), "Warning");
	a.equal(pill.state("late"), "Error"); a.equal(pill.state("archived"), "Information");
	a.equal(pill.state("planned"), "Indication06"); a.equal(pill.state("draft"), "None");
	a.equal(pill.state(undefined), "None");
});
QUnit.test("spark keeps 12 points and marks the last", (a) => {
	const o = chartOptions.spark([1,2,3,4,5,6,7,8,9,10,11,12], "#5D36FF");
	a.deepEqual(o.series[0].data, [1,2,3,4,5,6,7,8,9,10,11,12]);
	a.equal(o.series[0].markPoint.data[0].coord[0], 11); a.notOk(o.xAxis.show);
});
QUnit.test("stackedBar stacks every series", (a) => {
	const o = chartOptions.stackedBar(["Ara","Oca"], [{name:"Z1",data:[1,2]},{name:"Z2",data:[3,4]}]);
	a.ok(o.series.every((s) => s.stack === "a" && s.type === "bar")); a.deepEqual(o.xAxis.data, ["Ara","Oca"]);
});
QUnit.test("stackedBar horizontal swaps axes", (a) => {
	const o = chartOptions.stackedBar(["Merkez"], [{name:"Fatura",data:[30]}], {horizontal:true});
	a.equal(o.yAxis.type, "category"); a.equal(o.xAxis.type, "value");
});
QUnit.test("donut with zero total", (a) => {
	const o = chartOptions.donut([{name:"Z1",value:0}]);
	a.deepEqual(o.series[0].radius, ["48%","72%"]); a.equal(o.series[0].data[0].value, 0);
});
QUnit.test("line dashed series", (a) => {
	const o = chartOptions.line(["a","b"], [{name:"T",data:[null,2],dashed:true}]);
	a.equal(o.series[0].lineStyle.type, "dashed");
});
QUnit.test("barWithStepLine highlights over-SLA bars", (a) => {
	const o = chartOptions.barWithStepLine(["x","y"], {name:"Ort",data:[3,30],highlight:[1]}, {name:"SLA",data:[8,24]});
	a.ok(o.series[0].data[1].itemStyle.color); a.equal(o.series[1].step, "middle");
});
QUnit.test("heatmap visualMap max", (a) => {
	a.equal(chartOptions.heatmap(["0"],["Pzt"],[[0,0,5]],420).visualMap.max, 420);
});
```

- [ ] **Step 2: Run to verify fail** — Run: `cd ui/zdh.lib && npm test` · Expected: FAIL, `pill`/`chartOptions` modülleri yüklenemiyor.
- [ ] **Step 3: Implement** `pill.js` (sabit eşleme tablosu) ve `chartOptions.js` (saf fonksiyonlar; eksen etiketleri ve ipucu `tooltip: {trigger: "axis"}`, gösterge `legend: {top: 0}`; halkada etiket `"{b}\n{c} <unit>"`).
- [ ] **Step 4: Run to verify pass** — Run: `cd ui/zdh.lib && npm run -s lint && npm test` · Expected: tümü PASS, lint temiz.
- [ ] **Step 5: Commit** — `git add ui/zdh.lib && git commit -m "zdh.lib: durum rengi ve grafik seçeneği yardımcıları"`

### Task 2: `zdh.lib.KpiTile` kontrolü

**Files:**
- Create: `ui/zdh.lib/src/zdh/lib/KpiTile.js`; Modify: `library.js` (controls listesi), `themes/base/library.source.less` (kutucuk stili: kart, büyük değer, renkli değer sınıfları `zdhKpiGood|Warn|Bad`)
- Test: `ui/zdh.lib/test/zdh/lib/qunit/KpiTile.qunit.js`

**Interfaces:**
- Consumes: `chartOptions.spark`, `zdh.lib.EChart`.
- Produces: `zdh.lib.KpiTile` — özellikler `label: string`, `value: string`, `note: string`, `tone: "None"|"Good"|"Warning"|"Error"`, `spark: object` (sayı dizisi), `sparkColor: string`; olay `press`; tıklanabilirlik `press`'e dinleyici varsa (imleç el, `role="button"`, Enter/Space ile tetiklenir).

- [ ] **Step 1: Write the failing tests** — `renders label value note`, `tone adds class zdhKpiWarn`, `press fires on click and Enter`, `empty value shows dash` (value boş → “—”, EChart oluşturulmaz), `spark renders EChart with 12 points`.
- [ ] **Step 2: Run to verify fail** — `cd ui/zdh.lib && npm test` · Expected: FAIL, `zdh/lib/KpiTile` yok.
- [ ] **Step 3: Implement** — renderer `apiVersion: 2`; kıvılcım için gizli `_spark` toplaması (`EChart`, yükseklik 36px).
- [ ] **Step 4: Run to verify pass** — `npm run -s lint && npm test` · Expected: PASS.
- [ ] **Step 5: Commit** — `zdh.lib: KPI kutucuğu`

### Task 3: KPI görüntüsü, saklama işlemi alanı, erişim reddi kaydı (ABAP)

**Files:**
- Create: `tools/spec/t17_rpt.py` (bu görevin nesneleri; Task 4–5 aynı dosyaya ekler), `abap/src/rpt/package.devc.xml` (ZDOCHUB_RPT, üst ZDOCHUB), `zcl_dh_kpi.clas.abap` + `.testclasses.abap`, `zdh_kpi_job.prog.abap`
- Modify: `tools/spec/t08_doctype.py` (ZDH_DTYPE + `RET_ACTION` CHAR1, alan adı `ZDH_RET_ACTION` domain R/K/M), `tools/spec/t16_admin.py` (DocType alanlarına `("ret_action","RetAction")`), `abap/src/doc/zcl_dh_q_content.clas.abap` (görünmeyen belge isteğinde `zcl_dh_audit` ile `obj_type = 'DOC'`, `action = 'DENY'`)
- Test: `zcl_dh_kpi.clas.testclasses.abap`, `zcl_dh_q_content.clas.testclasses.abap` (+ `denied_read_is_audited`)

**Interfaces:**
- Produces: tablo `ZDH_KPI_SNAP` (CLIENT, SNAP_DATE DATS key, KPI CHAR10 key, VALUE DEC(31,4)); `ZCL_DH_KPI=>compute( iv_date TYPE d ) RETURNING VALUE(rt) TYPE tt_kpi` (satır: kpi, value) ve `snapshot( iv_date )` (MODIFY ile yazar, aynı gün ikinci çalışma üzerine yazar). KPI kodları: `DOCS` (durumu A olan belge), `BYTES` (geçerli sürümlerin bayt toplamı), `UPLM` (o ay yüklenen ilk sürüm sayısı), `MISS` (zorunlu indeks alanlarından en az biri boş olan etkin belge).
- Produces: program `ZDH_KPI_JOB` (parametre `P_DATE` varsayılan `sy-datum`, `snapshot` çağırır, sonucu yazdırır).

- [ ] **Step 1: Write the failing tests** (`cl_osql_test_environment` ile ZDH_DOC, ZDH_DOC_VER, ZDH_DTFLD, ZDH_INDEX dublörleri): `docs_counts_active_only` (A=2, T=1 → 2), `bytes_sums_current_version` (iki sürümlü belgede yalnız `cur_ver`), `uplm_counts_first_versions_in_month`, `miss_counts_doc_without_required_value`, `snapshot_overwrites_same_day`; `denied_read_is_audited`.
- [ ] **Step 2: Lint ile derlenmediğini gör** — Run: `python3 tools/abapgit_gen.py && npm run -s lint:abap` · Expected: test sınıfı var olmayan `zcl_dh_kpi`'ye başvurduğu için abaplint hata verir.
- [ ] **Step 3: Implement** — tablo, sınıf, program, RET_ACTION alanı (taslak tablosu üreticiyle yeniden üretilir), DENY kaydı.
- [ ] **Step 4: Verify** — `npm run -s lint:abap` · Expected: 0 sorun. (ABAP Unit çalıştırması sistem kontrol noktasında.)
- [ ] **Step 5: Commit** — `rpt: KPI görüntüsü, saklama işlemi alanı, erişim reddi kaydı`

### Task 4: Rapor hesapları, CDS ve `ZUI_DH_RPT` servisi (ABAP)

**Files:**
- Modify: `tools/spec/t17_rpt.py`
- Create (üreticiyle): `zcl_dh_report` (+tests), `zcl_dh_q_report`, custom entity'ler `ZC_DH_RptVolume`, `ZC_DH_RptRepo`, `ZC_DH_RptSector`, `ZC_DH_RptUnit`, `ZC_DH_RptActivity`, `ZC_DH_RptQuality`, `ZC_DH_RptRetention`, `ZC_DH_RptSecurity`; görünümler `ZC_DH_KpiSnap` (+DCL `grant select` herkese — Ruling 1), `ZC_DH_RecentActivity` (`zdh_audit` ⋈ `ZI_DH_DocVisible` ⋈ `user_addr` adı; DCL `Uname = aspect user`); RAP `ZR_DH_Dash` (tablo `ZDH_DASH`: UNAME key, HIDDEN STRING) ve `ZR_DH_ReportSub` (tablo `ZDH_RPT_SUB`: SUB_ID uuid key, UNAME, REPORT CHAR10, FILTER STRING, WEEKDAY INT1, HOUR INT1, ACTIVE) — ikisi de `auth="self"`, DCL `Uname = aspect user`; servis `ZUI_DH_RPT`.

**Interfaces:**
- Consumes: `ZI_DH_DocVisible` (DocId, Uname), `ZDH_DOC`, `ZDH_DOC_VER`, `ZDH_DTYPE` (`repo_id`, `retention_months`, `ret_action`), `ZDH_ORG`/`ZDH_ORG_FLAT` (sektör = birimin `kind = 'S'` atası), `ZDH_ACCESS_LOG`, `ZDH_AUDIT`.
- Produces (custom entity alanları; hepsinde süzgeç alanları `FromMonth` (NUMC6 YYYYMM), `ToMonth`, `SectorId`, `RepoId`, `Doctype`, desteklenen işleç yalnız `eq`):
  - `RptVolume`: Month NUMC6, RepoId, Doctype, DocCount INT4 (key Month+RepoId+Doctype)
  - `RptRepo`: RepoId, DocCount, Bytes INT8, GrowthPct DEC(5,1) (son iki ayın bayt artışı)
  - `RptSector`: SectorId, SectorText, Doctype, DocCount
  - `RptUnit`: SectorId, SectorText, OrgId, OrgText, DocCount, MonthCount
  - `RptActivity`: Weekday INT1 (1=Pzt), Hour INT1, Views INT4, Downloads INT4 + kişi tablosu için `RptActivityUser`: Uname, Name, Views, Downloads, Uploads
  - `RptQuality`: Doctype, DocCount, Missing, Ratio DEC(7,2)
  - `RptRetention`: Year NUMC4, Doctype, Destroy INT4, Review INT4
  - `RptSecurity`: Month, Denied INT4 (DCL/sorguda yalnız `ZDH_APP 02`)
- `ZCL_DH_REPORT` genel yöntemleri yukarıdaki her varlık için birer tane (`volume( is_filter ) RETURNING tt_volume` …), kullanıcı `iv_uname` kurucuda (test için).

- [ ] **Step 1: Write the failing tests** — `no_role_sees_nothing`, `volume_groups_by_month_repo_type`, `volume_uses_user_timezone`, `volume_filter_by_sector`, `repo_growth_two_months`, `quality_ratio_two_decimals`, `retention_year_from_created_plus_months`, `retention_split_by_action` (R→Destroy, K/M→Review), `activity_weekday_hour`, `security_requires_admin`.
- [ ] **Step 2: Verify fail** — `npm run -s lint:abap` · Expected: tanımsız sınıf/yöntem hataları.
- [ ] **Step 3: Implement** — `ZCL_DH_Q_REPORT` `io_request->get_entity_id( )` ile varlığa göre `ZCL_DH_REPORT` yöntemini çağırır, süzgeçleri `get_filter( )->get_as_ranges( )`'ten okur, sayfalama ve sıralamayı uygular (`zcl_dh_q_facet` düzeni). Servis tanımına: KpiSnap, RptVolume, RptRepo, RptSector, RptUnit, RptActivity, RptActivityUser, RptQuality, RptRetention, RptSecurity, RecentActivity, Dash, ReportSub, ayrıca ad görünümleri `ZI_DH_OrgText` (OrgName), `ZI_DH_DocTypeText` (DocTypeName), `ZC_DH_Repo` (Repo, salt okunur kullanım).
- [ ] **Step 4: Verify** — `npm run -s lint:abap` · Expected: 0 sorun.
- [ ] **Step 5: Commit** — `rpt: rapor hesapları, CDS ve ZUI_DH_RPT servisi`

### Task 5: Rapor aboneliği e-postası (ABAP)

**Files:** Create `zcl_dh_mail` (+tests), `zdh_rpt_job.prog.abap` (spec t17'ye eklenir)

**Interfaces:**
- Produces: `ZCL_DH_MAIL=>build_report_mail( is_sub, it_rows, iv_link ) RETURNING VALUE(rs) TYPE ty_mail` (konu, HTML gövde: rapor adı, süzgeç özeti, ilk 20 satır tablo, uygulama bağlantısı `#reports?r=<report>`), `send( is_mail, iv_to_uname )` (CL_BCS, alıcı `user_addr`/SU01 e-postası; e-postası yoksa `ZDH/0xx` iletisiyle atlanır ve iş günlüğüne yazılır). `ZDH_RPT_JOB`: saatlik çalışır, `weekday`/`hour` o ana denk gelen etkin abonelikleri gönderir. Uygulama adresi `ZDH_CONFIG` `APP_URL`.

- [ ] **Step 1: Failing tests** — `subject_has_report_title`, `body_lists_at_most_20_rows`, `html_escapes_values` (`<script>` → `&lt;script&gt;`), `due_subscriptions_match_weekday_hour`.
- [ ] **Step 2: Verify fail** — lint hata.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Verify** — `npm run -s lint:abap` · Expected: 0 sorun.
- [ ] **Step 5: Commit** — `rpt: rapor aboneliği e-postası`

### Task 6: Sahte rapor servisi ve ikinci model

**Files:**
- Create: `ui/scripts/rpt-mock.mjs` (varlık tanımlarından `zdh.main/webapp/localService/rpt/metadata.xml` + `data/*.json` üretir; veriler prototip `data.js` rakamlarından: 12 ay × 6 depo hacim, depo GB/belge/büyüme, sektör × tür matrisi, kalite, saklama 2027–2031, güvenlik 12 ay, KPI görüntüsü 12 ay sonu + bugün)
- Modify: `zdh.main/webapp/manifest.json` (dataSource `rptService` uri `/sap/opu/odata4/sap/zui_dh_rpt_o4/srvd/sap/zui_dh_rpt/0001/`, model `rpt` aynı ayarlarla; `sap.ui.export` bağımlılığı lazy), `zdh.main/ui5.yaml` (ikinci mockserver servisi), `zdh.main/ui5-deploy.yaml` (kütüphane), `zdh.main/webapp/test/testsuite.qunit.js` (`libs` + `sap.ui.export`)
- Test: `zdh.main/webapp/test/unit/RptMock.qunit.js` — `rpt model reads KpiSnap` (sahte sunucudan 13 satırdan fazla döner).

- [ ] Step 1 test yaz → Step 2 `cd ui/zdh.main && npm test` FAIL (`rpt` modeli yok) → Step 3 uygula, `node scripts/rpt-mock.mjs` → Step 4 PASS → Step 5 commit `zdh.main: sahte rapor servisi`.

### Task 7: Gösterge paneli ekranı

**Files:**
- Create: `zdh.main/webapp/screens/dash/Dash.view.xml`, `Dash.controller.js`, `DashModel.js`
- Modify: `manifest.json` (rotalar `dash` pattern `""` ve `"dash"`, hedef View `zdh.main.screens.dash.Dash`; `home` → dash), `model/Menu.js` (`dash: {route:"dash"}`, `keyFromHash("")` → `dash`), `controller/Shell.controller.js` gerekirse, `css/style.css` (sayfa başlığı, kart ızgarası 2:1 ve 3 sütun), i18n ×5
- Test: `test/unit/DashModel.qunit.js`, `test/unit/Menu.qunit.js` (güncellenir), `test/integration/opaTests.qunit.js` + `pages/Dash.js`

**Interfaces:**
- Consumes: Task 1–2 (`pill`, `chartOptions`, `KpiTile`), Task 6 modeli `rpt`.
- Produces: `DashModel.kpiTiles(aSnapRows, sToday) → [{key, label, value, note, tone, spark, target}]` (4 kutucuk: DOCS → `explorer`, BYTES → `repos`, UPLM → `reports`, MISS → `doctypes`; değer biçimi: DOCS/UPLM/MISS binlik ayraçlı, BYTES TB/GB iki ondalık; UPLM notu “Geçen aya göre: +%6,2”; MISS notu “Toplamın %0,09'u”, tonu `Error` > 0); `DashModel.monthly(aVolumeRows, aMonthLabels) → {categories, series}`; `DashModel.repoDonut(aRepoRows)`; `DashModel.sectorMatrix(aSectorRows)`; `DashModel.months12(sToday) → ["Ara",…,"Kas"]` (dil i18n'den).
- Düzen (prototip `dash`): başlık “Gösterge paneli” + açıklama; sağda “Kartlar” (MenuButton, kart görünürlüğü), “Düzeni kaydet” (`Dash` varlığına yazar, bildirim “Panel düzeni kaydedildi”), “Belge yükle” (vurgulu, `upload`). Satır 1: 4 KPI. Satır 2 (2:1): “Aylık belge girişi” (ipucu “Depo kırılımı · son 12 ay · bin belge”), “Depo bazında doluluk” (“GB · toplam <n> TB”). Satır 3: “Sektör ve belge türü” (“Bin belge”). Satır 4: “Son etkinlik” (ilk 6 `RecentActivity`; simge eylem koduna göre; sağda SS:DD; düğme “Denetim günlüğü” → `audit`, yalnız yöneticiye görünür).

- [ ] **Step 1: Failing tests** — QUnit: `kpiTiles without snapshot` (4 kutucuk, değer “—”), `kpiTiles formats bytes as TB`, `miss tone error`, `months12 ends with current month`, `monthly stacks repos`; Menu: `empty hash selects dash`; OPA: `dashboard opens by default` (başlık + 4 kutucuk + 3 grafik kartı), `kpi click goes to explorer`, `save layout shows toast`, `empty data does not break` (RecentActivity boş).
- [ ] **Step 2: Verify fail** — `cd ui/zdh.main && npm test` · Expected: yeni testler FAIL; eski kabuk OPA'sı “home=explorer” varsayımı nedeniyle FAIL → Ruling 6'ya göre güncellenir.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Verify** — `cd ui && npm run -s lint && npm test` · Expected: tüm çalışma alanları PASS.
- [ ] **Step 5: Commit** — `zdh.main: gösterge paneli`

### Task 8: Raporlar ekranı

**Files:**
- Create: `zdh.main/webapp/screens/reports/Reports.view.xml`, `Reports.controller.js`, `ReportModel.js`, `Subscribe.fragment.xml`
- Modify: `manifest.json` (rota `reports` pattern `reports:?query:`, hedef View), `model/Menu.js` (`reports: {route:"reports"}`), i18n ×5
- Test: `test/unit/ReportModel.qunit.js`, OPA `pages/Reports.js` + senaryolar

**Interfaces:**
- Consumes: Task 1, Task 6.
- Produces: `ReportModel.REPORTS` — sırayla `vol, stor, unit, act, sla, qual, ret, sec` (başlık ve ipucu prototipten; `sec` yalnız yöneticiye, `sla` veri yokken boş durum “Akış verisi henüz yok”); `ReportModel.option(sKey, oData, oTexts) → ECharts option`; `ReportModel.columns(sKey) → [{key, label, align, format}]` ve `rows(sKey, oData)`; `ReportModel.forecast(aActual, nAhead) → number[]` (son değer ve ilk pozitif değerden aylık bileşik büyüme; iki pozitif nokta yoksa `[]`); `ReportModel.filterFor(oUi) → sap.ui.model.Filter[]` (Dönem 12/6/y → FromMonth/ToMonth).
- Düzen (prototip `reports`): başlık + “Yeni rapor” (devre dışı, ipucu “Rapor tasarımcısı ikinci aşamada”); solda 8 rapor listesi; süzgeç çubuğu Dönem/Sektör/Depo/Belge türü + “Uygula”; grafik kartı (başlık, ipucu, “Excel” → `sap.ui.export.Spreadsheet` tablo satırlarıyla, “Abone ol” → pencere: gün (Pazartesi varsayılan) + saat (08:00) → `ReportSub` oluştur, bildirim “Her pazartesi 08:00 e-posta ile gönderilecek”); altında rapora özgü tablo (sütunlar envanterdeki gibi). `stor`: gerçekleşen + 6 ay tahmin (kesikli) + `ZDH_CONFIG` `STORAGE_CAP_GB` varsa kapasite çizgisi. Hash `#reports?r=qual` doğrudan o raporu açar.

- [ ] **Step 1: Failing tests** — `eight reports in prototype order`, `sec hidden for non-admin`, `forecast compounds growth`, `forecast needs two positive points`, `quality ratio column formatted %`, `period 6 builds six-month range`, `option for each report has series`; OPA: `reports menu opens volume report`, `switch to quality report shows table`, `deep link r=ret`, `subscribe creates subscription`.
- [ ] **Step 2: Verify fail** — `cd ui/zdh.main && npm test` · Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Verify** — `cd ui && npm run -s lint && npm test` · Expected: PASS.
- [ ] **Step 5: Commit** — `zdh.main: raporlar`

### Task 9: Belgeler, son doğrulama, gönderim

**Files:** `docs/kurulum.md` (ZDOCHUB_RPT paketi; servis bağlaması `ZUI_DH_RPT_O4` oluşturma ve yayınlama; SM36 işleri `ZDH_KPI_JOB` her gün 02:00, `ZDH_RPT_JOB` saatlik; `ZDH_CONFIG` anahtarları `APP_URL`, `STORAGE_CAP_GB`; SAPconnect ön koşulu), `docs/kararlar.md` (Ruling 1–6 ve sapmalar).

- [ ] **Step 1:** Run: `cd /home/user/abap_fiori && npm run -s lint:abap && cd ui && npm run -s lint && npm test` · Expected: abaplint 0 sorun; tüm UI çalışma alanları PASS.
- [ ] **Step 2:** Playwright ile `#` (panel) ve `#reports` ekran görüntüleri; prototip `ui/prototype/index.html#dash` / `#reports` ile yan yana bakılır, fark listesi `kararlar.md`'ye.
- [ ] **Step 3:** Commit + push — `docs: M1 kurulum ve kararlar`; `git push -u origin claude/asama1-cekirdek`.
- [ ] **Kontrol noktası (kullanıcı, sistemde):** abapGit çek, etkinleştir, `ZCL_DH_KPI`, `ZCL_DH_REPORT`, `ZCL_DH_MAIL` ABAP Unit; `ZDH_KPI_JOB`'ı bir kez çalıştır; servis bağlamasını yayınla; FLP'de panel ve raporlar.
