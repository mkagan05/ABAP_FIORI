# DocHub prototype — screen-by-screen inventory (for ABAP RAP + SAPUI5 1.108 implementation)

Source: `ui/prototype/` (core.js, data.js, screens.js … screens5.js, index.html). All labels are copied verbatim in Turkish as they appear in the prototype. `D` = `window.DHDATA`, `DH` = global helper object.

## 0. Shell, helpers and conventions (core.js) — read this first

### Shell
- Top bar: menu toggle (`#menuBtn` — on width ≤ 760px toggles side menu `.open`, otherwise toggles `.collapsed`; charts are resized afterwards), global search input `#gsearch` (Enter → stores value in `DH.searchQ` and navigates to `explorer`; explorer pre-fills its free-text field `exQ` with it and runs the search), language select `#shellLang` (tr/en/ru/uz), button `#notesBtn` "Taleplerim" with counter `#noteCount`, button `#archBtn` (opens `DH.arch()` modal – architecture), button `#featBtn` (opens `DH.features()` modal – feature list), prototype mode buttons `[data-mode]` = `app` / `login` (stored in sessionStorage `dh-mode`).
- Page title: "DocHub İçerik Yönetimi".
- Routing: `location.hash` = `#<key>` or `#<key>-<param>` (first "-" splits; e.g. `#doc-4756`, `#cabinets-...`). Unknown key → `dash`. `DH.go(h)` sets hash (re-renders if same). `PARENT = { doc: "explorer" }` → when on `doc` the menu highlights "Belge gezgini".
- Any element with `data-go="<route>"` navigates (except clicks on INPUT elements); any element with `data-toast="<text>"` shows a toast with that text (2.6 s). On mobile (≤760px) navigation closes the side menu.
- Login mode: when MODE = "login" the shell bar and app are hidden and `S.login` is rendered into `#loginView`.

### Menu (MENU array, in order; badge numbers are hard-coded)
| Group | key | Label | icon | badge |
|---|---|---|---|---|
| Genel | dash | Gösterge paneli | dash | |
| Genel | tasks | Görevlerim | inbox | 7 |
| Genel | reports | Raporlar | chart | |
| İçerik | explorer | Belge gezgini | search | |
| İçerik | cabinets | Kabinetler | cabinet | |
| İçerik | evrak | Gelen-giden evrak | inbox2 | |
| İçerik | upload | Belge yükle | upload | |
| İçerik | shares | Paylaşımlar | share | |
| Kalite (ISO 9001) | qpanel | Kalite paneli | quality | 1 |
| Kalite (ISO 9001) | qdocs | Kontrollü dokümanlar | book | |
| Kalite (ISO 9001) | qcr | Değişiklik talepleri | request | |
| Kalite (ISO 9001) | qack | Okuma onayları | ack | |
| Yapılandırma | doctypes | Belge türleri ve indeksler | tag | |
| Yapılandırma | cabtpl | Kabinet şablonları | grid | |
| Yapılandırma | repos | Depolar ve sunucular | server | |
| İş akışları | designer | Akış tasarımcısı | flow | |
| İş akışları | review | Belge inceleme | review | |
| İş akışları | flows | Akış izleme | monitor | |
| Yetkilendirme | org | Organizasyon | org | |
| Yetkilendirme | roles | Roller ve izinler | shield | |
| Yetkilendirme | users | Kullanıcılar | group | |
| Yetkilendirme | effective | Yetki analizi | key | |
| Sistem | integ | Entegrasyonlar | plug | |
| Sistem | audit | Denetim günlüğü | log | |
| Sistem | trash | Çöp kutusu | trash | |
| Sistem | config | Ayarlar | gear | |

(`doc` = document detail and `login` are not in the menu.)

### Helpers that define reusable UI patterns
- `DH.head({crumb, title, lead, tech, acts})` → page header: breadcrumb (buttons with data-go for items that have a target), H1 title, lead paragraph, a "tech" badge "Yayındaki karşılığı: <tech>" (= the SAP counterpart), and action buttons on the right.
- `DH.kpi({l, v, n, cls, sp, go})` → KPI tile: label `l`, big value `v`, note `n`, value colour class (`v-warn`, `v-bad`, `v-good`), optional sparkline container id `sp`, optional navigation `go`.
- `DH.spark(id, data, color)` → small line sparkline with area and end-point marker.
- `DH.chartCard(id, title, hint, size, extra)` → card with H2 title, hint text, chart container (size class "l" = large), optional extra header buttons.
- `DH.tabs(id, items, sel)` → tab strip; items `[key, label]`.
- `DH.pill(text)` → status pill. Colour map (PILL): Arşivlendi=info, Akışta=warn, İmzalı=good, Taslak=neutral, Reddedildi=bad, Çevrimiçi=good, Uyarı=warn, Çevrimdışı=bad, Aktif=good, Pasif=neutral, Kilitli=bad, Planlandı=violet, Bağlı=good, Gecikmiş=bad, Riskte=warn, Zamanında=good, Devam ediyor=info, Tamamlandı=good, Bekliyor=warn, Yayında=good, Kaydedildi=info, Havale edildi=info, Cevap bekliyor=warn, Cevaplandı=good, Kapatıldı=neutral, Süresi geçti=bad, Gönderildi=good, Onay bekliyor=warn, Süresi doldu=neutral, İptal edildi=neutral, Teslim alındı=violet, Kabul edildi=good, Ara sürüm=info, Düzenleniyor=warn, Nihai (bekleniyor)=violet, Nihai=good, Yüksek=bad, Normal=neutral, Başarılı=good, Hata=bad, Erişim reddedildi=bad, Gecikti=bad, Tasarımda=violet. Any other text → neutral.
- `DH.assume(txt)` → yellow "Varsayım · <txt>" box (stated assumption / business rule).
- `DH.toast(msg)` → transient message (2600 ms).
- `DH.modal(html)` → modal dialog; closes on background click or any `[data-close]` element.
- `DH.copyText(txt, el)` → clipboard; toasts "Panoya kopyalandı" or fallback "Metni seçtim, Ctrl+C ile kopyalayın".
- `DH.user(id)`, `DH.unit(id)`, `DH.sector(id)`, `DH.dtype(id)`, `DH.doc(idOrNo)` (matches `d.id` or `String(d.no)`), `DH.orgPath(unitId)` = `<sector.name> / <unit.name>`.
- `DH.fmt(v, d)` = locale number formatting (tr-TR default; d decimals). `DH.money(v)` = ≥1e9 → `fmt(v/1e9,2)+" mlr"`, ≥1e6 → `fmt(v/1e6,1)+" mn"`, else fmt(v).
- `DH.months12()` = last 12 month labels from D.months ending with "Kas": `Ara, Oca, Şub, Mar, Nis, May, Haz, Tem, Ağu, Eyl, Eki, Kas`.
- `DH.noteBox(key, title)` – every screen ends with a yellow "Değişiklik talebi: <title>" textarea (prototype feedback, stored in localStorage `dh-notes`; NOT a product feature). The "Taleplerim" modal lists notes ("<n> ekranda not var. Kopyalayıp sohbete yapıştırın." / "Henüz not yok. Her ekranın altındaki sarı kutuya yazdıklarınız burada toplanır."), buttons "Notları temizle" (→ confirm "Tüm notlar silinsin mi?" / "Evet, sil" → toast "Notlar silindi"), "Kopyala", "Kapat". Ignore for implementation.
- `DH.pageHtml(d)` – fake document preview (see `doc` screen).
- `DH.timeline(d)` – fixed 7-step flow history timeline (see `tasks`).

# Screens

### login — Giriş ekranı / Oturum aç (Login)
- **Purpose:** Left panel heading "SAP içerik sunucusundaki tüm belgeler tek ekranda" and text "Belgeleri indeksleriyle arayın, onay akışlarını yönetin, kimin neyi gördüğünü sektör, birim ve kullanıcı düzeyinde belirleyin." Form lead: "SAP kullanıcı adınızla giriş yapın." — English: login page with SAP username/password or corporate SSO.
- **Prototype's stated SAP counterpart:** none (no DH.head on this screen). (Implied: SAP Fiori Launchpad logon / SSO.)
- **Layout:**
  1. Left panel: logo + "DocHub"; H2 + paragraph above; bullet list of 4 facts: "**1.284.530** arşivlenmiş belge", "**6** içerik deposu", "**4** dil: Türkçe, English, Русский, O'zbekcha", "**SAP SSO** kurumsal oturum ile giriş".
  2. Right panel form `loginForm`: H1 "Oturum aç"; lead "SAP kullanıcı adınızla giriş yapın."; fields: "Kullanıcı" (input `lgU`, default "DKARIMOV"), "Parola" (password `lgP`, empty, placeholder "••••••••"), "Dil" (language select `lgL` with Türkçe / English / Русский / O'zbekcha; default = current language, initially tr).
  3. Buttons: "Giriş yap" (submit, primary), "Kurumsal oturum (SSO) ile devam et".
  4. Hint: "Özbekçe seçildiğinde SAP standart düğmeleri İngilizce görünür (SAP Özbekçe dil paketi sunmaz)."
- **Actions:** Submit "Giriş yap" → no validation; sets mode "app" and enters the application (dashboard / current hash). "Kurumsal oturum (SSO) ile devam et" → same (data-mode="app"). Changing "Dil" switches UI language immediately (stored in localStorage `dh-lang`).
- **Statuses / pills:** none.
- **Data used:** none (numbers are hard-coded).
- **Business rules visible:** UI languages tr, en, ru, uz (uz = "uz-Latn"); SAP has no Uzbek language pack, so SAP standard buttons appear in English when Uzbek is chosen. Login via SAP user (e.g. DKARIMOV = D.users U01.sap) or SSO.

### dash — Gösterge paneli (Dashboard)
- **Purpose:** "İçerik sunucusundaki belge hacmi, depolama, onay akışları ve indeks kalitesi. Rakamlar SAP'den gece 02:00'de güncellenir; akış ve görev sayıları canlıdır." — Overview dashboard of volume, storage, workflow and index quality KPIs.
- **Prototype's stated SAP counterpart:** `Özel sayfa (UI5 + ECharts) · analitik CDS`
- **Layout:**
  1. Header actions: "Düzeni kaydet", "Belge yükle" (primary, upload icon).
  2. KPI row (6 tiles, each with a 12-point sparkline):
     | Label | Value | Note | Colour | Sparkline (12 values) | Click → |
     |---|---|---|---|---|---|
     | Toplam belge | 1.284.530 | +38.920 bu ay | default | sp1: 1110,1131,1150,1170,1186,1203,1219,1234,1248,1261,1272,1284 (accent) | explorer |
     | Depolama | 2,41 TB | Doluluk: %68 | default | sp2: 1.9,1.95,2.0,2.05,2.1,2.14,2.19,2.24,2.28,2.32,2.37,2.41 (violet) | repos |
     | Bu ay yüklenen | 38.920 | Geçen aya göre: +%6,2 | default | sp3: 29,31,33,30,34,36,32,35,37,36,36.6,38.9 | reports |
     | Bekleyen onay | 146 | Gecikmiş: 23 | warn | sp4: 120,131,118,140,152,139,128,133,149,160,151,146 | flows |
     | SLA uyumu | %92,4 | Hedef: %95 | warn | sp5: 94,95.1,93.8,92,91.4,93.3,94.2,93.6,92.1,91.7,92.8,92.4 | flows |
     | İndeksi eksik | 1.203 | Toplamın %0,09'u | bad | sp6: 1800,1720,1650,1600,1510,1490,1420,1380,1330,1290,1240,1203 | doctypes |
     (All values hard-coded. Sum of D.doctypes[].missing = 512+96+214+288+77+16+0 = 1203, consistent with "İndeksi eksik"; 1203/1,284,530 ≈ 0.09 %.)
  3. Row 2 (2:1):
     - Chart `c-in` "Aylık belge girişi", hint "Depo kırılımı · son 12 ay · bin belge" — **stacked bar** (stack "a"), x = months12 (Ara..Kas), y = thousand docs, one series per repository: Z1 [13.1,13.6,14.2,13.4,14.8,15.2,14.1,14.9,15.6,15.3,15.9,16.4], Z2 [3.1,3.3,3.5,3.2,3.6,3.9,3.4,3.7,3.9,3.8,4.0,4.2], Z3 [5.4,5.6,6.0,5.5,6.1,6.3,5.9,6.2,6.5,6.4,6.6,6.9], Z4 [1.6,1.7,2.4,1.8,1.9,2.0,1.7,2.6,2.1,1.9,2.0,2.1], Z5 [0.4,0.5,0.5,0.4,0.6,0.6,0.5,0.6,0.6,0.7,0.6,0.7], DM [6.9,7.1,7.4,7.0,7.6,7.9,7.3,7.8,8.1,7.9,8.3,8.6]. Legend top, axis tooltip.
     - Chart `c-repo` "Depo bazında doluluk", hint "GB · toplam 2,41 TB" — **donut** (pie radius 48–72%), one slice per D.repos: name = `<id> · <name>`, value = `gb`; label "{name}\n{value} GB"; tooltip "<name> <value> GB · %<percent>".
  4. Row 3 (3 columns):
     - Chart `c-sec` "Sektör ve belge türü", hint "Bin belge" — **horizontal stacked bar**; y categories: Merkez, Lojistik, Tekstil, İnşaat, Enerji; one series per doc type name (D.doctypes order: Gelen fatura, Ödeme belgesi, Satış sözleşmesi, Satınalma siparişi eki, Personel özlük belgesi, Hukuki sözleşme, Teknik çizim). Data matrix rows (per sector in y order) × columns (doc type): Merkez [30,12,61,8,9,0,0]; Lojistik [8,2,18,41,6,0,0]; Tekstil [5,9,14,66,3,5,0]; İnşaat [9,3,70,22,32,2,347]; Enerji [10,2,49,54,12,4,0]. (Series i takes column i of each row.)
     - Chart `c-flow` "Akış durumu", hint "Açık akış örnekleri" — **stacked bar** x: Fatura, Sözleşme, Personel; series Zamanında [64,21,20] (green), Riskte [11,4,2] (yellow), Gecikmiş [9,6,0] (red).
     - Chart `c-srv` "İçerik sunucusu yanıt süresi", hint "Son 24 saat · ms" — **line** (smooth), x = "00:00".."23:00", series CS-PRD-01 = wave(30,25,3), CS-PRD-02 = wave(42,30,5), CS-DR-01 = wave(95,60,2) dashed; wave(b,a,s)[i] = round(b + a·max(0, sin((i−7)/3.5)) + (i·s mod 7)).
  5. Row 4 (2 cards):
     - "Bekleyen işlerim" (button "Tümü" → tasks): first 5 of D.tasks; each item: clock icon (red if due = "Gecikti" else warn), bold `step`, sub "<doc.id> · <doc.title>", pill = "Gecikti" if `due === "Gecikti"` else `pri` (Yüksek/Normal), button "Aç" → tasks.
     - "Son etkinlik" (button "Denetim günlüğü" → audit): first 6 of D.audit; icon lock (code "!" red), upload (U), check (F), eye (other); bold "<user.name> · <ev>", sub "<target> · <ch>", right: time HH:MM (`a.time.slice(11)`).
- **Actions:** "Düzeni kaydet" → toast "Panel düzeni kaydedildi". "Belge yükle" → upload. KPI tiles navigate (see table). "Tümü"/"Aç" → tasks. "Denetim günlüğü" → audit.
- **Statuses / pills:** Gecikti, Yüksek, Normal.
- **Data used:** D.tasks[].step, .due, .pri, .doc (→ D.docs .id, .title); D.audit[].user (→ users.name), .ev, .code, .target, .ch, .time; D.repos[].id, .name, .gb; D.doctypes[].name.
- **Business rules visible:** KPI figures refreshed nightly from SAP at 02:00; workflow and task counts are live. SLA target 95 %. Task pill shows "Gecikti" (overdue) when due date passed, otherwise priority.

### tasks — Görevlerim (My tasks / inbox)
- **Purpose:** "Size ve vekâlet ettiğiniz kişilere atanan onay adımları. Karar verdiğinizde akış bir sonraki adıma geçer." — Approval inbox for the user and their delegators; deciding moves the workflow forward.
- **Prototype's stated SAP counterpart:** `Özel sayfa · My Inbox benzeri`
- **Layout:**
  1. Header action: "Vekâlet ver".
  2. Left (side list) table, columns: **Görev** (bold step + sub doc id), **Süre** (pill Gecikti or priority + sub `due` text). Selected row highlighted; default selected task = T1.
  3. Right detail card: H2 = task `step`; chip "<flow.name> · <flow.ver>"; hint "Gönderen: <from user name> · Bekleme: <age> · Son tarih: <due>".
     - Left half: document preview (`DH.pageHtml(d)`).
     - Right half: toolbar with doc id (bold), button "Belgeyi aç" (→ `doc-<no>`), and if task.flow === "WF02" also primary button "İncelemeyi aç" (→ review).
     - Key/value list of the first 6 index fields of the doc type: label = field name, value = `d.idx[field.name]` (numbers formatted).
     - Field "Açıklama" (textarea `tkC`, placeholder "Kararınızın gerekçesi (reddet ve iade için zorunlu)").
     - Decision toolbar: "Onayla" (good), "Reddet" (bad), "İade et", "Devret" (ghost).
     - Hint: "Bu adımda e-imza istenmez. E-imza adımı onaydan sonra gelir (planlandı)."
  4. Card "Akış geçmişi": timeline (`DH.timeline(d)`), always these 7 steps:
     1. "Belge yüklendi" – "Aziza Rakhimova · <d.date> 09:14" – done
     2. "İndeks kontrolü" – "Aziza Rakhimova · onayladı · 80 dk" – done
     3. "Tutar > 50 mn UZS?" – "Koşul: Evet → paralel onay" – done
     4. "Müdür + finans direktörü" – "Murat Aydın onayladı · Sergey Ivanov bekleniyor" – current
     5. "E-imza" – "Planlandı" – todo
     6. "SAP: faturayı kaydet" – "BAPI_INCOMINGINVOICE_CREATE" – todo
     7. "Arşivlendi" – "" – todo
  - Empty state (no tasks): "Bekleyen göreviniz yok."
- **Actions:**
  - Row click → selects task, re-render.
  - "Onayla"/"Reddet"/"İade et": if decision ≠ "Onaylandı" and Açıklama empty → focus field + toast "Reddet ve iade için açıklama yazın" (stop). Otherwise the task is removed from D.tasks, selection moves to the first remaining task, toast "Karar kaydedildi: <Onaylandı|Reddedildi|İade edildi>".
  - "Devret" → toast "Görev devredildi: Sergey Ivanov".
  - "Vekâlet ver" → toast "Vekâlet: 10–14 Aralık arası Murat Aydın".
  - "Belgeyi aç" → `doc-<no>`; "İncelemeyi aç" → review (only WF02 contract flow).
- **Statuses / pills:** Gecikti, Yüksek, Normal; decision values Onaylandı / Reddedildi / İade edildi.
- **Data used:** D.tasks[].id, .doc, .flow, .step, .from, .age, .due, .pri; D.flows[].name, .ver; D.docs (via DH.doc) .id, .no, .type, .idx, .date; D.doctypes[].fields[].name (first 6); D.users[].name.
- **Business rules visible:** Comment mandatory for Reject and Return (İade), optional for Approve. Tasks include substitutes' (vekâlet) tasks; delegation has a date range and a substitute user. Tasks can be forwarded (Devret). Decision advances the flow. E-signature is a separate later step (planned). Contract-flow (WF02) tasks open the collaborative review screen.

### reports — Raporlar (Reports)
- **Purpose:** "Hazır raporlar. Her rapor filtrelenebilir, Excel'e aktarılabilir ve e-posta ile düzenli gönderilebilir." — Predefined analytical reports with filter, Excel export and email subscription.
- **Prototype's stated SAP counterpart:** `Özel sayfa (UI5 + ECharts) · analitik CDS sorguları`
- **Layout:**
  1. Header action: "Yeni rapor".
  2. Left tree/list of 8 reports (REPORTS; key, title, chart hint):
     | key | Title | Hint |
     |---|---|---|
     | vol | Belge hacmi | Aylık giriş, depo ve belge türü kırılımı |
     | stor | Depolama büyümesi ve tahmin | GB · 12 ay gerçekleşen + 6 ay tahmin |
     | unit | Birim bazında belge dağılımı | Sektör > birim · belge sayısı |
     | act | Kullanıcı etkinliği | Gün ve saat bazında erişim yoğunluğu |
     | sla | Akış performansı (SLA) | Adım bazında ortalama süre |
     | qual | İndeks kalitesi | Belge türü bazında eksik zorunlu alan |
     | ret | Saklama süresi dolacak belgeler | Yıllara göre imha / gözden geçirme |
     | sec | Erişim reddi ve güvenlik | Reddedilen erişim denemeleri |
     Default = vol.
  3. Filter bar: "Dönem" (Son 12 ay [12, default] / Son 6 ay [6] / Bu yıl [y]); "Sektör" (Tümü + D.sectors names: Enerji, İnşaat, Tekstil, Lojistik, Merkez); "Depo" (Tümü + "<id> · <name>" for each D.repos); "Belge türü" (Tümü + D.doctypes names); button "Uygula".
  4. Chart card `rp-c` with title = report title, hint = report hint, header buttons "Excel" and "Abone ol". Chart per report:
     - vol: **stacked bar**, x = months12, y name "bin", one series per doc type; value[m] = round((count/12000)·(0.85 + ((m·7 + i·3) mod 6)/20))/10 (i = doc type index).
     - stor: **line** with area; x = months12 + Ara, Oca, Şub, Mar, Nis, May (18 points); y "GB" min 1800; "Gerçekleşen" [1900,1950,2000,2050,2100,2140,2190,2240,2280,2320,2370,2410]; "Tahmin" dashed: nulls for first 11, then 2410,2455,2500,2548,2596,2645,2695; "Kapasite sınırı" constant 3500 dotted red.
     - unit: **treemap**; level 1 = sectors (colour per sector), children = units of sector with value = 30000 + ((i+1)·(j+3)·17351) mod 160000 (i sector idx, j unit idx in sector).
     - act: **heatmap**; x = hours "0".."23", y = Pzt, Sal, Çar, Per, Cum, Cmt, Paz; value = round(w·400·max(0.03, sin((h−7)/3.6)) + (h·d) mod 13), w = 1 for weekdays, 0.15 for weekend; visualMap 0–420.
     - sla: **bar + step line**; x = İndeks kontrolü, Birim müdürü onayı, Müdür + finans direktörü, Hukuk incelemesi, İK doğrulaması; "Ortalama süre" bars [3.2, 11.8, 21.4, 29.6 (red – exceeds SLA), 6.1]; "SLA" dashed step line [8, 16, 24, 24, 8]; y "sa".
     - qual: **horizontal bar**, y = doc type names, x "%" ; value = round(missing/count·10000)/100 ; label "%{c}".
     - ret: **stacked bar** x = 2027…2031; "İmha edilecek" [8200,11400,12900,15100,17800], "Gözden geçirilecek" [2100,2600,3300,3100,4200].
     - sec: **line** x = months12; "Erişim reddedildi" [41,38,52,47,33,29,36,61,44,39,35,28] (area), "Başarısız giriş" [12,9,15,11,8,7,10,14,9,8,6,5].
  5. Table below chart (columns depend on report):
     - vol & stor: Depo | Belge | Boyut (GB) | Aylık büyüme — rows D.repos: "<id> <name>", docs, gb, "%growth".
     - unit: Birim | Belge | Bu ay | Akışta — first 9 D.units: orgPath, 42000 + i·13711 mod 90000, 900 + i·377 mod 2400, 3 + i·7 mod 30.
     - act: Kullanıcı | Görüntüleme | İndirme | Yükleme — first 8 users: 120+i·97 mod 400, 20+i·31 mod 90, i·13 mod 60.
     - sla: Adım | Ortalama (sa) | SLA (sa) | Gecikme oranı — İndeks kontrolü 3,2 / 8 / %4; Birim müdürü onayı 11,8 / 16 / %9; Müdür + finans direktörü 21,4 / 24 / %17; Hukuk incelemesi 29,6 / 24 / %38; İK doğrulaması 6,1 / 8 / %3.
     - qual: Belge türü | Belge | İndeksi eksik | Oran — per doc type: count, missing, "%" + fmt(missing/count·100, 2).
     - ret: Belge türü | 2027 | 2028 | 2029 — 1200+i·517 mod 3000, 1800+i·911 mod 4000, 2100+i·733 mod 5000.
     - sec (non-numeric): Zaman | Kullanıcı | Hedef | Kanal — D.audit entries with code "!" followed by first 3 audit entries: time, user name, target, ch.
- **Actions:** Click report → select & re-render. "Uygula" → toast "Rapor güncellendi". "Excel" → toast "Excel dosyası hazırlandı". "Abone ol" → toast "Her pazartesi 08:00 e-posta ile gönderilecek". "Yeni rapor" → toast "Rapor tasarımcısı ikinci aşamada".
- **Statuses / pills:** none.
- **Data used:** D.repos (.id, .name, .docs, .gb, .growth), D.units (.id, .sector, .name), D.sectors (.id, .name), D.users (.name), D.doctypes (.id, .name, .count, .missing), D.audit (.time, .user, .target, .ch, .code).
- **Business rules visible:** Index quality ratio = missing / count × 100 (2 decimals). Storage capacity limit 3500 GB; 6-month forecast. Email subscription weekly Monday 08:00. Report designer is phase 2. SLA per step: İndeks kontrolü 8 h, Birim müdürü onayı 16 h, Müdür + finans direktörü 24 h, Hukuk incelemesi 24 h, İK doğrulaması 8 h.

### explorer — Belge gezgini (Document explorer)
- **Purpose:** "Belgeleri depo, tür, organizasyon ve indeks değerleriyle arayın. Satıra tıklayınca belge açılır; yalnız yetkiniz olan belgeler listelenir." — Search documents by repository, type, org and index values; only authorised documents are listed.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu + özel indeks arama`
- **Layout:**
  1. Header actions: "Aramayı kaydet", "Belge yükle" (primary → upload).
  2. Assumption box: "İndeks değerleri SAP tarafında, belge kimliğine bağlı Z tablolarında tutulur (ZDH_INDEX). Content Server yalnız dosyayı saklar. Arama SAP'de çalışır, dosya yalnız açılınca sunucudan okunur."
  3. Filter card:
     - "Belge no, başlık veya değer" (input `exQ`, placeholder "Örn. F-26050, Navoi, 450004712"; prefilled from global search).
     - "Depo": Tümü + "<repo.id> · <repo.name>" (Z1 · Finans belgeleri, Z2 · Satış belgeleri, Z3 · Satınalma belgeleri, Z4 · Personel özlük, Z5 · Hukuk ve sözleşmeler, DM · Teknik çizimler (DMS)).
     - "Belge türü": Tümü + doc type names.
     - "Sektör": Tümü + sector names.
     - "Durum": Tümü, Arşivlendi, Akışta, İmzalı, Taslak, Reddedildi.
     - Button "Ara" (primary).
     - Collapsible "İndeks koşulları" (open if the first condition has a value): repeated rows [index field select | operator select | value input (placeholder "Değer") | remove (x)]. Field options = all distinct field names over all doc types where `srch = true` (in doc-type order). Operators: "=", "≠", ">", "<", "içerir", "arasında". Default one row: ["Tutar", ">", ""]. Button "Koşul ekle" (adds ["Satıcı", "=", ""]); hint "Koşullar VE ile birleşir. Tam metin arama (OCR) ikinci aşamada."
     - Chips "Kayıtlı aramalar:" — "Akıştaki faturalar" (type ZFI_INV, status Akışta), "Hukuki sözleşmeler" (ZLG_CTR, any), "Taslak belgeler" (any type, Taslak), "Personel özlük" (ZHR_PER, any).
  4. Results card: toolbar with count "Bulunan belge: <n>", buttons "Toplu indir", "Akış başlat", "Excel". Table columns: [checkbox "Tümünü seç"] | **Belge** (title bold; sub "<id> · <fmt> · <pages> s.") | **Tür** (doc type name; sub "<type> · <repo>") | **SAP nesnesi** (obj; sub objKey) | **Sektör / birim** (orgPath) | **Tarih** (date) | **Boyut** (num, "<size,1> MB") | **Durum** (pill). Empty: "Bu ölçütlerle belge bulunamadı. Filtreleri azaltmayı deneyin."
- **Actions:**
  - Search runs on load, on "Ara", Enter in text field, and on change of any of the 4 selects.
  - Filter logic (all AND): repo equals; type equals; sector = unit's sector; status equals; free text: lower-cased (tr locale) haystack = `id + " " + title + " " + objKey + " " + all idx values joined by space`, must contain query. Each index condition with non-empty value: if doc has no such idx field → excluded; numeric value n = parse(value with "." removed and "," → "."); ">" → idx > n; "<" → idx < n; "=" → String(idx) === value; "≠" → String(idx) !== value; "içerir" → case-insensitive substring; "arasında" not implemented (always passes).
  - Row click → `doc-<no>` (checkbox clicks don't navigate).
  - "Koşul ekle" / remove (x) (if last removed, resets to ["Tutar", ">", ""]).
  - Saved-search chip → sets type & status, clears text/repo/sector, re-renders.
  - "Aramayı kaydet" → toast "Arama kaydedildi: Akıştaki faturalar". "Toplu indir" → "Seçili belgeler ZIP olarak hazırlanıyor". "Akış başlat" → "Seçili belgeler için akış başlatıldı". "Excel" → "Excel dosyası hazırlandı".
- **Statuses / pills:** Arşivlendi, Akışta, İmzalı, Taslak, Reddedildi.
- **Data used:** D.docs[].no, .id, .title, .type, .repo, .obj, .objKey, .unit, .date, .size, .pages, .fmt, .status, .idx; D.doctypes[].id, .name, .fields[].name, .srch; D.repos[].id, .name; D.sectors[].id, .name; D.units (sector lookup).
- **Business rules visible:** Index values live in SAP Z table ZDH_INDEX keyed by document id; content server stores only the file; search runs in SAP; file read only when opened. Only authorised documents listed. Conditions combined with AND. OCR full-text search = phase 2. Free-text search also covers index values and SAP object key.

### doc — Belge detayı (Document detail / object page)
- Route: `#doc-<no>` (e.g. `doc-4756`); `DH.doc(p)` matches `d.id` or `d.no`; fallback = D.docs[0] (DOC-2026-004756, ZFI_INV, status forced to "Akışta"). Menu highlight: "Belge gezgini".
- **Purpose:** no lead text; title = document title. English: object page of a single archived document with preview and 10 tabs.
- **Prototype's stated SAP counterpart:** `Fiori Elements nesne sayfası + özel önizleme`
- **Layout:**
  1. Breadcrumb: "Belge gezgini" (→ explorer) / `<d.id>`. Title = `d.title`.
  2. Header actions: "İndir"; "Teslim al" / "Teslim et" (toggle, lock icon, id dcCo); "E-posta ile gönder"; "Süreli bağlantı"; "İmzala"; "Akış başlat" (primary).
  3. Status toolbar: pill(d.status); chips `<d.id>`, `<doctype.name>`, `<repo.id> · <fmt> · <pages>`, `<orgPath(unit)>`, "Sürüm <d.ver>"; if checked out: pill "Teslim alındı" + hint "Siz düzenliyorsunuz, diğerleri salt okunur görür".
  4. Cabinet/tag toolbar: "Kabinet:" chip with cabinet path of the document (`DH.cabPathOf(d.id)` = names from cabinet root to the folder containing the doc, joined " / "; fallback text "Sözleşmeler / Namuna Enerji (2000) / Toshkent / SZL-2026-0141 · Toshkent Energo Servis / Faturalar") → click navigates to cabinets; "Etiketler:" chips "#bakım", "#2026-Q4", "+" chip; ghost button "Favori" (star).
  5. Two columns:
     - Left card "Önizleme": "Sayfa: 1 / <pages>", buttons "‹" (Önceki sayfa), "›" (Sonraki sayfa), eye button (full screen). Preview (`DH.pageHtml`): for ZFI_INV a rendered invoice "HISOB-FAKTURA": seller `idx["Satıcı adı"]`, "INN 30<Satıcı>7 · Toshkent", "№ <Fatura no>", <Fatura tarihi>, "Xaridor: Namuna Holding · <sector name>", lines: "Texnik xizmat ko'rsatish" qty 1 = net·0.62; "Ehtiyot qismlar" qty 14 = net·0.38; "QQS 12%" = VAT; "Jami" = Tutar UZS, where net = round(Tutar/1.12), VAT = Tutar − net; stamp "ARXIVLANDI <date>" if status İmzalı or Arşivlendi. Other types: header = first part of title, "<objName> · <objKey>", format & date, placeholder lines; ZDM_DRW shows a drawing sketch "C-01". Hint under preview: "Dosya, içerik sunucusundan imzalı ve süreli adresle okunur (SAP ArchiveLink)."
     - Right card: tabs (default "idx"):
       `idx` "İndeksler", `sap` "SAP bağlantısı", `ver` "Sürümler", `flow` "Akış geçmişi", `track` "Takip", `com` "Yorumlar (3)", `rel` "İlişkili belgeler", `sign` "İmzalar", `acc` "Kimler erişebilir", `log` "Erişim günlüğü".
  6. Tab contents:
     - **İndeksler:** hint "Alanlar belge türü tanımından gelir. SAP kaynağı olan alanlar SAP nesnesinden doldurulur."; chip doc type id; button "Düzenle"/"Kaydet" (toggle). Form: one field per doctype field: label = name (+ red "*" if req); value = idx value (numbers formatted); editable only in edit mode AND field has no SAP source (`src` empty) AND not hidden; field tech "ZZ_SAL" (Brüt ücret) is shown masked "•••••••• " with help "Hassas alan: yalnız İK belge sorumlusu rolü görür"; fields with src show help "SAP: <src>".
     - **SAP bağlantısı:** key/values: "SAP nesne türü" = `<obj> · <objName>`; "Nesne anahtarı" = objKey; "Belge türü (AR_OBJECT)" = doctype id; "İçerik deposu (ARCHIV_ID)" = `<repo.id> · <repo.server>`; "Belge kimliği (ARC_DOC_ID)" = arcId; "Bağlantı tablosu" = TOA01; "Arşivleme tarihi" = d.date; "Saklama bitişi" = `<d.date first 6 chars (DD.MM.)><2026 + ret> · <ret> yıl`. Buttons "SAP'de aç" (toast "SAP GUI: FB03 açılıyor"), "Bağlantıyı onar" (toast "Bağlantı yeniden kuruldu"), "Başka nesneye bağla" (toast "İkinci SAP nesnesine bağlantı eklendi").
     - **Sürümler:** hint "Akış sırasındaki her tur ara sürüm (v0.x) oluşturur; onaylar bitince ana sürüm (v1.0) kilitlenir. Okuyucular yalnız son ana sürümü görür."; buttons "Değişiklikleri incele" (→ review), "Yeni sürüm yükle" (toast "Yeni sürüm yükleme penceresi"). Table: Sürüm | Tarih | Kişi | Not | Boyut | (button "Karşılaştır" → review). Rows: v<d.ver>, "<date> 11:02", Aziza Rakhimova, "İndeks düzeltmesi: masraf yeri", size MB; v<d.ver−1 or 1>, "<date> 09:14", Aziza Rakhimova, "İlk yükleme (tarama)", size·0.9 MB.
     - **Akış geçmişi:** the 7-step timeline (see tasks).
     - **Takip** (`DH.trackHtml`): 3 summary blocks: "Şu an kimde" = Sergey Ivanov / "Müdür + finans direktörü"; "Bu adımda" = "22 sa" / "SLA: 24 sa"; "Geçerli sürüm" = v<d.ver> / "Teslim alınmadı". Then event list (icon, event, detail, time): Yüklendi – "Aziza Rakhimova · Fiori · v0.1" – <date> 09:14; İndeks kontrolü için açıldı – "Aziza Rakhimova · 4 dk" – 09:20; İndeks değiştirdi – "Masraf yeri · v0.2" – 11:02; Akışa girdi – "Gelen fatura onayı · v3" – 11:03; Onayladı – "Murat Aydın · Birim müdürü onayı" – 15:47; E-posta ile gönderildi – "legal@navoimetall.uz · 7 gün" – 02.12.2026 10:30; Dış alıcı açtı – "legal@navoimetall.uz · 2 kez" – 02.12.2026 12:11; Bekliyor – "Sergey Ivanov · Müdür + finans direktörü · 22 sa" – şimdi.
     - **Yorumlar (3):** list of comments (avatar initials, name, timestamp, text): Aziza Rakhimova 02.12.2026 11:04 "Masraf yerini EN110010 olarak düzelttim, irsaliye ekte."; Murat Aydın 02.12.2026 14:31 "@Sergey Ivanov tutar sözleşme limitinin üstünde, kontrol eder misiniz?"; Sergey Ivanov 03.12.2026 08:12 "Ek protokol var, Ekler klasöründe. Uygun." Field "Yorum ekle" (textarea, placeholder "@ ile kişi etiketleyin"), button "Gönder" → toast "Yorum eklendi, Murat Aydın'a bildirim gitti".
     - **İlişkili belgeler:** table Belge | İlişki | Kaynak; rows: D.docs[4] "Satınalma siparişi eki" "SAP · aynı satıcı ve sipariş"; D.docs[7] "Bağlı sözleşme" "Kabinet · aynı sözleşme klasörü"; D.docs[19] "Önceki fatura" "Elle bağlandı". Row click → doc-<no>. Button "İlişki ekle" → toast "Belge seçme penceresi".
     - **İmzalar:** violet box "Planlandı · E-imza entegrasyonu ikinci aşamada. Akıştaki “E-imza” adımı ve bu sekme hazır; sağlayıcı seçilince bağlanacak."; key/values "Seçenekler" = "E-IMZO (Özbekistan) · e-imza / mobil imza (Türkiye) · PAdES uzun süreli imza"; "İmza biçimi" = "PDF içinde PAdES-LT, imzalı sürüm yeni sürüm olarak arşivlenir"; "Doğrulama" = "Her açılışta imza ve sertifika zinciri kontrol edilir". Table İmzalayan | Rol | Durum: Murat Aydın / Birim yöneticisi / Planlandı; Sergey Ivanov / Finans onaycısı / Planlandı.
     - **Kimler erişebilir:** hint "Bu belgeyi görebilenler ve yetkinin kaynağı. Kapsam belgenin birimi: <orgPath>." Table Kişi | Yetki | Kaynak (chip): Aziza Rakhimova – "Görüntüle, İndir, Yükle, İndeks düzenle" – "Belge sorumlusu · Kendi birimi"; Murat Aydın – "Görüntüle, İndir, Akış başlat, İmzala" – "Birim yöneticisi · Kendi birimi"; Sergey Ivanov – "Görüntüle, İndir, İmzala" – "Finans onaycısı · Tümü"; Olga Smirnova – "Görüntüle, İndir, Yazdır" – "Denetçi · Tümü"; Dilshod Karimov – "Tüm eylemler" – "Sistem yöneticisi · Tümü". Buttons "Yetki analizinde aç" (→ effective), "Belgeye özel erişim ver" (toast "Belgeye özel erişim verildi (30 gün)").
     - **Erişim günlüğü:** table Zaman | Kişi | İşlem | Kanal; first 7 D.audit rows; İşlem = pill "Erişim reddedildi" when code "!" else `ev`.
- **Actions:**
  - "İndir" → toast "İndirme başladı (erişim günlüğüne yazıldı)".
  - "Teslim al" → checkedOut = true, toast "Belge sizde: başkaları yeni sürüm yükleyemez"; "Teslim et" → checkedOut = false, toast "Yeni sürüm yüklendi ve kilit kalktı".
  - "E-posta ile gönder" → opens **Paylaş modal** (DH.shareModal) on tab "E-posta ile gönder"; "Süreli bağlantı" → same modal switched to tab "Süreli bağlantı".
  - "İmzala" → toast "E-imza entegrasyonu planlandı". "Akış başlat" → toast "Akış başlatıldı: Gelen fatura onayı".
  - "+" tag chip → toast "Etiket eklendi"; "Favori" → toast "Favorilere eklendi"; full-screen eye → toast "Tam ekran görüntüleyici".
  - Tab click → switches tab (resets index edit mode). "Düzenle" → edit mode; "Kaydet" → toast "İndeksler kaydedildi, değişiklik günlüğe yazıldı".
  - **Shared modal "Paylaş" (DH.shareModal({title, id}))** — header "Paylaş", close (x), hint = document title; tabs:
    - "E-posta ile gönder" (mail, default): "Alıcılar" (input, default "legal@navoimetall.uz; ", placeholder "E-posta adresleri, noktalı virgülle", help "Dış adreslere gönderim rol izninize bağlıdır (Paylaşım izinleri)."); "Konu" (default = document title); "Mesaj" (textarea default "Sayın ilgili, belge ekte bilginize sunulur."); "Gönderim şekli" select: "Süreli bağlantı (önerilen)" [link, default] / "Dosya eki" [att]; "Bağlantı süresi" select: 24 saat / 7 gün (default) / 30 gün; checkbox "Filigran ekle (alıcı adresi, tarih)" (checked); checkbox "Okunduğunda bana bildir" (unchecked). Buttons "Vazgeç", "Gönder" → closes, toast "E-posta gönderildi (prototip): 1 alıcı, bağlantı 7 gün geçerli".
    - "Süreli bağlantı" (link): "İzin" select: "Yalnız görüntüle (tarayıcıda)" / "Görüntüle ve indir"; "Geçerlilik" select: 1 saat / 24 saat / 7 gün (default) / Özel tarih; "Parola" (text, placeholder "İsteğe bağlı"); "Görüntüleme sınırı" (default "10"); checkbox "Filigran ve ekran görüntüsü uyarısı" (checked); checkbox "Bağlantı yalnız kurum dışı e-posta doğrulamasıyla açılsın (tek kullanımlık kod)" (checked). Buttons "Kapat", "Bağlantı oluştur" → shows green box "Bağlantı hazır" with URL `https://dochub.namuna.uz/s/7KQ2-M9XA`, hint "7 gün geçerli · en çok 10 görüntüleme · tüm açılışlar günlüğe yazılır", button "Kopyala" (clipboard).
    - "Kişi ile paylaş" (int): "Kişi, birim veya rol" select = all D.users as "<name> · <orgPath(unit)>" (default U07 Sergey Ivanov); "İzin" select: Görüntüle / Görüntüle ve indir / Düzenle; "Bitiş" (default "31.12.2026"); hint "Belgeye özel erişim, rol yetkisine ek olarak verilir ve süresi dolunca kalkar." Buttons "Vazgeç", "Paylaş" → closes, toast "Paylaşıldı, kişiye bildirim gitti".
- **Statuses / pills:** document status (Arşivlendi, Akışta, İmzalı, Taslak, Reddedildi), Teslim alındı, Planlandı, Erişim reddedildi.
- **Data used:** D.docs[].id, .no, .title, .type, .repo, .obj, .objKey, .unit, .date, .size, .pages, .fmt, .status, .idx, .arcId, .ver; D.doctypes[].id, .name, .obj, .objName, .ret, .fields[] (.name, .tech, .req, .src); D.repos[].id, .server; D.users[].name; D.audit (first 7: .time, .user, .ev, .code, .ch); D.cabinets (path lookup).
- **Business rules visible:**
  - Retention end = archive date's day/month + (2026 + retention years) (i.e. archive date + `ret` years).
  - Index fields with SAP source are read-only (filled from SAP object); only non-SAP fields are editable; index changes are logged.
  - Sensitive field ZZ_SAL (Brüt ücret) masked unless role "İK belge sorumlusu" (R08, `sensitive: true`).
  - Check-out/check-in: while checked out by a user, others are read-only and cannot upload a new version; check-in uploads new version and releases lock.
  - Versioning: each round in a workflow creates an interim version v0.x; after approvals the main version v1.0 is locked; readers see only the latest main version.
  - Download is written to the access log. File is read from content server via signed, time-limited URL (ArchiveLink).
  - ArchiveLink link table TOA01; fields AR_OBJECT, ARCHIV_ID, ARC_DOC_ID.
  - Access shown = role-based (role · scope) plus document-specific grants (30 days default in toast); document-specific access is additional to roles and expires.
  - External email sending depends on role permission ("Paylaşım izinleri"); time-limited links with permission (view only / view+download), validity, optional password, view limit (default 10), watermark, external OTP verification; all opens logged.
  - E-signature (E-IMZO, Turkish e-signature/mobile signature, PAdES-LT) is planned phase 2; signed version archived as new version; signature and certificate chain validated on every open.
  - Comments support @mentions → notification to mentioned person.

### upload — Belge yükle (Upload document)
- **Purpose:** "Dosyaları sürükleyin, belge türünü seçin, indeksleri doldurun. SAP nesnesi verilirse indeksler SAP'den otomatik gelir." — Upload wizard: drop files, choose doc type, fill index (auto-fill from SAP object), link and start flow.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ArchiveLink (ARCHIV_CONNECTION_INSERT)`
- **Layout:**
  1. Step indicator: "✓ Dosya" (done), "2 Belge türü ve indeks" (current), "3 SAP bağlantısı", "4 Akış ve erişim".
  2. Left column:
     - Card with drop zone: "Dosyaları buraya bırakın", "PDF, TIFF, JPG, DOCX, DWG · en çok 50 MB", button "Dosya seç" (multiple file input). File list with progress bars: "Navoi_Metall_F-26112.pdf" 2,4 MB 100 %; "Navoi_Metall_irsaliye.pdf" 0,8 MB 100 %; "tarama_0412.tiff" 6,1 MB 64 %.
     - Card "Barkodlu toplu tarama": hint "Kâğıt belgeye barkod etiketi yapıştırılır, SAP'de barkod girilir, tarayıcıdan gelen dosya barkodla otomatik eşleşir (geç arşivleme)."; buttons "Barkod kuyruğu (37)", "Tarama istasyonları".
  3. Right card (form):
     - "Belge türü" select: each doctype as "<name> (<id>)" (default ZFI_INV).
     - "İçerik deposu" (read-only) = "<doctype.repo> · <repo.name>".
     - "SAP nesnesi (<doctype.obj>)" input (placeholder "Nesne anahtarı"; after fill = objKey of the first doc of that type) + button "SAP'den doldur".
     - H2 "İndeks alanları": one field per doctype field, label + "*" if req; if field has a value list (`list`) → select with those options; else input (DATS fields placeholder "GG.AA.YYYY"); after SAP fill, values from sample doc.
     - "Sektör / birim" select: all units as orgPath (default EN-MH = "Enerji / Muhasebe").
     - "Gizlilik" select: Genel [1] / Kuruma özel [2, default] / Gizli [3] / Çok gizli [4].
     - Checkbox (checked) "Yükledikten sonra akışı başlat: <flow name of doctype.flow or "—">".
     - Buttons "Taslak kaydet", "Arşivle" (primary).
- **Actions:** Change doc type → re-render form with that type's fields, clears fill. "SAP'den doldur" → fills object key & index values from SAP, toast "İndeksler SAP nesnesinden dolduruldu". "Arşivle" → toast "3 belge arşivlendi, akış başlatıldı". "Taslak kaydet" → toast "Taslak olarak kaydedildi". Drop / file choose → toast "Dosya alındı (prototip, yüklenmez)". "Barkod kuyruğu (37)" → toast "Barkod kuyruğu: 37 belge eşleşme bekliyor". "Tarama istasyonları" → toast "Tarama istasyonu: SCAN-TSH-02".
- **Statuses / pills:** none.
- **Data used:** D.doctypes[].id, .name, .repo, .obj, .fields[] (.name, .req, .list, .type), .flow; D.repos[].name; D.docs (first doc of type: .objKey, .idx); D.units (orgPath); D.flows[].name.
- **Business rules visible:** Allowed formats PDF, TIFF, JPG, DOCX, DWG; max 50 MB. Repository is determined by doc type (read-only). Index auto-fill from SAP object key. Required fields marked *. Confidentiality levels 1–4. Flow auto-start after upload if doc type has a linked flow. Barcode late archiving (barcode entered in SAP, scanned file matched by barcode). ArchiveLink link creation ARCHIV_CONNECTION_INSERT.

### repos — Depolar ve sunucular (Repositories and servers)
- **Purpose:** "İçerik sunucularının durumu ve SAP'deki içerik depoları. Depo tanımları SAP'de (OAC0) yapılır, burada izlenir ve test edilir." — Monitor content servers and content repositories (defined in OAC0) and test connections.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu · ABAP: SCMS_* / OAC0`
- **Layout:**
  1. Header action: "Tümünü test et".
  2. Server cards (one per D.servers, 3 columns): icon (green if Çevrimiçi else warn), `id`, `host` (mono), status pill; key/values: "Sürüm" = ver; "Yanıt süresi" = "<ms> ms"; "Disk" = progress bar (warn colour if disk > 70) + "%<disk>"; "Sertifika bitişi" = cert (warn style and suffix " · 21 gün" if cert = "24.12.2026"). Buttons "Bağlantıyı test et", "Sertifika" (ghost).
  3. Repository table: **Depo** ("<id> <name>") | **Sunucu** | **Belge türleri** (chips of types) | **Belge** | **Boyut** ("<gb> GB") | **Aylık büyüme** ("%<growth>") | **Güvenlik** (sec) | **Durum** (pill). Note: screens3.js adds repo ZE "Evrak ve DocHub klasörleri" (server CS-PRD-02, 48 GB, 41 200 docs, 3.4 %, "İmzalı URL · şifreli", types ZEV_IN, ZEV_OUT).
  4. Charts (2 columns):
     - `rp-g` "Depolama büyümesi ve tahmin", hint "GB · kesikli çizgi 6 aylık tahmin" — **line**; x = months12 + Ara, Oca, Şub, Mar, Nis, May; for servers [CS-PRD-01, 1324 GB, 2.7 %] and [CS-PRD-02, 1148 GB, 2.4 %]: actual[m] = round(GB·(1 − g/100)^(11−m)) for m = 0..11; forecast series "<id> tahmin" (dashed) = null…, actual[11] at m=11, then round(GB·(1 + g/100)^k) for k = 1..6.
     - `rp-e` "İşlem hataları", hint "Son 30 gün · okuma / yazma hatası" — **stacked bar**; x = 1..30; "Okuma hatası" = (i·7 mod 5) + (14 if i = 22); "Yazma hatası" = i·3 mod 3 (i = 0-based index).
- **Actions:** "Tümünü test et" → toast "Tüm depolar test edildi: 5 başarılı, 1 uyarı". "Bağlantıyı test et" → toast "Bağlantı testi başarılı: <ms> ms". "Sertifika" → toast "Sertifika ayrıntısı (STRUST)".
- **Statuses / pills:** Çevrimiçi, Uyarı, Çevrimdışı.
- **Data used:** D.servers[].id, .host, .ver, .status, .ms, .disk, .cert; D.repos[].id, .name, .server, .types, .docs, .gb, .growth, .sec, .status.
- **Business rules visible:** Repository definitions maintained in SAP OAC0 (not in the app); app monitors and tests. Disk > 70 % highlighted. Certificate expiry warning (21 days remaining shown for 24.12.2026; certificates in STRUST). Security mode per repo: "İmzalı URL" or "İmzalı URL · şifreli".

### doctypes — Belge türleri ve indeksler (Document types and index fields)
- **Purpose:** "Her belge türünün deposunu, SAP nesnesini, indeks alanlarını, saklama kuralını ve bağlı akışını buradan yönetin." — Maintain document types: repository, SAP object, index fields, retention, linked workflow.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste + nesne sayfası · Z tabloları + OAC2/OAC3`
- **Layout:**
  1. Header actions: "İndeksleri yeniden oluştur", "Yeni belge türü" (primary).
  2. Left tree: one entry per doc type: name, sub "<id> · <repo>", count right-aligned. Default selected ZFI_INV. (Includes ZEV_IN "Gelen evrak" and ZEV_OUT "Giden evrak" added in screens3.js.)
  3. KPI tiles (4): "Belge" = count, note "Depo: <repo>"; "İndeks alanı" = number of fields, note "Zorunlu: <count req>"; "İndeksi eksik" = missing, note "Oran: %<missing/count·100, 2 dec>", colour warn if missing>0 else good; "Saklama" = "<ret> yıl", note "Belge tarihinden".
  4. Tabs: `fields` "İndeks alanları" (default), `gen` "Genel", `ret` "Saklama ve imha", `flow` "Akış ve bildirim".
     - **İndeks alanları:** hint "Zorunlu alanlar yüklemede ve akışın ilk adımında kontrol edilir. Aranabilir alanlar belge gezgininde koşul olarak seçilir."; buttons "SAP'den alan öner", "Alan ekle" (primary). Table columns: # | Alan | Teknik ad | Tip | Uzunluk | Zorunlu (checkbox) | Aranabilir (checkbox) | SAP kaynağı ("—" if empty) | Değer listesi (chips or "—").
     - **Genel:** form fields (all editable except Kod): "Kod" = id (read-only); "Ad" = name; "İçerik deposu" = repo; "SAP nesne türü" = "<obj> · <objName>"; "Bağlantı tablosu" = "TOA01"; "İzin verilen biçimler" = "PDF, TIFF, JPG"; "En büyük dosya" = "50 MB"; "Sürüm tutma" = "Açık · en çok 10 sürüm".
     - **Saklama ve imha:** "Saklama süresi" select 5 yıl / 7 yıl / 10 yıl / 15 yıl / 30 yıl / 50 yıl (default = ret); "Süre başlangıcı" select Belge tarihi [d, default] / Arşivleme tarihi [a] / Sözleşme bitişi [e]; "Süre dolunca" select Onaylı imha (akış ile) [r, default] / Arşivde tut, gözden geçir [k] / Soğuk depoya taşı [m]; "Yasal dayanak" input default "Vergi Kodeksi md. 33 · muhasebe belgeleri"; checkbox (checked) "Hukuki saklama kilidi konabilir (dava, denetim): kilitli belge silinemez ve imha edilmez".
     - **Akış ve bildirim:** "Bağlı akış" select: Yok + "<flow.name> · <ver>" for each D.flows (default = doctype.flow); "Başlatma" select: Yüklenince otomatik [auto, default] / Kullanıcı başlatır [man]; "Bildirimler" chips: "Akış adımı atandığında e-posta" (active), "SLA aşımında yöneticiye" (active), "Saklama süresi dolmadan 90 gün önce" (inactive).
- **Actions:** Select doc type → re-render. Tab switch. "SAP'den alan öner" → toast "SAP nesnesi <obj> alanlarından 3 öneri". "Alan ekle" → toast "Yeni alan eklendi". "İndeksleri yeniden oluştur" → toast "İndeks yenileme işi planlandı: bu gece 01:00". "Yeni belge türü" → toast "Yeni belge türü taslağı açıldı".
- **Statuses / pills:** none.
- **Data used:** D.doctypes[].id, .name, .repo, .obj, .objName, .ret, .flow, .count, .missing, .fields[].name, .tech, .type, .len, .req, .srch, .src, .list; D.flows[].id, .name, .ver.
- **Business rules visible:** Required fields are checked at upload and in the first flow step. Searchable fields become selectable conditions in the explorer. Index field types: CHAR, DATS, CURR, CUKY, NUMC. Field may have SAP source "TABLE-FIELD" and/or fixed value list. Retention: period, start basis, action at expiry (approved destruction via workflow / keep & review / move to cold storage), legal basis, legal hold (locked docs cannot be deleted or destroyed). Version retention max 10. Notification 90 days before retention expiry. Index rebuild as nightly job 01:00. Missing ratio = missing/count·100.

### designer — Akış tasarımcısı (Workflow designer)
- **Purpose:** "Onay akışlarını adım adım tasarlayın. Bir adıma tıklayınca sağda ayarları açılır; atamalar sektör, birim ve role göre belgeden otomatik çözülür." — Visual BPM designer with step palette, SVG canvas and property panel.
- **Prototype's stated SAP counterpart:** `Özel sayfa (UI5 + SVG tuval) · ABAP akış motoru`
- **Layout:**
  1. Header actions: "Doğrula" (check icon), "Simüle et" (play icon), "Kaydet", "Yayınla" (primary).
  2. Flow toolbar card: flow select `dsFlow` (options = all D.flows as "<name> · <ver>": Gelen fatura onayı · v3, Sözleşme onayı · v2, Personel belgesi doğrulama · v1, Ödeme talimatı onayı · v1, Gelen evrak havale · v2, Giden evrak onayı · v1; default WF01); pill "Yayında" (static); chip "v3 yayında · v4 taslak" (static); chip = flow graph doc types (`D.flowGraphs[curFlow].type`, e.g. "ZFI_INV" / "ZLG_CTR, ZSD_CTR"); hint "Son değişiklik: Malika Yusupova · 21.11.2026".
  3. Three-column designer:
     - Palette card "Adımlar", hint "Tuvale sürükleyin"; step kinds (KIND: key → label): start "Başlangıç", end "Bitiş", task "Kullanıcı görevi", parallel "Paralel onay", gateway "Koşul", review "Belge inceleme", final "Nihai sürüm", esign "E-imza" (with small "Planlandı"), sap "SAP işlemi", mail "Bildirim", timer "Bekleme / zamanlayıcı", sub "Alt akış".
     - Canvas (SVG): nodes (circle for start/end, diamond for gateway with "?", 200×56 rounded rect for others; esign dashed violet; parallel has inner double border; sap teal fill; review light-blue; final green) with label + sub text (sub truncated at 34 chars) and "SLA: <n> sa" label top-right if sla. Edges: orthogonal arrows with optional label; "return" edges (4th element true) drawn red dashed on the left with label. Legend: "— akış", "- - iade", "◇ koşul", "▭ kesikli: planlanan adım". Default selected node n3.
     - Properties panel (`propsHtml`) for the selected node: header icon + kind label (+ pill "Planlandı" for esign); "Adım adı" (input = label); then by kind:
       - **task / parallel:** "Atama" select: Belgenin biriminin yöneticisi [unitmgr] / Rol + belgenin organizasyonu [role] / Belgenin sektör yöneticisi [sector] / Belirli kullanıcı [user] / Önceki adımı yapanın yöneticisi [prev] (default: role for parallel and for n2, else unitmgr); "Rol" select = all D.roles names (default R04 for n2, R05 for parallel, else R03); parallel only: "Tamamlanma kuralı" select Tümü onaylamalı [all, default] / Biri yeterli [any] / Çoğunluk [maj]; "SLA (saat)" number (default node.sla or 8); "SLA aşılınca" select Yöneticiye bildir [n, default] / Yöneticiye devret [d] / Otomatik onayla [a]; "Kararlar" chips from node.decisions (default "Onayla") + "+" chip (toast "Karar eklendi"); "Form" (read-only = node.form); checkbox (checked) "Vekâlet kuralları uygulanır".
       - **review:** "Düzenleme modu" select Değişiklik izleyerek düzenleme [track] / Yalnız öneri ve yorum [suggest] / Salt okunur inceleme [ro] (default node.mode or track); "Katılımcılar" (read-only = node.who); "Birlikte çalışma" select Aynı anda ortak düzenleme [co, default] / Sırayla (teslim al / teslim et) [seq]; "Değişiklikleri kim kabul eder" select Hukuk müşaviri (adımın sahibi) [owner, default] / Belge sahibi [author] / Tur sonunda otomatik [auto]; "SLA (saat)" (default sla or 24); "En çok tur" (default 3); checkboxes (checked) "Tur bitince ara sürüm oluştur (v0.x)", "Önceki turla otomatik karşılaştırma göster", and if node.ext: "Dış katılımcı süreli ve e-posta doğrulamalı bağlantıyla katılır".
       - **final:** "Sürüm numarası" select Ana sürüm (v1.0, v2.0 …) [major, default] / Son ara sürümü koru [keep]; checkboxes (all checked): "Açık değişiklik varsa adımı durdur", "Tüm değişiklikleri kabul et, izleri temizle", "PDF/A'ya dönüştür", "Belgeyi kilitle (değişiklik yalnız yeni akışla)", "Ara sürümleri denetim için sakla, okuyuculardan gizle", "SAP nesnesine bağla (VBAK / sözleşme kaydı)"; "Kabinete dosyala" (read-only) "Sözleşmeler / {Şirket} / {İl} / {Sözleşme} / Ana sözleşme".
       - **gateway:** "Koşul" chips "Tutar (WRBTR)" ">" "50.000.000 UZS"; table Dal | Hedef adım: Evet → Müdür + finans direktörü; Hayır → Birim müdürü onayı; hint "Koşullarda indeks alanları, belge türü, sektör, birim ve önceki kararlar kullanılabilir." (static — same content for WF02's gateway).
       - **esign:** "Sağlayıcı" select Seçilecek [""] (default) / E-IMZO (Özbekistan) / e-imza / mobil imza (Türkiye); "İmzalayanlar" read-only "Önceki adımlarda onay verenler"; "İmza biçimi" select PAdES-LT (PDF içinde) [default] / CAdES (ayrı imza dosyası); hint "Sağlayıcı bağlanana kadar bu adım atlanır ve akış geçmişine “atlandı” yazılır."
       - **sap:** "SAP işlemi" select Gelen faturayı kaydet (BAPI_INCOMINGINVOICE_CREATE) [inv, default] / FI belgesi kaydet (BAPI_ACC_DOCUMENT_POST) / SAP nesnesinin durumunu güncelle / Özel fonksiyon (Z); mapping table İndeks alanı | SAP parametresi: Şirket kodu → HEADERDATA-COMP_CODE; Satıcı → HEADERDATA-DIFF_INV; Fatura no → HEADERDATA-REF_DOC_NO; Tutar → HEADERDATA-GROSS_AMOUNT; "Hata olursa" select 3 kez yeniden dene, sonra yöneticiye görev [r, default] / Akışı durdur [s].
       - **start:** "Tetikleyici" select Belge yüklendiğinde [up, default] / Kullanıcı başlatır / SAP olayı (BOR / RAP olayı) / Zamanlanmış; "Belge türleri" chip "ZFI_INV" (static); checkbox (checked) "Kullanıcı elle de başlatabilir".
       - **end (and other kinds):** "Belge durumu" select Arşivlendi [default] / İmzalı; checkbox (checked) "Belge sahibine e-posta gönder".
       - Footer buttons: "Adımı sil" (toast "Adım silindi (prototip)"), "Uygula" (toast "Adım güncellendi").
  4. Flow graphs:
     - **WF01 "Gelen fatura onayı" (D.nodes / D.edges):** n1 start "Belge yüklendi" (ZFI_INV · otomatik) → n2 task "İndeks kontrolü" (Belge sorumlusu · belgenin birimi; SLA 8; decisions "Onayla, İade et"; form "Tüm indeks alanları düzenlenebilir") → n3 gateway "Tutar > 50 mn UZS?" (Koşul: Tutar (WRBTR)) → [Hayır] n4 task "Birim müdürü onayı" (Birim yöneticisi · belgenin birimi; SLA 16; "Onayla, Reddet, İade et"; "Salt okunur") / [Evet] n5 parallel "Müdür + finans direktörü" (Paralel · ikisi de onaylamalı; SLA 24; "Onayla, Reddet"; "Salt okunur") → n6 esign "E-imza" (Planlandı · sağlayıcı seçilecek; SLA 8) → n7 sap "SAP: faturayı kaydet" (BAPI_INCOMINGINVOICE_CREATE) → n8 end "Arşivlendi" (Belge durumu: Arşivlendi). Return edge n4 → n2 labelled "İade".
     - **WF02 "Sözleşme onayı" (D.flowGraphs.WF02, type "ZLG_CTR, ZSD_CTR"):** s1 start "Sözleşme taslağı yüklendi" (ZLG_CTR · kabinetten veya SAP'den) → s2 review "Hukuk incelemesi" (Online düzenleme · değişiklik izleme; SLA 24; mode track; who "Hukuk müşaviri (belgenin sektörü)") → s3 review "Karşı taraf görüşü" (Süreli bağlantı · yorum ve öneri; SLA 72; mode suggest; who "Dış taraf (e-posta doğrulamalı)"; ext) → s4 gateway "Açık değişiklik var mı?" (Kabul bekleyen değişiklik sayısı > 0) → [Hayır] s5 parallel "Hukuk müdürü + finans onayı" (Paralel · ikisi de onaylamalı; SLA 24; "Onayla, Reddet"; "Salt okunur") → s6 esign "E-imza" (Planlandı · iki taraf imzalar; SLA 48) → s7 final "Nihai sürüm" (v1.0 · kilitli · PDF/A) → s8 end "Kabinete dosyalandı" (Sözleşmeler / … / Ana sözleşme). Return edges: s4 → s2 "Evet: yeni tur"; s5 → s2 "Reddet: revizyon".
- **Actions:**
  - Click / Enter / Space on node → select, re-render props.
  - Palette item click → toast "Adımı tuvale sürükleyip bırakın, sonra okla bağlayın".
  - Flow select change: if no graph (WF03, WF04, WF05, WF06) → revert + toast "Prototipte “Gelen fatura onayı” ve “Sözleşme onayı” çizildi"; else load graph, select its 2nd node.
  - "Doğrula" → toast "Doğrulama: 0 hata, 1 uyarı (E-imza adımının sağlayıcısı seçilmedi)".
  - "Simüle et" → toast "Simülasyon: 120 mn UZS tutarlı örnek fatura" (WF01) or "Simülasyon: açık değişiklik yok, onay yolu" (WF02); animates highlighting path every 650 ms: WF01 n1,n2,n3,n5,n6,n7,n8; WF02 s1..s8; at end toast "Simülasyon tamamlandı: 7 adım, tahmini süre 41 sa" (WF01) / "Simülasyon tamamlandı: belge v1.0 olarak kilitlendi" (WF02).
  - "Kaydet" → toast "Taslak kaydedildi: v4". "Yayınla" → toast "v4 yayınlandı. Açık örnekler v3 ile devam eder."
- **Statuses / pills:** Yayında, Planlandı.
- **Data used:** D.flows[].id, .name, .ver; D.nodes[] (.id, .kind, .x, .y, .label, .sub, .sla, .decisions, .form, .mode, .who, .ext); D.edges[] ([from, to, label?, isReturn?, offset?]); D.flowGraphs[flowId] (.nodes, .edges, .type); D.roles[].id, .name.
- **Business rules visible:** Flow versioning — publishing new version vN; running instances continue on the version they started with. Assignment resolution from document org (unit manager, role + document org, sector manager, specific user, previous actor's manager). Parallel completion rule (all / any / majority). Per-step SLA in hours and escalation (notify manager / delegate to manager / auto-approve). Substitution (vekâlet) rules apply to tasks. Gateway conditions may use index fields, doc type, sector, unit, previous decisions; WF01 threshold Tutar (WRBTR) > 50.000.000 UZS. E-sign step skipped and logged as "atlandı" until provider connected. SAP step maps index fields to BAPI parameters; on error retry 3× then task to manager. Review step creates interim version v0.x per round; max rounds 3. Final step: stop if open changes, accept all and clear tracking, convert PDF/A, lock, keep interim versions for audit hidden from readers, link to SAP object, file to cabinet path. Start triggers: upload, manual, SAP event (BOR/RAP), scheduled.

### flows — Akış izleme (Workflow monitor)
- **Purpose:** "Yayındaki akışlar, açık örnekler ve gecikmeler. Gecikmiş bir adımı hatırlatabilir ya da başka kişiye devredebilirsiniz." — Monitor published flows, open instances and delays; remind or delegate.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu + ECharts`
- **Layout:**
  1. Header action: "Gecikenlere hatırlat".
  2. KPIs (4, static): "Açık akış" 137 (note "Bugün başlatılan: 41"); "Ortalama süre" "19,6 sa" (note "Gelen fatura onayı"); "SLA uyumu" "%92,4" (note "Hedef: %95", warn); "Gecikmiş adım" 23 (note "En çok: Hukuk incelemesi", bad).
  3. Charts:
     - `fl-b` "Darboğaz: adımda bekleyen", hint "Açık örnek sayısı · renk SLA durumuna göre" — **horizontal stacked bar**; y = İK doğrulaması, Hukuk incelemesi, Müdür + finans direktörü, Birim müdürü onayı, İndeks kontrolü; Zamanında [18,9,21,38,22], Riskte [2,4,6,5,1], Gecikmiş [0,9,7,6,1].
     - `fl-t` "Başlatılan ve tamamlanan", hint "Son 30 gün · günlük" — **line** x 1..30; Başlatılan[i] = (i mod 7 > 4) ? 6 + i mod 3 : 38 + (i·7) mod 15 (area); Tamamlanan[i] = (i mod 7 > 4) ? 4 + i mod 2 : 35 + (i·5) mod 14 (i 0-based; weekend = low).
  4. Table "Akış tanımları" (button "Yeni akış" → designer): **Akış** (name; sub "<id> · <type>") | **Sürüm** | **Durum** (pill) | **Açık** (running) | **Ort. süre** ("<avgH,1> sa" or "—" if 0) | **SLA** ("%<sla,1>" or "—" if 0) | button "Tasarımcıda aç" (→ designer).
  5. Table "Açık örnekler" (button "Devret"): **Örnek** (id) | **Akış / belge** (flow name; sub doc id) | **Bekleyen adım** (step) | **Atanan** (user name) | **Bekleme** ("<age,1> sa") | **SLA** (pill "Tamamlandı" if status Tamamlandı else sla value). Row click → doc-<no>.
- **Actions:** "Gecikenlere hatırlat" → toast "Gecikmiş 23 adım için hatırlatma gönderildi". "Devret" → toast "Seçili adımlar devredildi". "Yeni akış"/"Tasarımcıda aç" → designer. Instance row → document.
- **Statuses / pills:** Yayında, Taslak (flow status); Zamanında, Riskte, Gecikmiş, Tamamlandı.
- **Data used:** D.flows[].id, .name, .type, .ver, .status, .running, .avgH, .sla; D.instances[].id, .flow, .doc, .step, .who, .age, .sla, .status; D.docs .id/.no; D.users .name.
- **Business rules visible:** Instance SLA status derived from age in hours: age > 24 → "Gecikmiş"; age > 18 → "Riskte"; else "Zamanında" (data.js). Instance status "Tamamlandı" for every 7th instance (k mod 7 = 6), else "Devam ediyor". SLA target 95 %.

### org — Organizasyon (Organization)
- **Purpose:** "Şirket, sektör ve birim yapısı. Roller bu yapıya göre kapsamlanır: “kendi birimi”, “kendi sektörü” ya da “tümü”." — Company › sector › unit hierarchy used to scope roles.
- **Prototype's stated SAP counterpart:** `Fiori Elements ağaç tablo · ZDH_ORG`
- **Layout:**
  1. Header actions: "SAP OM'den eşitle", "Birim ekle" (primary).
  2. Assumption: "Organizasyon SAP İK organizasyon yönetiminden (PA/OM) gece eşitlenir; SAP İK kullanılmıyorsa bu ekrandan elle yönetilir."
  3. Left tree: company "Namuna Holding" (count = all users); per sector (level 1) with user count of its units; per unit (level 2) with user count. Default selected "EN" (Enerji).
  4. Detail card: H2 = name (company name / sector name / orgPath for unit); button "Düzenle". Key/values:
     - Company: Tür = Şirket; Şirket kodu = 1000; Sektör = number of sectors; Birim = number of units.
     - Sector: Tür = Sektör; Şirket kodu = sector.code; Sektör yöneticisi = user(head).name; Birim = number of units; Üst düzey = company name.
     - Unit: Tür = Birim; Masraf yeri = unit.cc; Birim yöneticisi = user(mgr).name; Üst düzey = sector name.
  5. Card "Kullanıcılar" (button "Kullanıcı ekle"): table **Kullanıcı** (name; sub SAP user) | **Unvan** | **Birim** (orgPath) | **Roller** (chips of role names) | **Durum** (pill). Users filtered to selected node (all / units of sector / unit). Row click → users.
  6. Card "Bu düzeye bağlı kurallar": hint "Bu düzeyde tanımlı kurallar alt birimlere de geçer."; chips "Gelen fatura · 50 mn UZS üstü finans onayı" (active), "Personel özlük · yalnız İK birimleri" (active), "İndirmede filigran zorunlu".
- **Actions:** Tree click → select node. "SAP OM'den eşitle" → toast "SAP organizasyon yönetiminden eşitlendi: 2 değişiklik". "Birim ekle" → toast "Yeni birim taslağı". "Düzenle" → toast "Düzenleme açıldı". "Kullanıcı ekle" → toast "Kullanıcı ekleme penceresi".
- **Statuses / pills:** Aktif, Kilitli.
- **Data used:** D.company (.name, .code); D.sectors (.id, .name, .code, .head); D.units (.id, .sector, .name, .cc, .mgr); D.users (.unit, .name, .sap, .title, .roles, .status); D.roles (.id, .name).
- **Business rules visible:** Role scopes: Kendi birimi / Kendi sektörü / Belirli birimler / Tümü. Org synced nightly from SAP HR PA/OM, or maintained manually. Rules defined at a level are inherited by sub-units.

### roles — Roller ve izinler (Roles and permissions)
- **Purpose:** "Rol, belge türü başına hangi eylemlere izin verildiğini tanımlar. Kişiye rol atanırken kapsam (sektör, birim) belirlenir; ikisi birlikte etkin yetkiyi verir." — Role = allowed actions per doc type; scope given at assignment; both together form effective authority.
- **Prototype's stated SAP counterpart:** `Fiori Elements nesne sayfası · ZCL_DH_AUTH + CDS erişim kontrolü (DCL)`
- **Layout:**
  1. Header actions: "Yetki analizi" (→ effective), "Yeni rol" (primary).
  2. Left list of roles (name + users count); default R04. Includes R10 "Evrak kayıt memuru" (added in screens3.js).
  3. Header card: H2 role name, chip role id, button "Kaydet" (primary); hint "<desc> · <users> kullanıcı".
  4. Tabs: `docs` "Belge izinleri" (default), `cab` "Kabinet ve evrak", `share` "Paylaşım", `fields` "Alan kısıtları", `app` "Uygulama izinleri", `users` "Atanan kullanıcılar".
     - **Belge izinleri:** hint "Kapsam, rol kullanıcıya atanırken seçilir (kendi birimi, kendi sektörü, belirli birimler, tümü). Burada rolün izin verdiği eylemler tanımlanır."; button "Kopyala". Matrix: rows = all doc types (name + id), columns = D.actions: Görüntüle, İndir, Yükle, İndeks düzenle, Sil, Yazdır, Paylaş, Akış başlat, İmzala; checkbox checked if hasPerm(role, type, action).
     - **Kabinet ve evrak:** hint "Kabinet izni klasör ağacında aşağı doğru devralınır. Klasörde ayrıca kişi veya birim eklenebilir, devralma kesilebilir." Matrix rows: Sözleşmeler, Personel dosyaları, Projeler, Gelen-giden evrak; columns V Görüntüle, C Klasör oluştur, U Belge ekle, A Yetki yönet, X Sil. Cabinet permission string cp = admin → "VCUAX"; R03 → "VCU"; R04 or R10 → "VCU"; R07 or R06 → "V"; else "". Checked if letter in cp, except row "Personel dosyaları" is unchecked unless role is sensitive or admin. Section "Gelen-giden evrak işlemleri" checkboxes: I "Gelen evrak kaydet", O "Giden evrak kaydet", H "Havale et", G "Gizli evrakı görür", X "Evrak kaydını iptal et", A "Tüm birimlerin evrakını görür"; checked per ep map: R01 "IOHGXA", R02 "A", R03 "HG", R10 "IOH", R07 "A", others "".
     - **Paylaşım:** level lvl = admin → 3; R03 or R05 → 2; R04, R10 or R08 → 1; else 0. Checkboxes: "Kurum içi kişiyle paylaşabilir" (lvl ≥ 1), "Dış e-posta adresine gönderebilir" (≥ 2), "Süreli bağlantı oluşturabilir" (≥ 1), "Parolasız bağlantı oluşturabilir" (≥ 3), "İndirme izni verebilir" (≥ 2), "Klasör paylaşabilir" (≥ 2), "Başkalarının paylaşımını iptal edebilir" (≥ 3). Selects "En uzun bağlantı süresi": 24 saat [1] / 7 gün [7] / 30 gün [30] (default 30 if lvl ≥ 3 else 7); "Dışarı paylaşılabilen en yüksek gizlilik": Genel [1] / Kuruma özel [2] / Gizli [3] (default 2 if lvl ≥ 3 else 1).
     - **Alan kısıtları:** table Belge türü | Alan | Kural | Bu rolde: Personel özlük belgesi / Brüt ücret / Gizle / (sensitive ? "Görünür" : "Gizli"); Personel özlük belgesi / Personel no / Maskele (son 4 hane) / (sensitive ? "Görünür" : "Maskeli"); Gelen fatura / Tutar / Salt okunur / (role has "E" on ZFI_INV ? "Düzenlenebilir" : "Salt okunur"); Hukuki sözleşme / Karşı taraf / Salt okunur / Salt okunur. Pill colour bad when "Gizli", good otherwise. Button "Alan kuralı ekle".
     - **Uygulama izinleri:** checkboxes: "Belge türü ve indeks yönetimi" (admin), "Depo ve sunucu yönetimi" (admin), "Akış tasarlama ve yayınlama" (designer or R01), "Rol ve yetki yönetimi" (R01), "Organizasyon yönetimi" (R01), "Denetim günlüğünü görme" (audit or R01), "Rapor oluşturma" (admin or audit), "Toplu indirme" (admin or audit), "Saklama kilidi koyma" (R01 or R02).
     - **Atanan kullanıcılar:** table Kullanıcı (name; sub orgPath) | Kapsam (chip = scope from the user's role assignment) | Geçerlilik ("01.01.2026 – 31.12.2027" static).
  5. Legend row: action codes "V Görüntüle", "D İndir", "U Yükle", "E İndeks düzenle", "X Sil", "P Yazdır", "S Paylaş", "F Akış başlat", "G İmzala".
- **Actions:** Role click; tab click; "Kaydet" → toast "Rol kaydedildi, değişiklik denetim günlüğüne yazıldı"; "Kopyala" → "Rol kopyalandı"; "Alan kuralı ekle" → "Alan kuralı eklendi"; "Yeni rol" → "Yeni rol taslağı".
- **Statuses / pills:** Görünür / Gizli / Maskeli / Düzenlenebilir / Salt okunur (as coloured pills).
- **Data used:** D.roles[].id, .name, .desc, .users, .perms ({docTypeId or "*": action letters}), .admin, .audit, .sensitive, .designer; D.actions [[code, label]]; D.doctypes[].id, .name; D.users[].roles [[roleId, scope]], .name, .unit.
- **Business rules visible:** `hasPerm(role, type, a)` = (role.perms["*"] || role.perms[type] || "") contains a. Effective permission = role actions × assignment scope. Cabinet permissions inherited down the folder tree; per-folder additions and inheritance break possible. Field restrictions: hide, mask (last 4 digits), read-only. Role changes logged in audit.

### users — Kullanıcılar (Users)
- **Purpose:** "Kullanıcılar SAP kullanıcılarıdır. Burada rollerini kapsamıyla atar, vekâlet ve geçici yetki verirsiniz." — Users are SAP users; assign roles with scope, substitutes and temporary authority.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu + nesne sayfası`
- **Layout:**
  1. Header actions: "SAP'den eşitle", "Kullanıcı ekle" (primary).
  2. Filter bar: "Ad veya SAP kullanıcısı" (input, placeholder "Ara"); "Sektör" (Tümü + sectors); "Rol" (Tümü + role names); "Durum" (Tümü / Aktif / Kilitli); button "Ara" (filters are not applied in prototype).
  3. Users table: **Kullanıcı** (name; sub SAP user) | **Sektör / birim** | **Roller** (chips) | **Dil** (lang upper-case) | **Durum** (pill). Selected row highlighted (default U02).
  4. Right side:
     - Profile card: avatar initials, name, title, status pill; key/values "SAP kullanıcısı", "Organizasyon" (orgPath), "Son giriş" (last), "Dil".
     - Card "Rol atamaları" (button "Rol ata"): table Rol | Kapsam (select Kendi birimi / Kendi sektörü / Belirli birimler / Tümü, default = assigned scope) | Geçerlilik ("01.01.2026 – 31.12.2027") | remove button (x).
     - Card "Vekâlet": hint "İzindeyken görevleriniz vekile gider. Vekil sizin belge yetkilerinizi kullanmaz, yalnız akış görevlerini alır."; "Vekil" select (all users; default U03 Murat Aydın); "Tarih aralığı" (default "10.12.2026 – 14.12.2026").
     - Buttons "Etkin yetkilerini gör" (→ effective), "Kilitle" (bad).
- **Actions:** Row click → select user and set `DH.effUser` (used by effective). "SAP'den eşitle" → toast "SAP kullanıcıları eşitlendi: 3 yeni". "Kullanıcı ekle" → "Kullanıcı ekleme penceresi". "Ara" → "Filtre uygulandı". "Rol ata" → "Rol atama penceresi". Remove (x) → "Rol ataması kaldırıldı". "Kilitle" → "Kullanıcı kilitlendi".
- **Statuses / pills:** Aktif, Kilitli.
- **Data used:** D.users[].id, .name, .sap, .unit, .title, .roles, .status, .last, .lang; D.roles[].id, .name; D.sectors.
- **Business rules visible:** Role assignment = role + scope + validity period. Substitute receives only workflow tasks, not the delegator's document permissions. Users synced from SAP.

### effective — Yetki analizi (Effective authorization analysis)
- **Purpose:** "Bir kullanıcının hangi belge türünde ne yapabildiğini ve bu yetkinin hangi rolden, hangi kapsamla geldiğini gösterir. Hücreye tıklayın." — Explain effective permissions per doc type/action and their source roles/scopes.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ZCL_DH_AUTH=>EXPLAIN`
- **Layout:**
  1. Filter card: "Kullanıcı" select ("<name> · <sap>", default `DH.effUser` or U02); "Organizasyon" (read-only orgPath); "Belge ile test et" (input placeholder "Örn. DOC-2026-004756"); button "Test et"; result area.
  2. Matrix: rows = doc types; columns = the 9 actions + "Kapsam". Cell button shows "✓" (permitted by ≥ 1 role), "–" (none), or "✕" (user locked and some role would permit). Kapsam column = chips of distinct scopes of the granting roles, translated: Kendi birimi → user's orgPath; Kendi sektörü → user's sector name; Tümü → "Tüm şirket"; else "Belirli birimler"; "—" if none.
  3. Right: explanation card for the clicked cell (title "<type name> · <action label>"): if locked → "Reddedildi · Kullanıcı kilitli. Kilit tüm rollerin önüne geçer."; if sources → "İzinli" + list "<role name> · Kapsam: <scope text>"; else "İzin yok · Kullanıcının hiçbir rolü bu eylemi vermiyor." Default text "Ayrıntı için tablodaki bir hücreye tıklayın."
  4. Card "Değerlendirme sırası" (ordered): 1 "Kullanıcı kilitli mi?" 2 "Belgede hukuki saklama kilidi var mı? (silme ve imha engellenir)" 3 "Rollerin bu belge türü ve eylem için izni var mı?" 4 "Belgenin sektör ve birimi rol kapsamında mı?" 5 "Belgenin gizlilik seviyesi kullanıcının seviyesini aşıyor mu?" 6 "Belgeye özel erişim verilmiş mi?" 7 "Alan kısıtları uygulanır (gizle, maskele, salt okunur)."
- **Actions:** User change → re-render, clear cell. Cell click → explanation. "Test et": value (default "DOC-2026-004756") → strip "DOC-2026-00" and look up by no; not found → "Belge bulunamadı."; else ok = user not locked AND some role assignment with hasPerm(role, doc.type, "V") AND scope match: "Tümü" → true; "Kendi sektörü" → doc unit's sector = user unit's sector; "Kendi birimi" → doc.unit = user.unit; "Belirli birimler" → false (not modelled). Shows green "Görebilir" or red "Göremez" · "<doc id> · <title>" · <doc orgPath>.
- **Statuses / pills:** İzinli / İzin yok / Reddedildi; Görebilir / Göremez.
- **Data used:** D.users (.id, .name, .sap, .unit, .status, .roles); D.roles (.id, .name, .perms); D.doctypes (.id, .name); D.actions; D.docs (.no, .id, .title, .type, .unit); D.units/D.sectors.
- **Business rules visible:** Evaluation order above (lock → legal hold → role permission → org scope → confidentiality level → document-specific access → field restrictions). Lock overrides all roles.

### integ — Entegrasyonlar (Integrations)
- **Purpose:** "SAP ve dış sistemlerle bağlantılar. Planlanan entegrasyonlar için ekranlar ve akış adımları hazır; sağlayıcı seçilince bağlanacak." — Integration status overview.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste · ZDH_INT_CFG`
- **Layout:**
  1. Integration cards (3 columns), each: icon, name, status pill, description, buttons ("Test et" or for planned "Hazırlık durumu", plus "Yapılandır"):
     | Name | Status | Description |
     |---|---|---|
     | SAP ArchiveLink | Bağlı | Belge ile SAP nesnesi arasındaki bağlantı (TOA01–TOA03). Yükleme ve okuma ArchiveLink üzerinden. |
     | SAP Content Server (HTTP) | Bağlı | 3 sunucu, 6 depo. İmzalı ve süreli adreslerle okuma. |
     | SAP İK organizasyonu | Bağlı | Sektör, birim ve yönetici bilgisi her gece eşitlenir. |
     | Kurumsal oturum (SSO) | Bağlı | SAP oturumu ile giriş; Fiori Launchpad üzerinden. |
     | E-posta bildirimleri | Bağlı | Görev atama, SLA aşımı ve saklama uyarıları (SAPconnect). |
     | E-imza | Planlandı | E-IMZO (Özbekistan) veya Türkiye e-imza / mobil imza. PAdES uzun süreli imza. |
     | OCR ve otomatik indeksleme | Planlandı | Taranan belgeden fatura no, tarih, tutar gibi alanları okuyup öneri olarak doldurur. |
     | Dış sistem API'si | Bağlı | Diğer uygulamalar için OData / REST: belge yükle, ara, oku. |
     | Tarama istasyonları | Bağlı | 2 istasyon · barkodlu toplu tarama ve geç arşivleme. |
  2. Table "Son entegrasyon çağrıları": **Zaman** | **Entegrasyon** | **İşlem** | **Süre** ("<ms> ms") | **Sonuç** (pill). Rows: 09:31:12 SAP Content Server (HTTP) "get · Z1" 38 Başarılı; 09:30:58 SAP ArchiveLink ARCHIV_CONNECTION_INSERT 112 Başarılı; 09:29:40 E-posta bildirimleri "Görev atandı · MAYDIN" 210 Başarılı; 09:12:05 SAP Content Server (HTTP) "create · Z4" 5.012 Hata; 08:55:31 Dış sistem API'si "POST /documents" 640 Başarılı; 02:00:00 SAP İK organizasyonu "Gece eşitleme · 2 değişiklik" 18.200 Başarılı.
- **Actions:** "Test et" → toast "Bağlantı testi başarılı"; "Hazırlık durumu" → "Sağlayıcı seçimi bekleniyor"; "Yapılandır" → "Yapılandırma sayfası".
- **Statuses / pills:** Bağlı, Planlandı, Başarılı, Hata.
- **Data used:** none (static lists).
- **Business rules visible:** Integration call log with duration and result. HR org nightly sync at 02:00. External API = OData/REST (upload, search, read).

### audit — Denetim günlüğü (Audit log)
- **Purpose:** "Kim, hangi belgeye, ne zaman, hangi kanaldan erişti. Kayıtlar değiştirilemez ve 10 yıl saklanır." — Immutable access log kept 10 years.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu · ZDH_AUDIT (yalnız ekleme)`
- **Layout:**
  1. Header action: "Excel".
  2. Filter bar: "Kişi" (Tümü + user names); "İşlem" (Tümü, Görüntüledi [V], İndirdi [D], Yükledi [U], İndeks değiştirdi [E], Erişim reddedildi [!], Rol atadı [R]); "Kanal" (Tümü, Fiori, SAP GUI (OAOR), API); "Tarih" (default "03.12.2026"); "Belge no" (placeholder "DOC-…"); button "Ara".
  3. Chart `au-c` "Saat bazında işlem", hint "Bugün · işlem türüne göre", size "s" — **stacked bar**; x = 07:00..19:00; series Görüntüledi s(320,7), İndirdi s(80,5), Yükledi s(60,3), Erişim reddedildi s(4,2) (red); s(b,a)[i] = round(b·max(0.1, sin((i+0.5)/4)) + (i·a) mod 9).
  4. Table: **Zaman** | **Kişi** | **İşlem** (pill "Erişim reddedildi" for code "!" else ev) | **Hedef** | **Kanal** | **IP**. Empty: "Kayıt yok."
- **Actions:** Filter on "Ara" and change of Kişi/İşlem/Kanal: user equals; code equals; channel equals; target contains Belge no text (date field not applied). "Excel" → toast "Excel dosyası hazırlandı".
- **Statuses / pills:** Erişim reddedildi.
- **Data used:** D.audit[].time, .user, .ev, .code, .target, .ip, .ch; D.users[].id, .name.
- **Business rules visible:** Audit log append-only, unchangeable, retained 10 years. Event codes V, D, U, E, F (Onayladı), P (Yazdırdı), ! (Erişim reddedildi), R (Rol atadı). Channels Fiori, SAP GUI (OAOR), API.

### config — Ayarlar (Settings)
- **Purpose:** "Uygulama genelindeki parametreler. Değişiklikler denetim günlüğüne yazılır." — Global application parameters (changes audited).
- **Prototype's stated SAP counterpart:** `Fiori Elements nesne sayfası · ZDH_CONFIG`
- **Layout:** Header action "Kaydet" (primary). Four group cards:
  1. "Dil ve bölge": "Varsayılan dil" select O'zbekcha [uz, default] / Русский / Türkçe / English; "Saat dilimi" = "Asia/Tashkent (UTC+5)"; "Tarih biçimi" = "GG.AA.YYYY" (help "Kullanıcı dili ayarı önceliklidir"); "Varsayılan para birimi" = "UZS"; "Desteklenen diller" chips Türkçe, English, Русский, O'zbekcha (Z1) (help "Özbekçe için SAP'de müşteri dili tanımlanır (Basis). SAP standart metinleri İngilizce görünür.").
  2. "Yükleme": "En büyük dosya" = "50 MB"; "İzin verilen biçimler" = "PDF, TIFF, JPG, PNG, DOCX, XLSX, DWG"; checkbox "Yüklemede virüs taraması (SAP VSI)" (on); checkbox "PDF/A'ya dönüştür (uzun süreli saklama)" (off).
  3. "Güvenlik": "Paylaşım bağlantısı süresi" = "7 gün"; "Oturum zaman aşımı" = "30 dk"; checkbox "İndirilen ve yazdırılan belgeye filigran ekle (kişi, tarih)" (on); checkbox "Toplu indirmede yönetici onayı iste (100 belge üstü)" (on).
  4. "Numaralandırma ve saklama": "Belge numarası biçimi" = "DOC-{YYYY}-{NNNNNN}"; "Varsayılan saklama süresi" = "10 yıl"; checkbox "İmha öncesi onay akışı zorunlu" (on); checkbox "Silinen belgeyi 30 gün çöp kutusunda tut" (on).
- **Actions:** "Kaydet" → toast "Ayarlar kaydedildi".
- **Statuses / pills:** none.
- **Data used:** none.
- **Business rules visible:** Document number format DOC-{YYYY}-{NNNNNN} (e.g. DOC-2026-004756). Default retention 10 years. Destruction requires approval flow. Deleted docs kept 30 days in trash. Watermark on download/print. Bulk download > 100 docs needs manager approval. Session timeout 30 min; share link default 7 days. Virus scan via SAP VSI. Uzbek = customer language Z1 in SAP. Timezone Asia/Tashkent; currency UZS.

### cabinets — Kabinetler (Cabinets / folder tree)
- **Purpose:** "Belgeleri şablonla kurulan klasör yapısında yönetin. SAP'den gelen belgeler, indeks kuralına göre ilgili klasörde otomatik görünür; DocHub'a doğrudan da belge eklenebilir." — Template-based folder (cabinet) structure; SAP documents appear automatically in matching folders; direct upload also possible.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ZDH_FOLDER + ZDH_FOLDER_DOC`
- **Layout:**
  1. Header actions: "Şablonlar" (→ cabtpl), "Yeni kabinet" (primary).
  2. Left (320px) card: search input "Klasörde ara"; tree of D.cabinets: each node button with expand toggle (▾/▸ if it has children), icon (cabinet at depth 0, folder otherwise), name, document count (recursive count of docs in node and all descendants). Initially expanded: "Sözleşmeler" › "Namuna Enerji (2000)" › "Toshkent"; selected: "SZL-2026-0141 · Toshkent Energo Servis".
  3. Detail card: breadcrumb (each ancestor clickable); H2 node name; chip node `level`; chip "Şablon: <meta.Şablon of root cabinet>". Toolbar: "Buraya yükle" (primary → upload), "Alt klasör", "Paylaş", "Takip et", "İndir", "Taşı" (ghost). Key/values of node.meta (e.g. contract: Sözleşme no, Karşı taraf, Başlangıç, Bitiş, Tutar "<fmt> UZS", Sorumlu birim (orgPath)). If node level = "Sözleşme": blue box "Otomatik bağlantı kuralı · İndeksinde bu sözleşme numarası olan SAP belgeleri (fatura, sipariş eki) bu klasörde de listelenir. Belge tek kopyadır, iki yerde görünür."
  4. Sub-folder cards (grid3) for children: folder icon, name, "<level> · <count> belge"; click → select.
  5. Card "Belgeler (<n>)" hint "Alt klasörler dahil": table **Belge** (title; sub id) | **Tür** (doc type name) | **Klasör** (last segment of the doc's cabinet path) | **Kaynak** (chip "SAP · <obj>" if type ZFI_INV, else accent chip "DocHub") | **Tarih** | **Durum** (pill). Row click → doc-<no>. Empty: "Bu klasörde belge yok. “Buraya yükle” ile ekleyin ya da dosyaları sürükleyin."
  6. Card "Klasör yetkileri": checkbox "Üst klasörden devral" (checked), button "Ekle". Table **Kim** | **Tür** | **İzinler** (chips) | **Kaynak**: "Hukuk (EN-HK, TX-HK)" / Birim / "Görüntüle, Klasör oluştur, Belge ekle, Yetki yönet" / "Kabinetten devralındı"; "Birim yöneticisi" / Rol / "Görüntüle, Belge ekle" / "Kabinetten devralındı"; "Sözleşmenin sorumlu birimi" / Dinamik / "Görüntüle, Belge ekle" / ("Bu klasörde tanımlı" if contract level else "Şablondan"); "Denetçi" / Rol / "Görüntüle" / "Kabinetten devralındı".
- **Actions:** Tree node click → select (expands it and all ancestors); click on toggle arrow → expand/collapse only. Breadcrumb / sub-folder click → select. "Klasörde ara" + Enter → global search in explorer with that text. "Paylaş" → Paylaş modal (DH.shareModal with title = folder name, folder: true). "Alt klasör" → toast "Yeni alt klasör (şablon düzeyine göre)". "Takip et" → "Bu klasörü takip ediyorsunuz: yeni belge ve değişiklikler e-posta ile gelir". "İndir" → "Klasör ZIP olarak hazırlanıyor". "Taşı" → "Klasör taşındı". "Ekle" → "Yetki ekleme penceresi". "Yeni kabinet" → "Yeni kabinet: şablon seçin".
- **Statuses / pills:** document statuses.
- **Data used:** D.cabinets (tree nodes: .id, .name, .level, .meta, .kids, .docs [doc ids]); D.docs (.id, .no, .title, .type, .obj, .date, .status); D.doctypes (.name).
- **Business rules visible:**
  - Cabinet tree levels follow the template (e.g. Kabinet › Şirket › İl › Sözleşme › Alt klasör; Kabinet › Sektör › Birim › Personel › Alt klasör; Kabinet › Proje › Faz › Alt klasör; Gelen-giden evrak: Kabinet › Yıl › Ay).
  - A document is stored once but may appear in multiple folders (auto-link rule by index value e.g. contract number).
  - Document count in tree is recursive.
  - Folder ACL types: Birim, Rol, Dinamik (responsible unit of the contract); inheritance from parent folder can be switched off.
  - "Kaynak" column: SAP-originated (ArchiveLink) vs uploaded directly in DocHub.

### cabtpl — Kabinet şablonları (Cabinet templates)
- **Purpose:** "Klasör yapısını sıfırdan kurun: düzeyleri, her düzeyin klasör adı kalıbını, üst verisini, izin verilen belge türlerini ve otomatik alt klasörleri tanımlayın. Düzey sayısı sınırsızdır." — Define folder structure templates: levels, naming pattern, metadata, allowed doc types, auto sub-folders; unlimited levels.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ZDH_CAB_TPL / ZDH_CAB_LVL`
- **Layout:**
  1. Header actions: "Kopyala", "Doğrula", "Yayınla" (primary).
  2. Left list of templates (name + folder count) and button "Yeni şablon". Default K1, selected level index 2 (clamped to last level).
  3. Template card: H2 name, chip "<folders> klasör", hint = desc; level chain: cards "Düzey <n>" / level name / pattern (mono), separated by "›"; button "Düzey ekle".
  4. Level editor card "Düzey <n>: <name>": "Düzey adı" (input); "Klasör adı kalıbı" (input mono; help "Süslü parantez içinde üst veri alanları"); "Üst veri alanları" chips (level.meta) + "+"; "Klasör nasıl açılır" select Elle [man] / SAP'de kayıt oluşunca otomatik [sap] / İkisi de [both] (default sap if `src` contains "SAP", else man); "Veri kaynağı" (read-only = level.src); if level has `auto`: "Otomatik oluşturulan alt klasörler" chips (each with allowed doc types from template.subTypes in mono) + "+" chip, help "Bu düzeyde klasör açılınca alt klasörler de açılır. Parantezdeki belge türleri o klasöre yüklenebilir."; checkboxes: "Yetkiler üst düzeyden devralınır" (= level.inherit), "Bu düzeyin sorumlu birimine otomatik yetki ver (dinamik yetki)" (checked when level name = Sözleşme), "İndeksi eşleşen SAP belgelerini bu klasörde göster (ör. Sözleşme no)" (checked when level name = Sözleşme).
  5. Preview card "Önizleme" hint "Örnek değerlerle oluşacak yapı": tree with template name, one row per level using sample values (Şirket "Namuna Enerji (2000)", İl "Toshkent", Sözleşme "SZL-2026-0141 · Toshkent Energo Servis", Sektör "İnşaat", Birim "İnsan kaynakları", Personel "00003156 · Akmal Qodirov", Proje "IN-2026-TSH-07 · Yunusobod Residence", Faz "Faz 2 · Kaba inşaat", Müşteri "200245 · Buxoro Invest", Yıl "2026"), then the last level's auto sub-folders.
- **Actions:** Template click → select (level reset to 0). Level card click → select level. Toasts: "Düzey ekle" → "Yeni düzey eklendi"; meta "+" → "Alan eklendi"; auto "+" → "Alt klasör eklendi"; "Yeni şablon" → "Boş şablon oluşturuldu"; "Kopyala" → "Şablon kopyalandı"; "Doğrula" → "Doğrulama: sorun yok"; "Yayınla" → "Şablon yayınlandı. Mevcut klasörler korunur, yeni klasörler yeni kurala göre açılır."
- **Statuses / pills:** none.
- **Data used:** D.cabTemplates[].id, .name, .desc, .cabinets, .folders, .levels[] (.name, .pattern, .meta[], .src, .types[], .inherit, .auto[]), .subTypes {subfolder: [docTypeIds]}.
- **Business rules visible:** Folder name pattern uses {metadata} placeholders. Folders created manually, automatically when an SAP record is created, or both. Auto sub-folders created with their parent; each sub-folder restricts uploadable doc types. Permissions inherit from upper level (configurable); dynamic permission for the responsible unit; SAP documents whose index matches (e.g. contract no) are shown in the folder. Publishing a template keeps existing folders; new folders follow the new rule.

### evrak — Gelen-giden evrak (Incoming/outgoing correspondence registry)
- **Purpose:** "Kurumlara gelen ve giden resmî yazışmaları kaydedin, numara verin, birime havale edin, cevap süresini izleyin ve ilgili kabinete dosyalayın." — Register incoming/outgoing official correspondence, number it, route (havale) to unit, track reply deadline, file to cabinet.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ZDH_REG + akış WF05/WF06`
- **Layout:**
  1. Header actions: "Barkod etiketi" (scan icon), "Giden evrak", "Gelen evrak kaydet" (primary).
  2. KPIs (static): "Bugün gelen" 18 (Dün: 23); "Cevap bekleyen" 42 (Bu hafta dolan: 11, warn); "Süresi geçen" 6 (En eski: 9 gün, bad); "Bu ay giden" 214 (Onay bekleyen: 9).
  3. Left card: tabs `in` "Gelen" (default), `out` "Giden", `all` "Tümü". Table **Evrak no** (id mono; sub date) | **Kurum / konu** (party; sub subj) | **Tür / kanal** (type; sub ch) | **Havale** (orgPath(unit)) | **Cevap süresi** (due or "—") | **Durum** (pill status + violet pill "Gizli" if conf = Gizli). Row click selects.
  4. Right detail card: H2 id + status pill; key/values: "Gönderen" (in) / "Alıcı" (out) = party; "Gönderen sayısı" (if extNo); "Konu"; "Tür" = "<type> · <ch>"; "Gizlilik"; "Ek" = "<att> dosya"; "İlgi" (if ref); "Kabinet" = "Gelen-giden evrak / 2026 / Aralık". Buttons "Havale et" (primary), "Cevap yaz", "E-posta ile gönder", "Kabinete dosyala" (ghost).
  5. Card "Havale ve cevap" timeline: 1 "Kaydedildi" – "Jasur Ergashev · evrak birimi · <date> 09:10" (done); 2 "Havale edildi" – "<orgPath(unit)> · <who name>" (done); 3 "Cevap hazırlanıyor" – "Son tarih: <due or —>" (done if status Cevaplandı/Kapatıldı else current); 4 "Giden evrak ile cevaplandı" – "GDN-2026-004522" if status Cevaplandı (done) else todo; 5 "Kapatıldı ve kabinete dosyalandı" (done if Kapatıldı else todo).
  6. Form card "Yeni gelen evrak" (id rgForm): chip "GLN-2026-004531", hint "Numara kaydedince kesinleşir". Fields: "Gönderen kurum *" (placeholder "Kurum veya kişi"); "Gönderen sayısı ve tarihi" (placeholder "№ 1234/56 · 02.12.2026"); "Konu *"; "Evrak türü" select Resmî yazı (default) / Dilekçe / Tebligat / Teklif / Fatura; "Geliş kanalı" select Kargo (default) / Elden / E-posta / Kurye; "Havale edilecek birim" select all units orgPath (default EN-HK "Enerji / Hukuk"); "Gizlilik" Genel / Kuruma özel (default) / Gizli / Çok gizli; "Cevap süresi" select Cevap gerekmez [""] / 3 iş günü [3] / 10 iş günü [10, default] / 30 gün [30]; "Kabinet klasörü" (default "Gelen-giden evrak / 2026 / Aralık"); "Dosyalar" drop zone "Taranmış yazıyı ve eklerini bırakın". Checkbox (checked) "Kaydedince barkod etiketi yazdır"; buttons "Taslak", "Kaydet ve havale et" (primary).
- **Actions:** Tab switch (clears selection → first row). Row click. "Gelen evrak kaydet" → scroll to form and focus "Gönderen kurum". "Giden evrak" → toast "Giden evrak: şablondan yazı oluştur, onaya gönder, numara al". "Barkod etiketi" → "Barkod etiketi yazıcıya gönderildi". "Havale et" → "Havale penceresi: birim ve kişi seçin". "Cevap yaz" → "Giden evrak taslağı açıldı, ilgi: <selected id>". "E-posta ile gönder" → Paylaş modal (title "<id> · <subj>"). "Kabinete dosyala" → "Kabinete dosyalandı: Sözleşmeler / … / Yazışmalar". "Taslak" → "Taslak kaydedildi". "Kaydet ve havale et" → "GLN-2026-004531 kaydedildi ve Hukuk birimine havale edildi".
- **Statuses / pills:** Incoming: Kaydedildi, Havale edildi, Cevap bekliyor, Cevaplandı, Kapatıldı, Süresi geçti; Outgoing: Gönderildi, Onay bekliyor; confidentiality "Gizli".
- **Data used:** D.registry[].id, .dir, .date, .party, .extNo, .subj, .type, .ch, .unit, .who, .due, .status, .conf, .att, .ref; D.units; D.users (.name).
- **Business rules visible:** Numbering: incoming "GLN-YYYY-NNNNNN" (e.g. GLN-2026-004531), outgoing "GDN-YYYY-NNNNNN"; number becomes final on save. Reply deadline in working days (3/10) or 30 days or none. Outgoing letter can reference an incoming one ("İlgi" = ref). Outgoing: create from template, send for approval (WF06), get number. Incoming routing flow WF05 "Gelen evrak havale". Barcode label printing on save. Doc types ZEV_IN "Gelen evrak" / ZEV_OUT "Giden evrak" in repo ZE.

### shares — Paylaşımlar (Shares)
- **Purpose:** "E-posta ile gönderilen belgeler, süreli bağlantılar ve kişiye özel paylaşımlar. Bir bağlantıyı istediğiniz an iptal edebilirsiniz." — List of email sends, time-limited links and person shares; revoke anytime.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu · ZDH_SHARE + açılış günlüğü`
- **Layout:**
  1. KPIs (static): "Etkin bağlantı" 37 (Dış alıcı: 21); "24 saatte dolacak" 4 (Uzatma isteği: 1, warn); "Bu hafta açılış" 268 (Farklı alıcı: 44); "Engellenen açılış" 3 (Parola veya süre, bad).
  2. Table: **Belge / klasör** | **Alıcı** | **Tür** | **İzin** (+ lock icon if password protected) | **Bitiş** | **Açılış** (num) | **Durum** (pill) | action "İptal et" (only if Aktif).
  3. Side card "Dış paylaşım kuralları": "En uzun süre" = 30 gün; "Parolasız bağlantı" = Yalnız “Genel” gizlilikte; "Gizli belgeler" = Dışarı paylaşılamaz; "İzinli alan adları" = *.uz, *.gov.uz; "Onay" = “Kuruma özel” dış paylaşım birim yöneticisi onayı ister. Button "Rol izinlerinde düzenle" (→ roles).
  4. Chart `sh-c` "Bağlantı açılışları", hint "Son 14 gün · iç ve dış alıcı", size s — **stacked bar** x 1..14: "İç alıcı" = 12 + (i·7) mod 11, "Dış alıcı" = 4 + (i·5) mod 9 (violet).
- **Actions:** "İptal et" → toast "Bağlantı iptal edildi". "Rol izinlerinde düzenle" → roles.
- **Statuses / pills:** Aktif, Süresi doldu, İptal edildi.
- **Data used:** D.shares rows [target, recipient, type, permission, expiry, passwordProtected, openCount, status].
- **Business rules visible:** External share max 30 days; password-less link only for confidentiality "Genel"; "Gizli" docs cannot be shared externally; allowed domains *.uz, *.gov.uz; external sharing of "Kuruma özel" requires unit manager approval; all opens logged; blocked opens (password or expiry).

### trash — Çöp kutusu (Recycle bin)
- **Purpose:** "Silinen belgeler 30 gün burada kalır, sonra imha onayına düşer. Saklama süresi dolmamış veya hukuki kilitli belgeler silinemez." — Deleted docs kept 30 days then go to destruction approval.
- **Prototype's stated SAP counterpart:** `Fiori Elements liste raporu`
- **Layout:** Header action "Seçilenleri kalıcı sil" (bad). Table: **Belge** (title; sub id) | **Tür** | **Silen** (owner name) | **Silinme** ("0<i+1>.12.2026") | **Kalan** ("<29 − i·4> gün") | button "Geri yükle". Rows = D.docs[30..35] (6 docs).
- **Actions:** "Geri yükle" → toast "Belge geri yüklendi". "Seçilenleri kalıcı sil" → toast "Kalıcı silme için Arşiv yöneticisi onayı gerekir".
- **Statuses / pills:** none.
- **Data used:** D.docs[].title, .id, .type, .owner; D.doctypes .name; D.users .name.
- **Business rules visible:** Remaining days = 30 − days since deletion. Permanent delete requires Archive administrator (R02) approval. Docs within retention or under legal hold cannot be deleted.

### review — Belge inceleme (Document review / contract redlining)
- **Purpose:** "Sözleşme akışında belge tarayıcıda incelenir. Her değişiklik kişi ve tur bilgisiyle izlenir; tur bitince ara sürüm (v0.x) oluşur, onaylar ve imza bitince belge nihai sürüm (v1.0) olarak kilitlenir." — In-browser contract review with tracked changes per author/round, interim versions and final locked version.
- **Prototype's stated SAP counterpart:** `Özel sayfa · tarayıcı içi belge düzenleyici + ZDH_DOC_VER / ZDH_DOC_CHG`
- **Layout:**
  1. Breadcrumb "Kabinetler" (→ cabinets) / "SZL-2026-0219 · Buxoro Invest".
  2. Header actions: "Ara sürüm kaydet" (history icon), "Tümünü kabul et", "Turu tamamla" (primary).
  3. Step bar: Taslak ✓, Hukuk turu 1 ✓, Karşı taraf ✓, Hukuk turu 2 (current, "4"), Onay (5), E-imza (6), Nihai sürüm (7); chips "Sözleşme onayı · v2", "Bekleyen değişiklik: <count of changes with st = Bekliyor>".
  4. Assumption: "Tarayıcı içi düzenleme için kurum içine kurulan bir belge düzenleyici (ör. OnlyOffice veya Collabora) ya da Microsoft 365 kullanılabilir. Word belgesinin kendi değişiklik izleme özelliği korunur. Seçim karar bekliyor."
  5. Left card "Sözleşme metni": chip "v0.4"; checkbox "Değişiklikleri göster" (default on); button "Word'de aç". Legend: authors coloured — Zeynep Koç (#5D36FF), Murat Aydın (#00A3A3), Buxoro Invest (dış) (#E9730C), and "S̶ silinen". Document page: heading "HİZMET VE TEDARİK SÖZLEŞMESİ" / "SZL-2026-0219"; paragraphs:
     - "Madde 1 · Konu": "Satıcı, ekteki şartnameye uygun 2.400 adet beton blok ve montaj hizmetini Alıcı'ya teslim eder."
     - "Madde 4 · Ödeme": "Alıcı, faturanın tebliğinden itibaren {c1}{c2} gün içinde ödemeyi Satıcı'nın banka hesabına yapar."
     - "Madde 7 · Gecikme": "Teslimin gecikmesi halinde Satıcı, geciken her gün için sözleşme bedelinin %0,1'i oranında ceza öder.{c3}"
     - "Madde 11 · Uyuşmazlıklar": "Bu sözleşmeden doğan uyuşmazlıklarda {c4}{c5} yetkilidir."
     - "Madde 12 · Gizlilik": "Taraflar sözleşme kapsamında edindikleri bilgileri üçüncü kişilerle paylaşmaz.{c6}"
     Changes (CH0): c1 del "30 (otuz)" by U08 round "Hukuk turu 2"; c2 ins "45 (kırk beş)" U08 "Hukuk turu 2" note "Satış biriminin talebi"; c3 ins " Gecikme cezası, sözleşme bedelinin %10'unu aşamaz." by EXT round "Karşı taraf" note "Buxoro Invest önerisi"; c4 del "Taşkent Ticaret Mahkemesi" U08 "Hukuk turu 2"; c5 ins "Taşkent Uluslararası Tahkim Merkezi (TIAC)" U08 "Hukuk turu 2" note "Tahkim maddesi şirket standardı"; c6 ins " Kişisel veriler Özbekistan Kişisel Veriler Kanunu'na uygun işlenir." U03 "Hukuk turu 2". Initial state st = "Bekliyor".
     Rendering: with marks on & pending → insertion underlined in author colour, deletion red strikethrough; tooltip "<author> · <round>". Accepted insertion → plain text; accepted deletion → removed; rejected insertion → removed; rejected deletion → plain text. With marks off: pending insertions shown as plain, pending deletions hidden.
  6. Right column:
     - Card "Değişiklikler" (hint "Metinde tıklayarak da bulabilirsiniz"): per change: icon (+ / x) coloured by author, "Ekleme"/"Silme" · author, quoted text, "<round> · <note>"; if Bekliyor buttons "Kabul et" (good) / "Reddet" (bad), else pill of state (Kabul edildi / Reddedildi).
     - Card "Sürümler" (VERS): v0.1 Bekzod Tursunov "İlk taslak (satış)" 01.12.2026 10:12 Taslak; v0.2 Zeynep Koç "Hukuk turu 1 · 7 değişiklik kabul edildi" 01.12.2026 16:40 Ara sürüm; v0.3 Buxoro Invest (dış) "Karşı taraf görüşü · 1 öneri, 3 yorum" 02.12.2026 14:05 Ara sürüm; v0.4 Zeynep Koç "Hukuk turu 2 · çalışma kopyası" 03.12.2026 09:20 Düzenleniyor; v1.0 "—" "Onaylar ve e-imzadan sonra oluşur" "—" Nihai (bekleniyor). Compare toolbar: select A (v0.1–v0.4, default v0.3) "↔" select B (default v0.4), button "Karşılaştır".
     - Card "Nihai sürüm kuralları" hint "Akış tasarımcısındaki “Nihai sürüm” adımından gelir.": "Açık değişiklik kalmamalı"; "Tüm onaylar ve e-imza tamamlanmalı"; "İzler temizlenir, PDF/A oluşturulur, belge kilitlenir"; "Ara sürümler denetim için saklanır, okuyucular yalnız v1.0'ı görür"; "Değişiklik için yeni akış (zeyilname) başlatılır".
- **Actions:** "Kabul et"/"Reddet" per change → st = Kabul edildi / Reddedildi. Click a marked change in the text → scrolls to its "Kabul et" button. "Tümünü kabul et" → all pending → Kabul edildi, toast "Tüm değişiklikler kabul edildi". "Değişiklikleri göster" toggle. "Turu tamamla" → if pending changes exist toast "Açık değişiklik var: akış yeni inceleme turuna döner", else "Tur tamamlandı: v0.5 oluştu, belge onaya gitti". "Karşılaştır" → toast "Karşılaştırma: <A> ↔ <B>" (marks on). "Ara sürüm kaydet" → toast "Ara sürüm kaydedildi: v0.5". "Word'de aç" → toast "Belge masaüstü Word ile açılıyor (teslim alındı)".
- **Statuses / pills:** Bekliyor, Kabul edildi, Reddedildi; version states Taslak, Ara sürüm, Düzenleniyor, Nihai (bekleniyor), Nihai.
- **Data used:** local CH0 changes {id, p (paragraph), kind ins|del, txt, by (user id or EXT), round, note, st}; PARAS; VERS [version, author, note, timestamp, state, changeCount]; AUTH map {U08 Zeynep Koç, U03 Murat Aydın, EXT Buxoro Invest (dış)}. (Not in DHDATA.)
- **Business rules visible:** Each round produces interim version v0.x; open (pending) changes at round completion send flow back to a new review round (WF02 gateway "Açık değişiklik var mı?" = pending count > 0); with no open changes the document goes to approval. Final v1.0 only after approvals and e-signature; tracks cleared, PDF/A, locked; interim versions kept for audit and hidden from readers; changes after final require a new flow (amendment / zeyilname). Opening in Word = check-out. External party participates in a round via time-limited e-mail-verified link (suggest mode).

### qpanel — Kalite paneli (Quality dashboard, ISO 9001 §7.5)
- **Purpose:** "Kontrollü dokümanlar, gözden geçirme takvimi ve okuma onayları (ISO 9001 madde 7.5)." — QMS document-control dashboard.
- **Prototype's stated SAP counterpart:** `Özel sayfa · ZDH_QDOC, ZDH_QACK, ZCL_DH_QDM`
- **Layout:**
  1. Header actions: "Kontrollü dokümanlar" (→ qdocs), "Değişiklik talebi aç" (primary → qcr).
  2. KPIs (6):
     | Label | Value | Note | Colour | go |
     |---|---|---|---|---|
     | Yürürlükte | count of qdocs with st = "Yürürlükte" (= 5) | kontrollü doküman | – | qdocs |
     | Hazırlık / revizyon | 2 (static) | yürürlüğe girmemiş | warn | |
     | Gözden geçirme gecikti | 1 (static) | son tarihi geçmiş | bad | |
     | Gözden geçirme yaklaşıyor | 1 (static) | 30 gün içinde | warn | |
     | Okuma onayı | "%" + round(Σack[0]·100/Σack[1]) over qdocs with ack[1] > 0 (= %91; "%" prefix in TR, suffix in other languages) | tamamlanma oranı | – | |
     | Açık değişiklik talebi | 3 (static) | yeni ve kabul edilmiş | – | qcr |
  3. Card "Okuma onayı beklediğim dokümanlar" + chip "<n> açık" (n = my pending): table **Doküman kodu** | **Belge** | **Revizyon** | **Son tarih** (pill "Bekliyor" + date) | actions "Dokümanı oku" (→ review) and "Okudum, anladım" (primary). Current user's list MY: [PR-SAT-003, rev 6, "Satın alma ve tedarikçi değerlendirme prosedürü", 09.12.2026, not done], [PL-KAL-001, rev 5, "Kalite politikası", 08.01.2026, done]; only not-done shown. Empty: "Okuma onayı bekleyen dokümanınız yok".
  4. Two cards:
     - "Gözden geçirme takvimi": table **Doküman kodu** (sub orgPath(unit)) | **Belge** | **Sonraki gözden geçirme** (pill "Gecikmiş" if late else "Riskte" + next date). Rows = qdocs with st "Yürürlükte" AND (late OR next-date year = 2026) → PR-SAT-003 (Gecikmiş, 02.12.2026), FR-KAL-021 (Riskte, 20.12.2026). Row click → qdocs with that doc selected.
     - "Okuma onayı durumu": table **Doküman kodu** (sub "Rev.<rev>") | **Onaylayan / toplam** (progress bar p = round(ack[0]·100/ack[1]); colour bad if overdue > 0, warn if p < 100; text "<ack0> / <ack1>") | **Gecikmiş** (overdue = ack[1] − ack[0], except forced 0 for PR-SAT-003 whose deadline is not yet reached; shown red if > 0) | mail button (toast "Hatırlatma gönderildi", title "Okuma hatırlatması gönder"). Rows = qdocs with ack[1] > 0.
  5. Charts: `chQCat` "Kategoriye göre" — **donut**, count of qdocs per `cat`; `chQSt` "Duruma göre" — **donut**, count of qdocs per `st`. No hints.
- **Actions:** "Okudum, anladım" → modal "Okudum, anladım": "<id> · <title>", text "Dokümanı okuduğunuzu ve anladığınızı onaylıyor musunuz?", buttons "Vazgeç", "Onaylıyorum" → marks done, toast "Okuma onayınız kaydedildi". "Dokümanı oku" → review. Calendar row → qdocs. KPI tiles navigate as above.
- **Statuses / pills:** Bekliyor, Gecikmiş, Riskte; quality pill colours (PILLQ): Yürürlükte=good, Revizyonda=warn, Yürürlükten kalktı=bad, Yeni=info, Onaylandı=good (others use DH.pill).
- **Data used:** D.qdocs[].id, .title, .cat, .st, .unit, .rev, .next, .late, .ack[done,total]; local MY list.
- **Business rules visible:** Read-acknowledgement completion % = Σ acknowledged / Σ required. Review is "overdue" when next review date passed (flag `late`), "approaching" within 30 days. Overdue acknowledgements = required − done once the deadline has passed.

### qdocs — Kontrollü dokümanlar (Controlled documents master list)
- **Purpose:** "Kalite yönetim sistemi doküman ana listesi: kod, revizyon, yürürlük, gözden geçirme ve dağıtım." — QMS master list with code, revision, effectivity, review and distribution.
- **Prototype's stated SAP counterpart:** `Bakım ekranı · ZR_DH_QDoc (dağıtım, revizyon geçmişi)`
- **Layout:**
  1. Header actions: "Excel’e aktar", "Yeni kayıt" (primary).
  2. Left card: tabs `all` "Tümü" (default), `eff` "Yürürlükte", `wip` "Hazırlık / revizyon" (st Revizyonda or Taslak), `old` "Yürürlükten kalktı". Table **Doküman kodu** | **Belge** (title; sub proc) | **Kategori** | **Revizyon** | **Durum** (pill) | **Yürürlük tarihi** (eff) | **Sonraki gözden geçirme** (next; red bold if late). Default selected PR-KYS-001.
  3. Right detail card: H2 id + status pill; key/values: "Belge" (link to `#doc-<doc>` with title), "Kategori", "Süreç", "Sahip birim" (orgPath), "Revizyon" ("Rev.<rev>"), "Yürürlük tarihi", "Gözden geçirme aralığı (ay)", "Sonraki gözden geçirme", "Değişiklik talebi" (link to #qcr, if cr). Actions by status:
     - Yürürlükte: "Revizyon başlat", "Gözden geçirildi (değişiklik yok)", "Hatırlatma gönder", "Yürürlükten kaldır" (bad).
     - Yürürlükten kalktı: hint "Yürürlükten kalkmış doküman yalnız yetkililere açılır".
     - Revizyonda / Taslak: "Yürürlüğe al" (primary), "İncelemeye gönder" (→ review).
  4. Detail tabs `rev` "Revizyon geçmişi" (default) / `dist` "Dağıtım listesi":
     - Revizyon geçmişi: table **Revizyon** ("Rev.<n>") | **Yürürlük tarihi** | **Geçerliliğin bittiği tarih** | **Değişiklik özeti** | **Yürürlüğe alan**. Data D.qrevs[id]; fallback one row [rev, eff, "—", "Bu revizyon", owner name]. PR-KYS-001: Rev.4 12.03.2026 – "—" "Elektronik onay ve süreli paylaşım kuralları eklendi (DDT-2026-0002)" Malika Yusupova; Rev.3 10.04.2025–12.03.2026 "Saklama süreleri mevzuata göre güncellendi" Malika Yusupova; Rev.2 02.02.2024–10.04.2025 "Kayıt listesi tablosu yeniden düzenlendi" Dilshod Karimov; Rev.1 15.06.2023–02.02.2024 "İlk yayın" Dilshod Karimov.
     - Dağıtım listesi: table **Tür** | **Kim** | **Okuma onayı gerekli** (pill Aktif/Pasif) | delete (x, toast "Kayıt silindi (prototip)"); button "Ekle" (toast "Dağıtım listesine eklendi (prototip)"). Data D.qdist[id]; fallback ["Birim (alt birimler dahil)", orgPath(unit), true]. PR-KYS-001: Rol "Belge sorumlusu (R04)" yes; Birim (alt birimler dahil) "Merkez · Kalite (HQ-KAL)" yes; Rol "Birim yöneticisi (R03)" yes; Kullanıcı "Sergey Ivanov" no.
  5. Assumption: "Akıştaki “Nihai sürüm” adımı kontrollü dokümanı otomatik yürürlüğe alır; düzenleme yetkisi olmayan kullanıcılar yalnız yürürlükteki revizyonu görür."
- **Actions:**
  - Tab / row selection.
  - "Revizyon başlat" → st = "Revizyonda", toast "Revizyon başlatıldı; okuyucular yürürlükteki revizyonu görmeye devam eder".
  - "Gözden geçirildi (değişiklik yok)" → toast "Gözden geçirildi: sonraki tarih 1 yıl ileri alındı".
  - "Hatırlatma gönder" → toast "Okuma hatırlatması gönderildi".
  - "Yürürlükten kaldır" → toast "Yürürlükten kaldırma için açıklama zorunludur (prototip)".
  - "Yürürlüğe al" → modal "Yürürlüğe al": "Yürürlük tarihi" (default "05.12.2026"), "Değişiklik özeti" (textarea default "Kalıp temizliği adımı eklendi (DDT-2026-0007)"); hint "Dağıtım listesindekilere okuma onayı görevi ve e-posta gider; önceki revizyon geçersiz olur."; buttons "Vazgeç", "Yürürlüğe al" → st = Yürürlükte; rev += 1 (unless eff was "—", i.e. first release keeps rev); eff = 05.12.2026; next = 05.12.2027; toast "Yürürlüğe alındı: Rev.<rev> · 36 kişiye okuma onayı gönderildi".
  - "Yeni kayıt" → modal "Yeni kayıt · Kontrollü dokümanlar": "Belge" select (titles of first 8 D.docs); "Doküman kodu *" (placeholder "PR-KYS-002"); "Kategori" select Prosedür / Talimat / Form / Politika / Plan / El kitabı / Şartname / Dış kaynaklı doküman; "Süreç" (input); "Gözden geçirme aralığı (ay)" (default 12); checkbox "Okuma onayı gerekli" (checked); "Vazgeç", "Kaydet" → toast "Kontrollü doküman oluşturuldu (taslak)".
  - "Excel’e aktar" → toast "Ana liste Excel olarak indirildi".
- **Statuses / pills:** Yürürlükte, Revizyonda, Taslak, Yürürlükten kalktı; Aktif, Pasif.
- **Data used:** D.qdocs (.id, .title, .cat, .proc, .unit, .rev, .st, .eff, .next, .months, .owner, .doc [D.docs.no], .ack, .late, .cr); D.qrevs; D.qdist; D.users; D.docs (first 8 titles).
- **Business rules visible:** Controlled doc links to an archived DocHub document (doc no). Code pattern "<category prefix>-<process>-<NNN>" (PR = Prosedür, TL = Talimat, FR = Form, PL = Politika, SP = Şartname), e.g. PR-KYS-001. Next review = effective date + review interval (months) (e.g. 12.03.2026 + 12 → 12.03.2027). Release: previous revision becomes invalid; read-acknowledgement tasks + e-mail to distribution list. During revision readers keep seeing the effective revision. Withdrawal requires a reason; withdrawn docs visible only to authorised users. Final-version workflow step auto-releases the controlled doc.

### qcr — Değişiklik talepleri (Document change requests)
- **Purpose:** "Kontrollü dokümanlar için değişiklik önerisi açın; sahip birim veya kalite yöneticisi kabul edince revizyon başlar." — Change requests for controlled docs; acceptance starts a revision.
- **Prototype's stated SAP counterpart:** `FE liste + detay · ZR_DH_QCr`
- **Layout:**
  1. Header action: "Oluştur" (primary).
  2. KPIs (static): "Yeni" 2 (karar bekliyor, warn); "Kabul edildi" 1 (revizyonda); "Tamamlandı" 1 (bu yıl); "Reddedildi" 1 (bu yıl).
  3. Table: **Talep no** (id; sub date `at`) | **Doküman kodu** | **Gerekçe** | **Öncelik** (pill Yüksek/Normal) | **Durum** (pill) | **Oluşturan** (user name). Default selected DDT-2026-0009.
  4. Detail card: H2 id + status pill; key/values "Doküman" ("<doc> · <qdoc title>"), "Gerekçe", "Öncelik", "Oluşturan" ("<name> · <at>"), "Açıklama", "Karar" (if dec). If st = "Yeni": "Karar notu" (textarea, placeholder "Reddetmek için açıklama yazın"), buttons "Kabul et" (primary), "Reddet" (bad).
- **Actions:**
  - "Kabul et" → st = Kabul edildi, dec = "Malika Yusupova · 04.12.2026 · Revizyon başlatıldı"; if the qdoc is Yürürlükte → qdoc.st = Revizyonda and qdoc.cr = request id; toast "Kabul edildi: <doc> revizyona alındı".
  - "Reddet" → requires note (else toast "Reddetmek için açıklama yazın"); st = Reddedildi, dec = "Malika Yusupova · 04.12.2026 · <note>"; toast "Reddedildi; talep edene bildirim gitti".
  - "Oluştur" → modal "Yeni kayıt · Değişiklik talepleri": "Doküman" select (qdocs not withdrawn, "<id> · <title>"); "Gerekçe" select Düzeltme / İyileştirme / Mevzuat değişikliği / Denetim bulgusu / Diğer; "Öncelik" select Normal / Yüksek; "Açıklama" textarea; "Vazgeç", "Kaydet" → toast "Değişiklik talebi açıldı: DDT-2026-0010 · sahip birim yöneticisine bildirim gitti".
- **Statuses / pills:** Yeni, Kabul edildi, Reddedildi, Tamamlandı; priority Yüksek, Normal.
- **Data used:** D.qcrs (.id, .doc, .reason, .prio, .st, .by, .at, .text, .dec); D.qdocs (.title, .st, .cr); D.users.
- **Business rules visible:** Numbering "DDT-YYYY-NNNN" (next DDT-2026-0010). Lifecycle Yeni → Kabul edildi (revision started) → Tamamlandı (when new revision becomes effective) or Yeni → Reddedildi (reason mandatory, requester notified). Decision by owner unit manager or quality manager; new request notifies the owner unit manager.

### qack — Okuma onayları (Read acknowledgements)
- **Purpose:** "Yürürlüğe giren her revizyon için dağıtım listesindekilerin okudum-anladım onayları, gecikmeler ve hatırlatmalar." — Read-and-understood confirmations per revision, delays, reminders.
- **Prototype's stated SAP counterpart:** `FE liste · ZR_DH_QAck`
- **Layout:**
  1. Header action: "Excel’e aktar".
  2. Charts (3, size "sm"):
     - `chAckSt` "Duruma göre" — **donut**: Onaylandı 4, Bekliyor 2, Gecikti 2 (static).
     - `chAckDoc` "Dokümana göre", hint "Bekleyen onaylar" — **horizontal bar**: SP-TKS-011 7, PR-KYS-001 6, PR-SAT-003 11.
     - `chAckM` "Aylara göre (son 12 ay)" — **bar**, x 01..12: [287, 4, 118, 12, 3, 36, 0, 5, 22, 2, 1, 41].
  3. Table: **Doküman kodu** | **Belge** (qdoc title) | **Revizyon** | **Kullanıcı** | **Son tarih** | **Onay zamanı** ("—" if none) | **Durum** (pill).
- **Actions:** "Excel’e aktar" → toast "Liste Excel olarak indirildi".
- **Statuses / pills:** Bekliyor, Gecikti, Onaylandı.
- **Data used:** D.qacks rows [qdocId, revision, userName, dueDate, status, ackTimestamp?]; D.qdocs (.title).
- **Business rules visible:** One acknowledgement per distribution-list member per revision, with due date; status Bekliyor → Onaylandı (timestamp) or Gecikti after due date.

## Data model summary

Notation: field — example — inferred type. "Used by" lists screens reading the collection. Collections marked (+screensN) are extended at load time by that file.

### D.company (object)
- id — "H" — CHAR; name — "Namuna Holding" — CHAR; code — "1000" — CHAR(4) company code.
- Used by: org.

### D.sectors (5)
- id — "EN" — CHAR(2) key; name — "Enerji" — text; code — "2000" — SAP company code (BUKRS) of the sector; head — "U03" — user id of sector manager.
- Rows: EN Enerji 2000 U03; IN İnşaat 3000 U05; TX Tekstil 4000 U08; LG Lojistik 5000 U09; HQ Merkez 1000 U07.
- Used by: dash (chart axis static), reports (filter), explorer (filter, sector match), upload (orgPath), org, users (filter), effective (scope), DH.orgPath everywhere.

### D.units (13 + 2 from screens5)
- id — "EN-MH" — CHAR key "<sector>-<code>"; sector — "EN" — FK sectors; name — "Muhasebe" — text; cc — "EN1100" — cost center (KOSTL); mgr — "U03" — FK users (unit manager).
- Rows: EN-MH Muhasebe EN1100 U03; EN-SA Satınalma EN1200 U04; EN-HK Hukuk EN1300 U08; IN-SL Satış IN2100 U05; IN-IK İnsan kaynakları IN2200 U06; IN-PR Proje ve teknik IN2300 U05; TX-MH Muhasebe TX3100 U11; TX-HK Hukuk TX3200 U08; LG-SA Satınalma LG4100 U09; LG-IK İnsan kaynakları LG4200 U12; HQ-FN Finans HQ0100 U07; HQ-BT Bilgi teknolojileri HQ0200 U01; HQ-DN İç denetim HQ0300 U10; (+screens5) HQ-KAL Kalite yönetimi HQ0300 U12; TX-UR Üretim TX3300 U07.
- Used by: reports (unit table/treemap), explorer, upload (Sektör / birim), org, users, effective, evrak (havale), qdocs/qpanel (owner unit), all orgPath displays.

### D.users (12)
- id — "U02" — CHAR key; name — "Aziza Rakhimova" — text; sap — "ARAKHIMOVA" — SAP user (UNAME); unit — "EN-MH" — FK units; title — "Muhasebe uzmanı" — text; roles — [["R04","Kendi birimi"],["R05","Kendi sektörü"]] — list of (roleId, scope) where scope ∈ {Kendi birimi, Kendi sektörü, Belirli birimler, Tümü}; status — "Aktif" — {Aktif, Kilitli}; last — "03.12.2026 09:12" — last login timestamp; lang — "uz" — {tr, en, ru, uz}.
- Rows: U01 Dilshod Karimov DKARIMOV HQ-BT "BT müdürü" [R01 Tümü]; U02 Aziza Rakhimova EN-MH [R04 Kendi birimi, R05 Kendi sektörü]; U03 Murat Aydın MAYDIN EN-MH "Muhasebe müdürü" [R03 Kendi birimi, R05 Kendi sektörü]; U04 Elena Petrova EPETROVA EN-SA "Satınalma şefi" [R04 Kendi birimi]; U05 Bekzod Tursunov BTURSUNOV IN-SL "Satış müdürü" [R03, R04 Kendi birimi]; U06 Nilufar Saidova NSAIDOVA IN-IK "İK uzmanı" [R04 Kendi birimi, R08 Kendi sektörü]; U07 Sergey Ivanov SIVANOV HQ-FN "Finans direktörü" [R03 Tümü, R05 Tümü]; U08 Zeynep Koç ZKOC TX-HK "Hukuk müşaviri" [R03 Kendi birimi, R04 Belirli birimler]; U09 Jasur Ergashev JERGASHEV LG-SA "Satınalma uzmanı" [R06 Kendi sektörü, (+screens3) R10 Kendi sektörü]; U10 Olga Smirnova OSMIRNOVA HQ-DN "İç denetçi" [R07 Tümü]; U11 Sardor Aliyev SALIYEV TX-MH "Muhasebe uzmanı" [R04 Kendi birimi] status Kilitli; U12 Malika Yusupova MYUSUPOVA LG-IK "Süreç analisti" [R02 Tümü, R09 Tümü].
- Used by: dash, tasks, reports, doc, org, roles, users, effective, audit, flows, shares modal, trash, evrak, qcr, designer (hint), login (default user).

### D.actions (9) — [code, label]
- V Görüntüle; D İndir; U Yükle; E İndeks düzenle; X Sil; P Yazdır; S Paylaş; F Akış başlat; G İmzala. — CHAR(1) action code.
- Used by: roles (matrix + legend), effective.

### D.roles (9 + R10 from screens3)
- id — "R04" — key; name — "Belge sorumlusu"; desc — text; users — 38 — INT (assigned user count, display); perms — { "ZFI_INV": "VDUEPF", … } or { "*": "VDUEXPSFG" } — map docTypeId|"*" → string of action codes; flags admin / audit / sensitive / designer — BOOLEAN (optional).
- Rows: R01 Sistem yöneticisi "Tüm yapılandırma, yetki ve depolar" 2 {*: VDUEXPSFG} admin; R02 Arşiv yöneticisi "Depolar, belge türleri, indeks tanımları, saklama kuralları" 3 {*: VDUEXP} admin; R03 Birim yöneticisi "Kendi biriminin belgelerini görür, akışlarda onay verir" 14 {ZFI_INV VDPSFG, ZFI_PAY VDPSFG, ZSD_CTR VDPSFG, ZMM_PO VDPSF, ZLG_CTR VDPSFG, ZDM_DRW VDP, (+screens3) ZEV_IN VDPSF, ZEV_OUT VDPSFG}; R04 Belge sorumlusu "Belge yükler, indeksler, akış başlatır" 38 {ZFI_INV VDUEPF, ZFI_PAY VDUEPF, ZSD_CTR VDUEPF, ZMM_PO VDUEPF, ZLG_CTR VDUEF, ZDM_DRW VDUE}; R05 Finans onaycısı "Fatura ve ödeme belgelerinde onay ve imza" 6 {ZFI_INV VDPFG, ZFI_PAY VDPFG}; R06 Okuyucu "Yalnız görüntüleme" 212 {ZFI_INV V, ZSD_CTR V, ZMM_PO V, ZDM_DRW V, (+screens3) ZEV_IN V}; R07 Denetçi "Tüm belgeleri ve denetim günlüğünü salt okunur görür" 4 {*: VDP} audit; R08 İK belge sorumlusu "Personel özlük belgeleri; hassas alanlar görünür" 9 {ZHR_PER VDUEPF} sensitive; R09 Akış tasarımcısı "BPM akışlarını tasarlar, test eder ve yayınlar" 3 {} designer; (+screens3) R10 Evrak kayıt memuru "Gelen ve giden evrakı kaydeder, havale eder, kabinete dosyalar" 7 {ZEV_IN VDUEPF, ZEV_OUT VDUEPF}.
- Used by: roles, users, org, effective, designer (role select), doc (access tab is static).

### D.servers (3)
- id — "CS-PRD-01"; host — "cs01.namuna.local:1090"; ver — "Content Server 6.50 · MaxDB"; status — "Çevrimiçi" — {Çevrimiçi, Uyarı, Çevrimdışı}; ms — 42 — INT response ms; disk — 71 — INT %; cert — "18.09.2027" — date (certificate expiry).
- Rows: CS-PRD-01 (6.50 · MaxDB, Çevrimiçi, 42, 71, 18.09.2027); CS-PRD-02 cs02… ("Content Server 6.50 · dosya sistemi", Çevrimiçi, 58, 64, 24.12.2026); CS-DR-01 csdr… ("Felaket kurtarma kopyası", Uyarı, 131, 69, 18.09.2027).
- Used by: repos, dash (chart series names).

### D.repos (6 + ZE from screens3)
- id — "Z1" — CHAR(2) ARCHIV_ID; name — "Finans belgeleri"; server — "CS-PRD-01" — FK servers; gb — 812 — NUM; docs — 482300 — INT; growth — 3.1 — DEC % per month; status — "Çevrimiçi"; sec — "İmzalı URL" / "İmzalı URL · şifreli"; types — ["ZFI_INV","ZFI_PAY"] — doc type ids.
- Rows: Z1 Finans belgeleri CS-PRD-01 812 482300 3.1; Z2 Satış belgeleri CS-PRD-01 214 126900 2.2; Z3 Satınalma belgeleri CS-PRD-01 298 211400 2.6; Z4 Personel özlük CS-PRD-02 176 98200 1.4 Uyarı "İmzalı URL · şifreli"; Z5 Hukuk ve sözleşmeler CS-PRD-02 64 18730 0.9 "İmzalı URL · şifreli"; DM Teknik çizimler (DMS) CS-PRD-02 908 347000 4.0; (+screens3) ZE Evrak ve DocHub klasörleri CS-PRD-02 48 41200 3.4 "İmzalı URL · şifreli" [ZEV_IN, ZEV_OUT].
- Used by: dash (donut), reports (filter, tables), explorer (filter), doc (SAP tab), upload (repo display), repos.

### D.doctypes (7 + 2 from screens3)
- id — "ZFI_INV" — AR_OBJECT; name — "Gelen fatura"; repo — "Z1"; obj — "BKPF" — SAP object type (SAP_OBJECT); objName — "Muhasebe belgesi"; ret — 10 — INT retention years; flow — "WF01" — FK flows or ""; count — 402100 — INT; missing — 512 — INT (docs with missing required index); fields — array of index field definitions:
  - name — "Fatura no"; tech — "XBLNR"; type — "CHAR" ∈ {CHAR, DATS, CURR, CUKY, NUMC}; len — 16; req — true; srch — true; src — "BKPF-XBLNR" (SAP source TABLE-FIELD or ""); list — "" or comma-separated value list ("Teklif, Teknik şartname, İrsaliye, Kalite belgesi").
- Rows & fields:
  - ZFI_INV Gelen fatura · Z1 · BKPF Muhasebe belgesi · 10 y · WF01 · 402100 · 512: Şirket kodu BUKRS CHAR4 req srch BKPF-BUKRS; Satıcı LIFNR CHAR10 req srch BSEG-LIFNR; Satıcı adı NAME1 CHAR40 srch LFA1-NAME1; Fatura no XBLNR CHAR16 req srch BKPF-XBLNR; Fatura tarihi BLDAT DATS8 req srch BKPF-BLDAT; Tutar WRBTR CURR15 req srch BSEG-WRBTR; Para birimi WAERS CUKY5 req BKPF-WAERS; Masraf yeri KOSTL CHAR10 srch BSEG-KOSTL; Vade tarihi ZFBDT DATS8 BSEG-ZFBDT.
  - ZFI_PAY Ödeme belgesi · Z1 · BKPF · 10 · WF04 · 80200 · 96: Şirket kodu BUKRS CHAR4 req srch; Ödeme tarihi BUDAT DATS8 req srch BKPF-BUDAT; Banka hesabı HKTID CHAR5 req T012K-HKTID; Tutar WRBTR CURR15 req srch; Para birimi WAERS CUKY5 req.
  - ZSD_CTR Satış sözleşmesi · Z2 · VBAK Satış belgesi · 10 · WF02 · 126900 · 214: Müşteri KUNNR CHAR10 req srch VBAK-KUNNR; Sözleşme no VBELN CHAR10 req srch VBAK-VBELN; Başlangıç GUEBG DATS8 req srch; Bitiş GUEEN DATS8 req srch; Tutar NETWR CURR15 srch; Para birimi WAERK CUKY5.
  - ZMM_PO Satınalma siparişi eki · Z3 · BUS2012 Satınalma siparişi · 7 · (no flow) · 211400 · 288: Satınalma siparişi EBELN CHAR10 req srch EKKO-EBELN; Satıcı LIFNR CHAR10 req srch EKKO-LIFNR; Malzeme grubu MATKL CHAR9 srch EKPO-MATKL; Ek türü ZZ_ATT CHAR2 req srch list "Teklif, Teknik şartname, İrsaliye, Kalite belgesi".
  - ZHR_PER Personel özlük belgesi · Z4 · PREL Personel · 50 · WF03 · 98200 · 77: Personel no PERNR NUMC8 req srch PA0001-PERNR; Ad soyad ENAME CHAR40 req srch PA0001-ENAME; Belge alt türü ZZ_SUB CHAR2 req srch list "Kimlik, Diploma, Sağlık raporu, İş sözleşmesi"; Geçerlilik bitişi ZZ_VALID DATS8 srch; Brüt ücret ZZ_SAL CURR15 PA0008-BET01 (sensitive).
  - ZLG_CTR Hukuki sözleşme · Z5 · ZDH_CTR Sözleşme kaydı · 15 · WF02 · 18730 · 16: Karşı taraf ZZ_PARTY CHAR60 req srch; Sözleşme türü ZZ_CTYPE CHAR2 req srch list "Kira, Hizmet, Gizlilik, Tedarik"; İmza tarihi ZZ_SIGN DATS8 req srch; Bitiş ZZ_END DATS8 srch; Otomatik yenileme ZZ_RENEW CHAR1.
  - ZDM_DRW Teknik çizim · DM · DRAW DMS belge bilgi kaydı · 30 · (no flow) · 347000 · 0: Çizim no DOKNR CHAR25 req srch DRAW-DOKNR; Revizyon DOKVR CHAR2 req srch DRAW-DOKVR; Proje PSPID CHAR24 srch PROJ-PSPID; Disiplin ZZ_DISC CHAR2 srch list "İnşaat, Elektrik, Mekanik".
  - (+screens3) ZEV_IN Gelen evrak · ZE · ZDH_REG Evrak kaydı (DocHub) · 10 · WF05 · 27400 · 0: Evrak no REGNO CHAR16 req srch; Gönderen SENDER CHAR80 req srch; Gönderen sayısı EXTNO CHAR30 srch; Konu SUBJ CHAR120 req srch; Evrak türü RTYPE CHAR2 req srch list "Resmî yazı, Dilekçe, Tebligat, Teklif, Fatura"; Cevap son tarihi DUE DATS8 srch.
  - (+screens3) ZEV_OUT Giden evrak · ZE · ZDH_REG · 10 · WF06 · 13800 · 0: Evrak no REGNO CHAR16 req srch; Alıcı RCPT CHAR80 req srch; Konu SUBJ CHAR120 req srch; İlgi evrak REFNO CHAR16 srch.
- Used by: dash, reports, explorer, doc, upload, doctypes, roles, effective, tasks, cabinets, trash.

### D.docs (56)
- no — 4756 — INT (sequence; route param); id — "DOC-2026-004756" — CHAR document number (format DOC-{YYYY}-{NNNNNN}); type — "ZFI_INV" — FK doctypes; repo — "Z1"; obj — "BKPF"; objKey — "2000 5100014756 2026" — SAP object key; title — "Ferg'ona Tekstil Kimyo · F-30756"; unit — "EN-MH" — FK units (owning org); owner — "U02" — FK users; date — "28.11.2026" — date; size — 2.3 — DEC MB; pages — 3 — INT; fmt — "PDF" ∈ {PDF, TIFF, DWG}; status — "Akışta" ∈ {Arşivlendi, Akışta, İmzalı, Taslak, Reddedildi}; idx — {"Şirket kodu":"2000","Satıcı":"100815","Satıcı adı":"Ferg'ona Tekstil Kimyo","Fatura no":"F-30756","Fatura tarihi":"28.11.2026","Tutar":41899166,"Para birimi":"UZS","Masraf yeri":"ENMH10"} — map field name → value (index values, ZDH_INDEX); arcId — "5EA0CC546F1E11EF9C3A0050568B1294" — CHAR32 ARC_DOC_ID; ver — 2 — INT version.
- Generation: i = 0..55; no = 4756 − i; type cycles [ZFI_INV, ZFI_INV, ZFI_INV, ZSD_CTR, ZMM_PO, ZMM_PO, ZHR_PER, ZLG_CTR, ZDM_DRW, ZFI_PAY]; owner = owner of unit (EN-MH U02, TX-MH U11, HQ-FN U07, IN-SL U05, EN-SA U04, LG-SA U09, IN-IK U06, LG-IK U12, EN-HK/TX-HK U08, IN-PR U05); ZDM_DRW and ZMM_PO never in Akışta/Reddedildi (→ Arşivlendi); ver = 1 + no mod 3; fmt DWG for drawings, else TIFF ~15 % / PDF.
- Title/objKey patterns: ZFI_INV title "<Satıcı adı> · F-<26000+no>", objKey "<BUKRS> 51000<no+10000> 2026"; ZFI_PAY "Ödeme talimatı · KPT01", objKey "1000 15000<no+20000> 2026"; ZSD_CTR "<customer> · 40000<no>", objKey "40000<no>"; ZMM_PO "<Ek türü> · 45000<no>", objKey "45000<no>"; ZHR_PER "<Ad soyad> · <Belge alt türü>", objKey = Personel no "0000<3100 + no mod 500>"; ZLG_CTR "<Karşı taraf> · <Sözleşme türü>", objKey "CTR-2026-0<no>"; ZDM_DRW "Yunusobod blok C · <Disiplin>", objKey "DRW DRW-TSH-<1200+no> 000 0<rev>".
- Sample other rows: 4753 ZSD_CTR IN-SL "Andijon Avto · 400004753" Reddedildi; 4752 ZMM_PO LG-SA "Teknik şartname · 450004752" Arşivlendi TIFF; 4750 ZHR_PER LG-IK "Rustam Nazarov · Diploma" objKey 00003350; 4749 ZLG_CTR TX-HK "Samarqand Kabel · Tedarik" CTR-2026-04749 Akışta; 4748 ZDM_DRW IN-PR "Yunusobod blok C · İnşaat" DWG İmzalı; 4747 ZFI_PAY HQ-FN "Ödeme talimatı · KPT01" Taslak.
- Used by: dash, tasks, explorer, doc, upload (sample for SAP fill), flows, cabinets, trash, effective, qdocs (link + new-record select), shares (ids).

### D.flows (4 + WF05/WF06 from screens3)
- id — "WF01"; name — "Gelen fatura onayı"; type — "ZFI_INV" (may be "ZSD_CTR, ZLG_CTR"); ver — "v3"; status — "Yayında" ∈ {Yayında, Taslak}; running — 84 — INT open instances; avgH — 19.6 — DEC hours; sla — 92.4 — DEC % SLA compliance; owner — "U12"; changed — "21.11.2026".
- Rows: WF01 Gelen fatura onayı ZFI_INV v3 Yayında 84 19.6 92.4; WF02 Sözleşme onayı "ZSD_CTR, ZLG_CTR" v2 Yayında 31 41.2 86.1 (04.10.2026); WF03 Personel belgesi doğrulama ZHR_PER v1 Yayında 22 9.8 97.3 (12.09.2026); WF04 Ödeme talimatı onayı ZFI_PAY v1 Taslak 0 0 0 (02.12.2026); (+screens3) WF05 Gelen evrak havale ZEV_IN v2 Yayında 42 6.4 94.0 (18.11.2026); WF06 Giden evrak onayı ZEV_OUT v1 Yayında 9 4.1 98.2 (18.11.2026).
- Used by: tasks, upload, doctypes (Bağlı akış), designer, flows.

### D.nodes / D.edges (WF01 graph) and D.flowGraphs (screens4)
- node: id — "n2"; kind — "task" ∈ {start, end, task, parallel, gateway, review, final, esign, sap, mail, timer, sub}; x, y — INT canvas coords; label — "İndeks kontrolü"; sub — "Belge sorumlusu · belgenin birimi"; sla — 8 (hours, optional); decisions — "Onayla, İade et" (optional, comma list); form — "Tüm indeks alanları düzenlenebilir" (optional); mode — "track"/"suggest" (review); who — participants text (review); ext — true (external participant).
- edge: [from, to, label?, isReturn?, offset?] e.g. ["n3","n5","Evet"], ["n4","n2","İade",true].
- D.flowGraphs: { WF01: {nodes, edges, type:"ZFI_INV"}, WF02: {type:"ZLG_CTR, ZSD_CTR", nodes s1..s8, edges} } (see designer).
- Used by: designer.

### D.instances (18)
- id — "WI-88120"; flow — "WF01"; doc — "DOC-2026-004756"; step — "E-imza" (one of İndeks kontrolü, Birim müdürü onayı, Müdür + finans direktörü, E-imza, Hukuk incelemesi, İK doğrulaması); who — "U05"; start — "28.11.2026" (= doc date); age — 46.1 — DEC hours waiting; sla — "Gecikmiş" (age > 24 Gecikmiş, > 18 Riskte, else Zamanında); status — "Devam ediyor" / "Tamamlandı" (k mod 7 = 6).
- Generation: k = 0..17; doc = D.docs[k·3 mod 56]; flow = D.flows[k mod 3].
- Used by: flows.

### D.tasks (7)
- id — "T1"; doc — "DOC-2026-004756"; flow — "WF01"; step — "Birim müdürü onayı"; from — "U02" (sender); age — "2 sa" (display text); due — "Bugün 17:00" / "Yarın" / "Gecikti" / "05.12.2026"; pri — "Yüksek" / "Normal".
- Rows: T1 DOC-…4756 WF01 Birim müdürü onayı U02 "2 sa" "Bugün 17:00" Yüksek; T2 …4753 WF02 Hukuk incelemesi U05 "5 sa" Yarın Normal; T3 …4746 WF01 Birim müdürü onayı U11 "1 gün" Gecikti Yüksek; T4 …4743 WF01 İndeks kontrolü U02 "3 sa" "Bugün 15:00" Normal; T5 …4750 WF03 İK doğrulaması U06 "6 sa" Yarın Normal; T6 …4736 WF01 Müdür + finans direktörü U03 "30 dk" 05.12.2026 Normal; T7 …4729 WF02 Birim müdürü onayı U08 "2 gün" Gecikti Yüksek.
- Used by: dash, tasks.

### D.audit (26)
- time — "03.12.2026 17:57"; user — "U09"; ev — "Rol atadı" ∈ {Görüntüledi, İndirdi, Yükledi, İndeks değiştirdi, Onayladı, Yazdırdı, Erişim reddedildi, Rol atadı}; code — "R" ∈ {V, D, U, E, F, P, !, R}; target — "U09 · Okuyucu" (for R) or doc id "DOC-2026-004709"; ip — "10.20.21.248"; ch — "Fiori" ∈ {Fiori, SAP GUI (OAOR), API}.
- Entry [3] forced: user U09, "Erişim reddedildi", code "!", target DOC-2026-004750 (personnel doc).
- Used by: dash, reports (sec), doc (log tab), audit.

### D.months
- ["Oca","Şub","Mar","Nis","May","Haz","Tem","Ağu","Eyl","Eki","Kas","Ara"] — month abbreviations. Used by: charts (months12).

### D.cabTemplates (4, screens3)
- id — "K1"; name — "Sözleşme dosyası"; desc — "Şirket › İl › Sözleşme; her sözleşmenin altında sabit alt klasörler"; cabinets — 1; folders — 1284 — INT; levels — [{name "Şirket", pattern "{Şirket adı} ({Şirket kodu})", meta ["Şirket kodu","Şirket adı"], src "SAP T001 · otomatik", types [], inherit true, auto? [...]}]; subTypes — {"Ana sözleşme": ["ZLG_CTR","ZSD_CTR"], "Ekler ve protokoller": ["ZLG_CTR"], "Yazışmalar": ["ZEV_IN","ZEV_OUT"], "Faturalar": ["ZFI_INV"], "Teminatlar": ["ZLG_CTR"]}.
- K1 levels: Şirket ({Şirket adı} ({Şirket kodu}); SAP T001 · otomatik; inherit) › İl ({İl}; meta İl, Bölge; Elle; inherit) › Sözleşme ({Sözleşme no} · {Karşı taraf}; meta Sözleşme no, Karşı taraf, Başlangıç, Bitiş, Tutar, Sorumlu birim; "SAP VBAK/EKKO veya elle"; inherit false; auto Ana sözleşme, Ekler ve protokoller, Yazışmalar, Faturalar, Teminatlar).
- K2 "Personel dosyası" ("Sektör › Birim › Personel; bordro klasörü gizli", 3412 folders): Sektör ({Sektör}; Organizasyon) › Birim ({Birim}; meta Birim, Masraf yeri; Organizasyon) › Personel ({Personel no} · {Ad soyad}; meta Personel no, Ad soyad, İşe giriş; "SAP PA0001 · otomatik"; inherit false; auto Kimlik ve özlük, Eğitim ve sertifika, Sağlık, İzinler, Bordro (gizli)).
- K3 "Proje dosyası" ("Proje › Faz; çizim, hakediş ve tutanaklar", 216): Proje ({Proje kodu} · {Proje adı}; meta Proje kodu, Proje adı, Proje müdürü; "SAP PS · otomatik") › Faz ({Faz}; meta Faz, Planlanan bitiş; Elle; auto Çizimler, Hakedişler, Tutanaklar, Yazışmalar).
- K4 "Müşteri dosyası" ("Müşteri › yıl; teklif, sözleşme, yazışma", 540): Müşteri ({Müşteri no} · {Müşteri adı}; meta Müşteri no, Müşteri adı, Vergi no; "SAP KNA1 · otomatik") › Yıl ({Yıl}; Otomatik; auto Teklifler, Sözleşmeler, Yazışmalar).
- Used by: cabtpl.

### D.cabinets (tree, screens3)
- node: id — "f12" (generated); name — "SZL-2026-0141 · Toshkent Energo Servis"; level — "Sözleşme" ∈ {Kabinet, Şirket, İl, Sözleşme, Alt klasör, Sektör, Birim, Personel, Proje, Faz, Yıl, Ay}; meta — {"Sözleşme no":"SZL-2026-0141","Karşı taraf":"Toshkent Energo Servis","Başlangıç":"01.02.2026","Bitiş":"31.01.2028","Tutar":"2.840.000.000 UZS","Sorumlu birim":"Enerji / Satınalma"}; kids — child nodes; docs — ["DOC-2026-004749", …] doc ids directly in the folder.
- Roots: "Sözleşmeler" (meta Şablon "Sözleşme dosyası", Sahibi "Hukuk") › Namuna Enerji (2000) › Toshkent › [SZL-2026-0141 · Toshkent Energo Servis (01.02.2026–31.01.2028, 2 840 000 000, EN-SA), SZL-2026-0158 · Samarqand Kabel (15.03.2026–14.03.2027, 960 000 000, EN-SA)]; Samarqand › SZL-2025-0932 · Navoi Metall (01.09.2025–31.08.2027, 4 120 000 000, EN-SA); Namuna İnşaat (3000) › Toshkent › SZL-2026-0203 · Chilonzor Qurilish (10.04.2026–09.04.2029, 12 600 000 000, IN-SL); Buxoro › SZL-2026-0219 · Buxoro Invest (01.06.2026–31.05.2027, 1 730 000 000, IN-SL). Each contract has sub-folders Ana sözleşme (1 ZLG_CTR), Ekler ve protokoller (2 ZLG_CTR), Yazışmalar, Faturalar (4 ZFI_INV), Teminatlar. "Personel dosyaları" (Şablon Personel dosyası, Sahibi İnsan kaynakları) › İnşaat › İnsan kaynakları › 00003156 · Akmal Qodirov (İşe giriş 03.02.2021) › Kimlik ve özlük (3 ZHR_PER), Bordro (gizli). "Projeler" (Proje dosyası, Proje ve teknik) › IN-2026-TSH-07 · Yunusobod Residence › Faz 2 · Kaba inşaat › Çizimler (5 ZDM_DRW), Hakedişler. "Gelen-giden evrak" (Şablon "Sistem · yıl › ay", Sahibi "Evrak birimi") › 2026 › Aralık, Kasım.
- Used by: cabinets, doc (cabinet path chip).

### D.registry (16, screens3) — correspondence
- id — "GLN-2026-004530" (in) / "GDN-2026-004528" (out); dir — "in"/"out"; date — "03.12.2026"; party — "Toshkent shahar hokimligi"; extNo — "№ 1200/10" (in only); subj — "Vergi incelemesi bilgi talebi"; type — "Resmî yazı" ∈ {Resmî yazı, Dilekçe, Tebligat, Teklif, Fatura}; ch — "Kargo" ∈ {Kargo, Elden, E-posta, Kurye}; unit — "EN-HK"; who — "U08"; due — "10.12.2026" (in) / "" (out); status — in ∈ {Kaydedildi, Havale edildi, Cevap bekliyor, Cevaplandı, Kapatıldı, Süresi geçti}, out ∈ {Gönderildi, Onay bekliyor}; conf — "Kuruma özel"/"Gizli"; att — 1 — INT attachments; ref — "GLN-2026-004529" (out only, related incoming).
- Generation i = 0..15: dir = out when i mod 3 = 2; id number 4530 − i; date: day = 3 − floor(i/3) → 03.12, 02.12, 01.12, 29.11, 28.11, 27.11.2026; party = senders[i mod 7] (Toshkent shahar hokimligi, Soliq qo'mitasi, Navoi Metall, Chilonzor Qurilish, Markaziy bank, Buxoro Invest, Samarqand Kabel); subj = subjects[i mod 7] (Vergi incelemesi bilgi talebi, Sözleşme ek protokolü, Fiyat güncellemesi bildirimi, İhale davet mektubu, Ödeme hatırlatması, Ruhsat yenileme, Teminat mektubu iadesi); unit = [EN-HK, HQ-FN, EN-SA, IN-SL, TX-HK][i mod 5]; who = [U08, U07, U04, U05, U08][i mod 5]; due = (10 + i mod 15).12.2026; status in = rstat[i mod 6]; out = i odd ? Gönderildi : Onay bekliyor; conf Gizli when i mod 5 = 1; att = 1 + i mod 4; ref = "GLN-2026-00" + (4531 − i).
- Used by: evrak.

### D.shares (6, screens3) — array rows
- [0] target — "DOC-2026-004751" or "SZL-2026-0141 (klasör)"; [1] recipient — "legal@navoimetall.uz" / "Sergey Ivanov" / "Herkes (bağlantıya sahip)"; [2] type — "Dış e-posta" / "Süreli bağlantı" / "İç kullanıcı"; [3] permission — "Yalnız görüntüle" / "Görüntüle ve indir" / "Görüntüle"; [4] expiry — "10.12.2026"; [5] passwordProtected — BOOLEAN; [6] opens — INT; [7] status — "Aktif" / "Süresi doldu" / "İptal edildi".
- Rows: DOC-2026-004751 legal@navoimetall.uz Dış e-posta Yalnız görüntüle 10.12.2026 true 6 Aktif; SZL-2026-0141 (klasör) audit@kpmg-example.uz Süreli bağlantı Görüntüle ve indir 05.12.2026 true 14 Aktif; DOC-2026-004748 Sergey Ivanov İç kullanıcı Görüntüle 31.12.2026 false 3 Aktif; GLN-2026-004529 info@buxoroinvest.uz Dış e-posta Yalnız görüntüle 04.12.2026 false 1 Aktif; DOC-2026-004733 Herkes (bağlantıya sahip) Süreli bağlantı Yalnız görüntüle 28.11.2026 true 10 Süresi doldu; DOC-2026-004720 tender@samarqandkabel.uz Dış e-posta Görüntüle ve indir 20.11.2026 false 0 İptal edildi.
- Used by: shares.

### D.qdocs (8, screens5) — controlled documents
- id — "PR-KYS-001"; title — "Doküman ve kayıtların kontrolü prosedürü"; cat — "Prosedür" ∈ {Prosedür, Talimat, Form, Politika, Plan, El kitabı, Şartname, Dış kaynaklı doküman}; proc — "Kalite yönetimi"; unit — "HQ-KAL"; rev — 4 — INT; st — "Yürürlükte" ∈ {Yürürlükte, Revizyonda, Taslak, Yürürlükten kalktı}; eff — "12.03.2026" or "—"; next — "12.03.2027" or "—"; months — 12 — INT review interval; owner — "U12"; doc — 4701 — FK D.docs.no; ack — [118, 124] — [acknowledged, required]; late — true (optional, review overdue); cr — "DDT-2026-0007" (optional, active change request).
- Rows: PR-KYS-001 (Prosedür, Kalite yönetimi, HQ-KAL, rev 4, Yürürlükte, 12.03.2026→12.03.2027, U12, doc 4701, 118/124); PR-SAT-003 "Satın alma ve tedarikçi değerlendirme prosedürü" (Prosedür, Satın alma, EN-SA, 6, Yürürlükte, 02.12.2025→02.12.2026, U04, 4688, 41/52, late); TL-URT-014 "Beton blok üretim hattı çalışma talimatı" (Talimat, Üretim, IN-PR, 2, Revizyonda, 05.06.2026→05.06.2027, U05, 4720, 36/36, cr DDT-2026-0007); FR-KAL-021 "Uygunsuzluk ve düzeltici faaliyet formu" (Form, Kalite yönetimi, HQ-KAL, 3, Yürürlükte, 20.01.2026→20.12.2026, U12, 4693, 0/0); PL-KAL-001 "Kalite politikası" (Politika, Yönetim, HQ-KAL, 5, Yürürlükte, 01.01.2026→01.01.2027, U01, 4650, 287/312); TL-LOJ-008 "Depo kabul ve sevkiyat talimatı" (Talimat, Lojistik, LG-SA, 1, Taslak, —, —, 24 months, U09, 4741, 0/0); PL-ISG-002 "İş sağlığı ve güvenliği politikası (2024)" (Politika, İSG, HQ-KAL, 3, Yürürlükten kalktı, 01.02.2024, —, U01, 4402, 0/0); SP-TKS-011 "Pamuk iplik kalite şartnamesi" (Şartname, Üretim, TX-UR, 7, Yürürlükte, 15.09.2026→15.09.2027, U07, 4733, 22/29).
- Used by: qpanel, qdocs, qcr, qack.

### D.qrevs (screens5) — { qdocId: [[rev, effFrom, effTo, summary, releasedBy], …] }
- Only PR-KYS-001 (4 rows, see qdocs). Types: INT, date, date or "—", text, user name. Used by: qdocs.

### D.qdist (screens5) — { qdocId: [[type, who, ackRequired], …] }
- type ∈ {Rol, Birim (alt birimler dahil), Kullanıcı}; who text; ackRequired BOOLEAN. Only PR-KYS-001 (4 rows). Used by: qdocs.

### D.qcrs (5, screens5) — change requests
- id — "DDT-2026-0009"; doc — "PR-SAT-003" (FK qdocs); reason — "Mevzuat değişikliği" ∈ {Düzeltme, İyileştirme, Mevzuat değişikliği, Denetim bulgusu, Diğer}; prio — "Yüksek"/"Normal"; st — "Yeni" ∈ {Yeni, Kabul edildi, Reddedildi, Tamamlandı}; by — "U04"; at — "03.12.2026"; text — description; dec — "Malika Yusupova · 25.11.2026 · Revizyon başlatıldı" (optional decision text).
- Rows: DDT-2026-0009 PR-SAT-003 Mevzuat değişikliği Yüksek Yeni U04 03.12.2026 "Yeni kamu alımları yönetmeliğine göre teklif değerlendirme eşikleri güncellenmeli."; DDT-2026-0008 FR-KAL-021 İyileştirme Normal Yeni U10 01.12.2026 "Forma kök neden analizi (5 neden) alanı eklensin."; DDT-2026-0007 TL-URT-014 Denetim bulgusu Yüksek Kabul edildi U05 24.11.2026 "İç denetim bulgusu İD-26/14: kalıp temizliği adımı talimatta yok." dec "Malika Yusupova · 25.11.2026 · Revizyon başlatıldı"; DDT-2026-0006 PL-KAL-001 Düzeltme Normal Reddedildi U11 10.11.2026 "Politikada şirket unvanı eski yazılmış." dec "Dilshod Karimov · 11.11.2026 · Unvan zaten güncel, yanlış sürüm incelenmiş"; DDT-2026-0002 PR-KYS-001 İyileştirme Normal Tamamlandı U12 10.02.2026 "Elektronik onay ve süreli paylaşım kuralları prosedüre eklensin." dec "Rev.4 ile yürürlüğe girdi · 12.03.2026".
- Used by: qcr (qpanel KPI static).

### D.qacks (8, screens5) — [qdocId, rev, userName, dueDate, status, ackTime?]
- Rows: PR-SAT-003 6 Olga Smirnova 09.12.2026 Bekliyor; PR-SAT-003 6 Sardor Aliyev 09.12.2026 Bekliyor; PR-KYS-001 4 Bekzod Tursunov 19.03.2026 Gecikti; SP-TKS-011 7 Sergey Ivanov 22.09.2026 Gecikti; PL-KAL-001 5 Nilufar Saidova 08.01.2026 Onaylandı 06.01.2026 10:42; PL-KAL-001 5 Jasur Ergashev 08.01.2026 Onaylandı 07.01.2026 09:15; PR-KYS-001 4 Aziza Rakhimova 19.03.2026 Onaylandı 13.03.2026 16:03; SP-TKS-011 7 Elena Petrova 22.09.2026 Onaylandı 16.09.2026 11:30.
- Used by: qack.

### Screen-local data (not in DHDATA but needed)
- REPORTS (reports) – 8 report definitions (see reports).
- Review CH0 / PARAS / VERS / AUTH (review) – tracked changes, contract paragraphs, versions.
- MY (qpanel) – current user's pending read acknowledgements.
- Static lists: integrations (integ), share defaults (shareModal), doc comments/related/access (doc tabs), trackHtml events, timeline steps.

## Cross-screen behaviors

- **Global search** (shell input `#gsearch`, placeholder "Belge no, indeks değeri veya SAP nesnesi ara"): Enter → `DH.searchQ = value`, navigate to explorer; explorer copies it into "Belge no, başlık veya değer" and runs the free-text filter (doc id, title, objKey, all index values; case-insensitive, Turkish locale). The cabinets screen's "Klasörde ara" input does the same.
- **Badges:** menu item "Görevlerim" badge 7 (hard-coded; = D.tasks.length initially) and shell bar tasks icon (data-go="tasks") dot "7"; menu "Kalite paneli" badge 1 (hard-coded; corresponds to 1 pending read acknowledgement for the current user in MY). Not recalculated when tasks are decided.
- **Notifications:** shell bell icon with dot "3" → toast "3 yeni bildirim: 2 onay, 1 sertifika uyarısı". Avatar "DK" → toast "Oturum: Dilshod Karimov · Sistem yöneticisi" (logged-in user = U01). Business notifications implied in toasts: task assignment e-mail, SLA breach to manager, retention expiry 90 days before, comment @mention, share read receipt, folder follow, change-request decision, read-acknowledgement tasks/reminders.
- **Language switch:** shell select TR/EN/RU/UZ and login "Dil" select; stored in localStorage `dh-lang`; all texts translated via i18n dictionary (Turkish is the key language); user record has `lang`; config default language O'zbekcha; Uzbek → SAP standard texts in English (customer language Z1).
- **Navigation targets (data-go):** dash → upload, explorer, repos, reports, flows, doctypes, tasks, audit; tasks → doc-<no>, review; explorer → upload, doc-<no>; doc → explorer (crumb), cabinets, review, effective, doc-<no> (related); flows → designer, doc-<no>; org → users; roles → effective; users → effective; cabinets → cabtpl, upload, doc-<no>; shares → roles; review → cabinets (crumb); qpanel → qdocs, qcr, review; qdocs → doc-<no> (link), qcr (link), review. Shell tasks icon → tasks. Unknown route → dash.
- **Shared modals:** `DH.shareModal` "Paylaş" (tabs E-posta ile gönder / Süreli bağlantı / Kişi ile paylaş) used from doc ("E-posta ile gönder", "Süreli bağlantı"), cabinets ("Paylaş" for folders) and evrak ("E-posta ile gönder"). Other modals: "Okudum, anladım" (qpanel), "Yürürlüğe al" and "Yeni kayıt · Kontrollü dokümanlar" (qdocs), "Yeni kayıt · Değişiklik talepleri" (qcr), prototype-only "Taleplerim", "Mimari ve varsayımlar" (DH.arch), "Özellik haritası" (DH.features).
- **Shared fragments:** `DH.timeline(d)` (tasks + doc "Akış geçmişi"), `DH.pageHtml(d)` (tasks + doc preview), `DH.trackHtml(d)` (doc "Takip"), `DH.cabPathOf(docId)` (doc + cabinets), `DH.hasPerm` (roles + effective), `DH.effUser` (users → effective selected user).
- **Prototype strip (not production):** "PROTOTİP · bu şerit yayında yok", mode buttons "Giriş ekranı" / "Uygulama", "Özellik haritası", "Mimari ve varsayımlar", "Taleplerim"; and every screen's yellow "Değişiklik talebi" note box.

## Feature map

### DH.features — "Özellik haritası" (screens3.js), verbatim
Intro: "Piyasadaki belge yönetim ürünlerinde yaygın olan özellikler ve bu projedeki yeri. İstemediğinizi çıkarmak ya da öne almak için ilgili ekranın talep kutusuna yazın."
Status labels: 1 = "Prototipte" (green), 0 = "Birinci aşama" (blue/info), 2 = "Planlandı" (violet).

- **Belge yakalama**
  - Sürükle-bırak ve çoklu yükleme — Prototipte
  - SAP ArchiveLink ile otomatik gelen belgeler — Prototipte
  - Barkodlu toplu tarama, geç arşivleme — Prototipte
  - E-posta kutusundan içe aktarma — Birinci aşama
  - Toplu içe aktarma (CSV + dosyalar) — Birinci aşama
  - OCR ve otomatik indeks önerisi — Planlandı
  - Mobil tarama — Planlandı
- **Düzenleme ve sınıflandırma**
  - Şablonlu kabinet ve klasör yapısı — Prototipte
  - Belge türü ve indeks (üst veri) tanımları — Prototipte
  - Aynı belgenin birden çok klasörde görünmesi — Prototipte
  - Etiketler ve favoriler — Prototipte
  - İlişkili belgeler — Prototipte
  - Kayıtlı aramalar (sanal klasör) — Prototipte
- **Arama**
  - İndeks alanıyla koşullu arama — Prototipte
  - Genel arama çubuğu — Prototipte
  - Tam metin arama — Planlandı
  - Filtre özetleri (faset) — Birinci aşama
- **Sürüm ve iş birliği**
  - Sürüm geçmişi ve karşılaştırma — Prototipte
  - Online inceleme ve değişiklik izleme — Prototipte
  - Ara sürüm (v0.x) ve nihai sürüm (v1.0) — Prototipte
  - Belge takibi: şu an kimde, ne kadar süredir — Prototipte
  - Teslim al / teslim et (kilitleme) — Prototipte
  - Yorumlar ve @bahsetme — Prototipte
  - Belge üzerinde işaretleme — Planlandı
  - Office belgelerini tarayıcıda düzenleme — Planlandı
- **Süreç**
  - BPM akış tasarımcısı — Prototipte
  - Görev kutusu, vekâlet, SLA — Prototipte
  - Gelen-giden evrak ve havale — Prototipte
  - Giden yazı şablonları — Birinci aşama
  - Akış simülasyonu — Prototipte
- **Paylaşım**
  - E-posta ile gönderme — Prototipte
  - Süreli, parolalı bağlantı — Prototipte
  - Yalnız tarayıcıda görüntüleme — Prototipte
  - Filigran — Prototipte
  - Açılış günlüğü ve iptal — Prototipte
- **Güvenlik ve uyum**
  - Rol + sektör/birim kapsamı — Prototipte
  - Klasör yetkisi ve devralma — Prototipte
  - Alan düzeyinde kısıt — Prototipte
  - Gizlilik seviyesi — Prototipte
  - Denetim günlüğü — Prototipte
  - Saklama ve imha, hukuki kilit — Prototipte
  - Çöp kutusu — Prototipte
  - E-imza — Planlandı
- **Bildirim ve rapor**
  - Klasör/belge takibi — Prototipte
  - Süresi dolacak belge uyarıları — Prototipte
  - ECharts raporları ve abonelik — Prototipte
  - Outlook eklentisi — Planlandı

(Note: the quality module screens qpanel/qdocs/qcr/qack are not listed in DH.features.)

### DH.arch — "Mimari ve varsayımlar" (screens2.js)
Architecture diagram boxes (top → bottom): "Fiori Launchpad · tarayıcı" (TR · EN · RU · UZ) → "DocHub Fiori uygulaması" (UI5 · Fiori Elements · ECharts · SVG tuval) → "OData V4 · RAP servisi" (ZUI_DH_*) → group "ABAP (S/4HANA)" containing "Yetki" (ZCL_DH_AUTH + DCL), "İndeks ve arama" (ZDH_INDEX), "Akış motoru" (ZDH_WF_*), "ArchiveLink" (SCMS_* · TOA01) → below: "E-imza · OCR" (planlandı), "E-posta" (SAPconnect), "SAP iş nesneleri" (BKPF · VBAK · EKKO · PA), "SAP Content Server" (HTTP 0047 · 3 sunucu).

**Karar bekleyen konular** (verbatim):
1. **İndeksler nerede tutulacak?** — Önerim: belge kimliğine bağlı Z tablosu (ZDH_INDEX). Content Server yalnız dosya saklar; DMS sınıflandırması kullanılıyorsa ona da bağlanabiliriz.
2. **Akış motoru** — Önerim: kendi ABAP akış motorumuz (tasarımcıyla birebir uyumlu, lisans gerektirmez). Alternatifler: SAP Business Workflow ya da SAP Build Process Automation (BTP lisansı).
3. **Organizasyon kaynağı** — SAP İK organizasyon yönetimi (PA/OM) kullanılıyor mu? Kullanılmıyorsa sektör ve birimleri uygulamada yönetiriz.
4. **SAP sürümü** — Filo projesi gibi S/4HANA ve RAP varsaydım. ECC ise OData SEGW ile yapılır.
5. **Online belge düzenleyici** — Sözleşme incelemesi için tarayıcı içi düzenleyici: kurum içi OnlyOffice / Collabora mı, Microsoft 365 mi? Değişiklik izleme her ikisinde de korunur.
6. **E-imza sağlayıcısı** — E-IMZO (Özbekistan) mı, Türkiye e-imza mı, ikisi birden mi?
7. **Mevcut belgeler** — Bugün Content Server'daki belgelerin indeks bilgisi nerede (TOA01, OAOR, Excel)? İlk yükleme bu kaynaktan yapılır.

### SAP object names referenced by the prototype (collected)
ZDH_INDEX, ZDH_ORG, ZDH_AUDIT, ZDH_CONFIG, ZDH_INT_CFG, ZDH_FOLDER, ZDH_FOLDER_DOC, ZDH_CAB_TPL, ZDH_CAB_LVL, ZDH_REG, ZDH_SHARE, ZDH_DOC_VER, ZDH_DOC_CHG, ZDH_QDOC, ZDH_QACK, ZDH_CTR (SAP object type for legal contracts), ZDH_WF_*, ZCL_DH_AUTH (=>EXPLAIN), ZCL_DH_QDM, ZR_DH_QDoc, ZR_DH_QCr, ZR_DH_QAck, ZUI_DH_* (OData V4 RAP service); standard: TOA01–TOA03, OAC0, OAC2/OAC3, OAOR, SCMS_*, STRUST, ARCHIV_CONNECTION_INSERT, BAPI_INCOMINGINVOICE_CREATE, BAPI_ACC_DOCUMENT_POST, FB03, SAPconnect, SAP VSI, T001, VBAK, EKKO, EKPO, BKPF, BSEG, LFA1, T012K, PA0001, PA0008, PROJ, DRAW, KNA1, BUS2012, PREL.
