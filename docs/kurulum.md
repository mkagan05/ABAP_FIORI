# DocHub Aşama 1 — Kurulum ve kabul testi

Bu belge, kodu sisteme almaktan iki kullanıcıyla kabul testine kadar sırayla izlenir. Her adımın sonunda "Tamam sayılır" satırı vardır. O satır sağlanmadan bir sonraki adıma geçmeyin.

**Mimari.** İki sistem vardır:
- **Arka uç:** S/4HANA 2022, SAP_BASIS 7.57. ABAP kodu, CDS, RAP ve OData V4 servis bağlaması burada durur.
- **Ön uç:** Fiori/Gateway hub, SAP_UI 7.57. UI5 uygulamaları, Launchpad içeriği ve OData V4 servis grubu yayını burada durur.

Sistem bilgileri `docs/sistem-bilgileri.md` içindedir.

**Tek seferlik kurulum** için `docs/toplu-kurulum.md` kontrol listesini izleyin: tüm aşamaları bağımlılık sırasıyla bir kez geçer ve buradaki bölümlere bağlanır. Bu belge aşama aşama ayrıntıdır.

**Güvenlik kuralı.** Parola, kullanıcı şifresi ve sertifika anahtarı bu depoya ve bu belgeye yazılmaz. RFC hedefleri SM59'da, sertifikalar STRUST'ta, dağıtım kullanıcısının parolası dağıtım anında girilir.

| # | Adım | Sistem | Kim |
| --- | --- | --- | --- |
| 1 | abapGit ile kodu çekme | Arka uç | Geliştirici |
| 2 | Etkinleştirme | Arka uç | Geliştirici |
| 3 | İlk değerler: `ZDH_SETUP` | Arka uç | Geliştirici |
| 4 | Servis bağlaması ve yayın | Arka uç + ön uç | Geliştirici / Basis |
| 5 | Yetki rolleri (PFCG) | Arka uç + ön uç | Yetki yöneticisi |
| 6 | UI dağıtımı | Ön uç | Geliştirici |
| 7 | Launchpad içeriği | Ön uç | Geliştirici / Basis |
| 8 | Content Server deposu (bilgiler gelince) | Arka uç | Basis |
| 9 | Kabul testi | Ön uç (tarayıcı) | İki test kullanıcısı |
| 10 | Gösterge paneli ve raporlar (M1) | Arka uç + ön uç | Geliştirici / Basis |

---

## 1. abapGit ile kodu çekme (arka uç)

1. Paket `ZDOCHUB` yoksa SE80 ya da SE21'de oluşturun:
   - Yazılım bileşeni `HOME`.
   - Taşıma katmanı: sisteminizin Z katmanı.
2. abapGit'i açın (ZABAPGIT raporu ya da abapGit for SAP BTP/ADT eklentisi) ve **New Online** seçin:
   - Repository: `https://github.com/mkagan05/ABAP_FIORI`
   - Branch: `claude/asama1-cekirdek` (birleştirildiyse `main`)
   - Package: `ZDOCHUB`
   - Folder logic: `PREFIX`. Sekiz alt paket `abap/src/` altındaki `core`, `doc`, `admin`, `rpt`, `wf`, `collab`, `reg`, `qm` klasörlerinden gelir.
3. **Pull** ile nesneleri alın ve taşıma isteğini seçin.

Depo özel ise abapGit kimlik doğrulaması sorar. GitHub kişisel erişim belirtecini yalnız o pencereye girin; hiçbir yere kaydetmeyin.

**Tamam sayılır:** abapGit listesinde kırmızı (eksik) nesne yok.

## 2. Etkinleştirme

abapGit çekerken toplu etkinleştirme yapar. Kalan etkin olmayan nesneler için SE80'de `ZDOCHUB` → **Etkin olmayan nesneler** (`Ctrl+F3`) ile hepsini birlikte etkinleştirin.

Bağımlılıklar şu sırayı gerektirir. abapGit genelde kendisi halleder; takılırsa aynı sırayla elle etkinleştirin:

1. Etki alanları ve veri öğeleri (`ZDH_*` DOMA/DTEL)
2. Tablolar. **Draft tabloları** (`ZDH_*_D`) etkin tablolarla birlikte gelir. `SYCH_BDL_DRAFT_ADMIN_INC` standarttır.
3. Mesaj sınıfı `ZDH` ve yetki nesnesi `ZDH_APP`
4. CDS görünümleri: `ZI_` → `ZR_` → `ZC_`, sonra DCL, sonra DDLX
5. Davranış tanımları (BDEF): `ZR_` → `ZC_`, sonra davranış havuzları (`ZBP_R_DH_*`)
6. Servis tanımı `ZUI_DH_MAIN`

Draft ve büyük nesne (LOB) özellikleri SP 0001'de SAP notu isteyebilir (spec §12). Bir BDEF "draft" ya da "total etag" hatası verirse hata metnini not edin. Hata SAP notuyla mı, kodla mı çözülecek, birlikte bakarız.

**ABAP Unit:** SE80'de `ZDOCHUB` → sağ tık → **Çalıştır → Birim testleri** (`Ctrl+Shift+F10`).

**Tamam sayılır:**
- Etkin olmayan nesne yok.
- ABAP Unit testlerinin hepsi yeşil. Content Server sınıfı `ZCL_DH_STORAGE_CS` birim testi içermez; o 8. adımda denenir.

## 3. İlk değerler: `ZDH_SETUP` (arka uç)

SE38 → `ZDH_SETUP`. Rapor yalnız eksik olanı yazar ve var olan değeri değiştirmez. Tekrar çalıştırmak güvenlidir.

1. Önce **Test run** işaretli çalıştırın. Rapor yazacaklarını listeler, kaydetmez.
2. İşareti kaldırıp yeniden çalıştırın.

| Ne | Değer |
| --- | --- |
| `ZDH_CONFIG` `MAX_FILE_MB` | `100` |
| `ZDH_CONFIG` `ALLOWED_EXTENSIONS` | `pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg` |
| `ZDH_CONFIG` `TRASH_DAYS` | `30` |
| `ZDH_REPO` `ZD` | Veritabanı saklama (`DB`). Yalnız üretim dışı istemcide açılır. |

Raporu çalıştırmak için `ZDH_APP` ACTVT `02` yetkisi gerekir.

İstemci SCC4'te üretim (`P`) olarak işaretliyse `ZD` deposu açılmaz. Üretimde yalnız Content Server deposu kullanılır (8. adım).

**Tamam sayılır:** SE16'da `ZDH_CONFIG` tablosunda en az bu 3 satır var (sonraki aşamaların anahtarları da yazılır, §14.3, §19.3); geliştirme istemcisinde `ZDH_REPO` tablosunda `ZD` satırı var.

## 4. Servis bağlaması ve yayın

### 4.1 Arka uç: servis bağlaması

Bağlamalar abapGit ile gelir (`abap/src/*/zui_dh_*_o4.srvb.xml`). Pull'dan sonra etkin olduklarını denetleyin. abapGit oluşturamazsa ADT (Eclipse) ile elle yapın:

1. `ZUI_DH_MAIN` servis tanımında sağ tık → **New Service Binding**.
2. Alanları doldurun:
   - Ad: `ZUI_DH_MAIN_O4`
   - Tür: **OData V4 - UI**
   - Paket: `ZDOCHUB_DOC` (servis tanımıyla aynı)
3. Bağlamayı etkinleştirin.
4. Hub mimarisinde servis ön uçta yayınlanır (4.2). Arka uçta **Publish** yalnız yerel denemeyi açar.

Uygulamaların beklediği adres şudur:

```
/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/
```

### 4.2 Ön uç (hub): servis grubu yayını

1. **Sistem takma adı.** `/IWFND/V4_ADMIN` → **Routing Configuration** ile arka uca giden bir takma ad oluşturun (ör. `S4_DOCHUB`).
   - Takma ad, SM59'daki arka uç RFC hedefini kullanır.
   - Hedefin kimlik bilgileri SM59'da durur, bu depoda değil.
   - Takma ad zaten varsa onu kullanın.
2. **Yayın.** `/IWFND/V4_ADMIN` → **Publish Service Groups** adımlarını izleyin:
   1. Takma adı seçin.
   2. `ZUI_DH_MAIN_O4` grubunu bulun ve yayınlayın.
   3. Taşıma isteğini ve paketi (`ZDOCHUB` ya da ön uç Z paketi) seçin.
3. **Deneme.** Tarayıcıda şu adresi açın:

   ```
   https://<ön-uç>/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/$metadata
   ```

**Tamam sayılır:**
- `$metadata` açılıyor.
- İçinde `Document`, `SearchResult`, `DocType` ve `Repo` varlık kümeleri var.
- Yönetim varlıklarında `IsActiveEntity` alanı var. Bu, draft'ın çalıştığını gösterir.

**Kontrol noktası C notu:** Bu `$metadata` dosyasını bana gönderin. Sahte servislerle karşılaştırırım:
- `ui/zdh.explorer/webapp/localService/metadata.xml`
- `ui/zdh.admin/webapp/localService/metadata.xml`

## 5. Yetki rolleri (PFCG)

DocHub'da iki rol vardır: `ZDH_USER` (kullanıcı) ve `ZDH_ADMIN` (yönetici). Her rol hem arka uçta hem ön uçta aynı adla oluşturulur.

**Yetki nesnesi `ZDH_APP`.** Tek alanı vardır: `ACTVT`.

| ACTVT | Anlamı |
| --- | --- |
| `16` | DocHub'ı kullan (arama, yükleme, kabinet) |
| `02` | Yönet: yönetim ekranları, denetim ve KVKK günlükleri, `ZDH_SETUP` |

**Belge erişimi PFCG'den gelmez.** Bir kullanıcının hangi belgeyi göreceğini DocHub'ın kendi tabloları belirler:
- Yönetim → **Rol atamaları**: kullanıcı × rol × birim
- Belge türü izinleri
- Klasör kuralları

DCL bu tabloları okur. PFCG yalnız "uygulamaya girebilir mi" sorusunu yanıtlar.

### 5.1 Arka uç rolleri

| Rol | Menü (Yetki varsayılanı) | Yetkiler |
| --- | --- | --- |
| `ZDH_USER` | **SAP Gateway OData V4 Backend Service Group and Assignments** (`G4BA`) → altı grup: `ZUI_DH_MAIN_O4`, `ZUI_DH_RPT_O4`, `ZUI_DH_WF_O4`, `ZUI_DH_COLLAB_O4`, `ZUI_DH_REG_O4`, `ZUI_DH_QM_O4` | `ZDH_APP` ACTVT `16` |
| `ZDH_ADMIN` | `ZDH_USER` ile aynı | `ZDH_APP` ACTVT `02`, `16` |

Menüdeki öğe `S_SERVICE` yetkisini kendisi üretir.

### 5.2 Ön uç rolleri

| Rol | Menü | Ek |
| --- | --- | --- |
| `ZDH_USER` | Katalog `ZDH_CATALOG_USER` ve grup `ZDH_GROUP_USER` | V4 başlatma yetkisi elle: **Authorizations** → `S_START` (`R3TR` / `G4BA` / `ZUI_DH_*`). Menüdeki `IWSG` yalnız V2 servislerini listeler; V4 grupları orada çıkmaz. |
| `ZDH_ADMIN` | Ek olarak katalog `ZDH_CATALOG_ADMIN` ve grup `ZDH_GROUP_ADMIN` | Aynı |

V4'te başlatma denetimi `S_SERVICE` değil `S_START`'tır (SAP Help: OData V4 yetkilendirme). 403 alınırsa o kullanıcıyla SU53 çıktısını iletin.

**Test kullanıcıları:**

| Kullanıcı | Arka uç ve ön uç rolü | DocHub rol ataması |
| --- | --- | --- |
| `DH_TEST_A` (yetkili) | Her iki sistemde `ZDH_ADMIN` | Kendi birimine bir DocHub rol ataması (Yönetim → Rol atamaları) |
| `DH_TEST_B` (yetkisiz) | Her iki sistemde `ZDH_USER` | Yok |

**Tamam sayılır:** Rollerin kullanıcı karşılaştırması yeşil (PFCG → **User Comparison**).

### Yerel canlı önizleme (dağıtımdan önce)

Arayüz bilgisayarınızda çalışır, veri ön uç hub'daki gerçek servislerden gelir (`ui/zdh.main/ui5-live.yaml`, `test/middleware/liveProxy.js`).

```powershell
cd ui; npm ci
cd zdh.main
$env:DOCHUB_ABAP_URL = "https://<ön-uç>:<port>"   # tarayıcıda Fiori'yi açtığınız adres
$env:DOCHUB_ABAP_CLIENT = "100"
npm run start:live
```

- Tarayıcı SAP giriş penceresini açar; kullanıcı adı ve parola yalnız SAP'ye gider, hiçbir dosyaya yazılmaz.
- Adres sertifikadaki adla verilir: tam alan adı (ör. `https://<sunucu>.aksa.com:44300`); kısa adla `Hostname/IP does not match certificate's altnames` alınır.
- `unable to verify the first certificate` hatasında Node'a Windows sertifika deposunu kullandırın (Node 22.15+): `$env:NODE_OPTIONS = "--use-system-ca"`. Olmazsa kök/ara sertifikayı PEM olarak dışa aktarıp `$env:NODE_EXTRA_CA_CERTS = "C:\yol\sirket-ca.crt"` verin (TLS doğrulaması kapatılmaz).
- Dil: adrese `?sap-language=TR` ekleyin ya da üst çubuktan seçin (arka uçta kişisel tercih olarak saklanır).
- Sahte verilerle çalışmak için eski komut: `npm start`.

## 6. UI dağıtımı (ön uç)

Ön uca beş UI5 projesi dağıtılır. Kütüphane önce gelir. Kullanıcılar yalnız **DocHub ana uygulamasını** (`zdh.main`) açar: sol menüdeki her ekran (belge gezgini, kabinetler, yükleme, yapılandırma, yetkilendirme, çöp kutusu, ayarlar) bu uygulamanın içinde açılır; diğer dört proje ona iç içe bileşen olarak yüklenir.

Eski `zdh.cabinet` (`ZDH_CABINET`) kaldırıldı; Kabinetler ekranı artık ana uygulamanın içindedir (M7d). Daha önce dağıtıldıysa `/UI5/UI5_REPOSITORY_LOAD` ile silinebilir.

| Proje | BSP uygulaması (UI5 deposu) | Uygulama kimliği |
| --- | --- | --- |
| `ui/zdh.lib` | `ZDH_LIB` | `zdh.lib` (kütüphane) |
| `ui/zdh.explorer` | `ZDH_EXPLORER` | `zdh.explorer` |
| `ui/zdh.upload` | `ZDH_UPLOAD` | `zdh.upload` |
| `ui/zdh.admin` | `ZDH_ADMIN` | `zdh.admin` |
| `ui/zdh.main` | `ZDH_MAIN` | `zdh.main` (ana uygulama, sol menü) |

### Yol A: `npm run deploy` (Fiori araçlarının dağıtıcısı)

Ayarlar her projenin `ui5-deploy.yaml` dosyasındadır. Ortam değişkenleri dağıtımı yapan kişinin terminalinde ayarlanır. Kullanıcı adı ve parolayı araç dağıtım sırasında sorar.

```bash
cd ui
npm ci
npm i -D @sap/ux-ui5-tooling --workspaces   # bir kez; beş projenin her birine eklenir (UI5 CLI görevi projenin kendi package.json'ından bulur)
export DOCHUB_ABAP_URL=https://<ön-uç>:<port>
export DOCHUB_ABAP_CLIENT=<istemci>
export DOCHUB_TRANSPORT=<taşıma isteği>
for p in zdh.lib zdh.explorer zdh.upload zdh.admin zdh.main; do (cd $p && npm run deploy); done
```

### Yol B: `/UI5/UI5_REPOSITORY_LOAD` (ek araç gerekmez)

1. Her proje için derleme yapın:

   ```bash
   cd ui/<proje>
   npx ui5 build --clean-dest
   ```

2. Yüklenecek klasör: dört uygulamada `dist`; **`zdh.lib` için `dist/resources/zdh/lib`** (kitaplık derlemesi `library.js` dosyasını bu alt klasöre yazar; `dist` kökü yüklenirse `…/zdh_lib/library.js` bulunamaz ve hiçbir uygulama açılmaz).
3. Ön uçta SE38 → `/UI5/UI5_REPOSITORY_LOAD` raporunu çalıştırın (klasörden yükler; ZIP dosyasından yüklemek için `/UI5/UI5_REPOSITORY_LOAD_HTTP`; sistemde hangisi varsa):
   - Ad: tablodaki BSP adı
   - Paket: `ZDOCHUB`
   - Taşıma isteğinizi seçin
   - Yükleme kaynağı: 2. adımdaki klasör (ya da onun ZIP'i)
4. Her yüklemeden sonra `/UI5/APP_INDEX_CALCULATE` raporunu çalıştırın. Uygulamaların `zdh.lib`'i, ana uygulamanın da iç içe açtığı üç uygulamayı bulması bu indekse bağlıdır. (İndeks bulamazsa ana uygulama `/sap/bc/ui5_ui5/sap/zdh_<ad>` yollarını kendisi dener; BSP adlarını değiştirmeyin.)

**Tamam sayılır:**
- SICF'te `/sap/bc/ui5_ui5/sap/zdh_main`, `/sap/bc/ui5_ui5/sap/zdh_explorer` (ve diğer üçü) etkin.
- `https://<ön-uç>/sap/bc/ui5_ui5/sap/zdh_lib/library.js` dosyası açılıyor.

## 7. Launchpad içeriği (ön uç)

### 7.1 Anlamsal nesneler

`/UI2/SEMOBJ` ile dört anlamsal nesne oluşturun:
- `DocHub` (ana uygulama — kullanıcıların açtığı tek döşeme)
- `DocHubDocument`
- `DocHubAdmin`
- `DocHubUserPref`

### 7.2 Kataloglar

`/UI2/FLPD_CUST` → **Catalogs** → yeni katalog. Her katalogda önce **Target Mapping**, sonra **Tile** oluşturun.

**Target Mapping alanları:**
- Application Type: **SAPUI5 Fiori App**
- URL: `/sap/bc/ui5_ui5/sap/<bsp küçük harf>`
- ID: uygulama kimliği
- Device types: hepsi

**`ZDH_CATALOG_USER` — DocHub:**

Kullanıcıya görünen **tek döşeme** `DocHub-manage`'dir. Aşağıdaki diğer eşlemeler döşemesiz bırakılabilir: eski bağlantılar (`#DocHubDocument-display?DocId=…`) ve tek başına açılış için durur. Yönetim menüsü ana uygulamada yalnız `ZDH_APP` ACTVT 02 yetkisi olanlara görünür (`AdminCheck` görünümü); asıl yetki yine arka uçta denetlenir.

| Anlamsal nesne - eylem | Uygulama kimliği / BSP | Döşeme başlığı |
| --- | --- | --- |
| `DocHub-manage` | `zdh.main` / `ZDH_MAIN` | **DocHub** (alt başlık: İçerik yönetimi) |
| `DocHubDocument-search` | `zdh.explorer` / `ZDH_EXPLORER` | Belge Gezgini |
| `DocHubDocument-display` | `zdh.explorer` / `ZDH_EXPLORER` | Döşeme yok. Parametre `DocId`; **Allow additional parameters** işaretli. |
| `DocHubDocument-upload` | `zdh.upload` / `ZDH_UPLOAD` | Belge Yükle. Parametre `Folder` isteğe bağlı. |
| `DocHubUserPref-manage` | `zdh.admin` / `ZDH_ADMIN` | Dilim. Parametre `page=UserPref` (varsayılan değer). |

**`ZDH_CATALOG_ADMIN` — DocHub yönetim:**

| Anlamsal nesne - eylem | Uygulama kimliği / BSP | Döşeme başlığı |
| --- | --- | --- |
| `DocHubAdmin-manage` | `zdh.admin` / `ZDH_ADMIN` | DocHub Yapılandırma |

Döşeme başlıkları Launchpad'de katalog dilinde görünür. Uygulamanın içi kullanıcının DocHub dil tercihiyle açılır.

### 7.3 Gruplar

`/UI2/FLPD_CUST` → **Groups**:
- `ZDH_GROUP_USER`: **DocHub** döşemesi (`DocHub-manage`). Tablodaki öbür döşemeler isteğe bağlıdır; tüm ekranlar DocHub'ın içinde açılır.
- `ZDH_GROUP_ADMIN`: yönetim döşemesi

SAP_UI 7.57'de alanlar ve sayfalar (`/UI2/FLP_CUS_CONF` → Spaces and Pages) da kullanılabilir. Gruplar plana uygun olan yoldur. Hangisini seçeceğinize kurum standardınız karar verir.

### 7.4 Rollere bağlama

PFCG'de ön uç rollerinin menüsüne katalog ve grubu ekleyin (5.2).

**Tamam sayılır:** `DH_TEST_A` Launchpad'de **DocHub** ve **DocHub Yapılandırma** döşemelerini görüyor; `DH_TEST_B` yalnız **DocHub**'ı görüyor (yönetim menüsü de yok).

## 8. Content Server deposu

Bilgiler `docs/sistem-bilgileri.md` "Content Server" bölümündedir (geliştirme `http://10.34.23.33:1090/sapcs`, üretim `http://10.34.23.32:1090/sapcs`, depo `ZTEST`). Kod parametriktir; yalnız tablolar dolar.

1. **Basis, arka uçta:** OAC0'da HTTP Content Server deposu tanımlanır (yapıldı: `ZTEST`).
   - Depo kimliği en çok 10 karakterdir (ör. `ZTEST`).
   - Sunucu adresi ve portu girilir.
   - Gerekiyorsa sertifika STRUST'a eklenir.
   - CSADMIN ile bağlantı sınanır.
2. **DocHub Yapılandırma → Depolar:**
   - Yeni depo oluşturun. **Depo kimliği OAC0'daki kimlikle aynı olmalı.**
   - Saklama türü: `CS`. Etkin: evet.
3. **DocHub Yapılandırma → Belge türleri:**
   - Kullanılacak türlerde **Depo** alanını bu depo yapın.
   - Düzenle → Kaydet.
4. 9. adımdaki kabul testini bu depoya bağlı bir belge türüyle tekrarlayın.

Üretim istemcisinde `DB` saklamalı depo kaydedilemez (mesaj `022`). Yönetim ekranı DB seçildiğinde bunu zaten uyarı olarak gösterir.

## 9. Kabul testi (spec §11)

Hazırlık için `DH_TEST_A` ile DocHub Yapılandırma'da şunları yapın. Her kaydı **Düzenle → Kaydet** ile tamamlayın; yönetim ekranları taslaklıdır.

1. **Birimler:** bir birim (ör. `MERKEZ`).
2. **Roller:** bir rol. `FATURA` türü için **görüntüle, yükle, sürüm, sil** izinlerini verin.
3. **Rol atamaları:** `DH_TEST_A` × bu rol × `MERKEZ`.
4. **Belge türleri:** `FATURA`.
   - Depo: `ZD` (ya da `CS`).
   - İndeks alanları: `VENDOR` (zorunlu, aranabilir, faset) ve `CITY`.
   - Mükerrer anahtarı: `VENDOR`.
   - Metinler: TR/EN/RU/UZ.
5. **Kabinet:** bir klasör.

**Yetkili kullanıcı `DH_TEST_A`:**

| # | Adım | Beklenen |
| --- | --- | --- |
| A1 | **Belge Yükle**: `FATURA`, klasör seçili, iki PDF, `VENDOR=ACME` | İki satır "yüklendi". Belge kimlikleri bağlantılı. |
| A2 | Aynı dosyayı aynı `VENDOR` ile tekrar yükle | Mükerrer penceresi açılır, eşleşen belge bağlantıyla görünür. Gerekçe yazmadan devam edilemez. Gerekçeyle devam edince yüklenir. |
| A3 | **Kabinetler** (ana uygulamanın menüsünde): klasörü seç | Belgeler tabloda görünür. Ağaç haritası klasör boyutunu gösterir. |
| A4 | **Belge Gezgini**: `ACME` ile ara | Sonuçlar gelir. Faset panelinde `FATURA` ve `VENDOR` sayıları doğrudur. Faset tıklanınca süzülür. |
| A5 | Bir belgeyi aç | Önizleme (PDF) görünür. Sürüm 1 listelenir. |
| A6 | **Yeni sürüm** yükle | Sürüm 2 güncel olur. Önizleme yeni dosyayı gösterir. |
| A7 | Belgeyi **çöp kutusuna** taşı, sonra geri al | Arama sonucundan çıkar. Gezginde **Filtreleri uyarla → Durum = T** ile çöp kutusunda görünür. Geri alınca geri gelir. |
| A8 | DocHub Yapılandırma → **Denetim günlüğü** | A1–A7 adımları (yükleme, mükerrer gerekçesi, sürüm, çöp kutusu) zaman sırasıyla listelenir. |
| A9 | (Tür KVKK işaretliyse) **KVKK erişim günlüğü** | A5'teki açma ve önizleme satırları var. |
| A10 | **Dilim** döşemesi: dili `ru` yap, uygulamaları yeniden aç | Arayüz Rusça. Belge türü adları RU metinle görünür. |

**Yetkisiz kullanıcı `DH_TEST_B`** (aynı adımlar):

| # | Adım | Beklenen |
| --- | --- | --- |
| B1 | Launchpad | DocHub Yapılandırma döşemesi yok. |
| B2 | Belge Gezgini: `ACME` ile ara | Sonuç yok (DCL). Faset sayıları 0. |
| B3 | A1'deki belgenin bağlantısını doğrudan aç (`#DocHubDocument-display?DocId=…`) | Belge açılmaz ("bulunamadı" ya da yetki mesajı). Önizleme ve indirme yok. |
| B4 | Belge Yükle: `FATURA` | Yükleme reddedilir (mesaj `040`, yetki yok). |
| B5 | A2'deki dosyayla mükerrer kontrolü | "Erişiminiz olmayan benzer bir belge var." Ad ve kimlik gösterilmez. |
| B6 | Yönetim adresini elle aç (`#DocHubAdmin-manage`) | Listeler boş ya da yetki mesajı. Kaydetme `040` ile reddedilir. |

Kabul sonucunu bu iki tabloya ✔/✘ yazarak bana iletin. ✘ olan satırlar için ekran görüntüsü ile `/IWFND/ERROR_LOG` (ön uç) ya da `/IWBEP/ERROR_LOG` (arka uç) kaydını ekleyin.

---

## 10. Gösterge paneli ve raporlar (M1)

Kod `ZDOCHUB_RPT` paketindedir (abapGit alt klasörü `rpt`). 1–7. adımlar yapılmışsa abapGit çekişi bu paketi de getirir.

### 10.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_RPT` içindeki nesneleri etkinleştirin. Sıra sorun çıkarırsa önce tablolar (`ZDH_KPI_SNAP`, `ZDH_DASH`, `ZDH_RPT_SUB`), sonra CDS, sonra davranış tanımları.
2. ABAP Unit çalıştırın: `ZCL_DH_KPI`, `ZCL_DH_REPORT`, `ZCL_DH_MAIL`.

**Tamam sayılır:** üç sınıfın testleri yeşil.

### 10.2 Servis bağlaması

4\. adımdaki yolu izleyin, yalnız adlar farklıdır:

| Alan | Değer |
| --- | --- |
| Servis tanımı | `ZUI_DH_RPT` |
| Bağlama adı | `ZUI_DH_RPT_O4` |
| Tür | OData V4 - UI |
| Paket | `ZDOCHUB_RPT` |

Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile `ZUI_DH_RPT_O4` grubunu aynı sistem takma adıyla yayınlayın. Uygulamanın beklediği adres:

```
/sap/opu/odata4/sap/zui_dh_rpt_o4/srvd/sap/zui_dh_rpt/0001/
```

**Tamam sayılır:** `$metadata` açılıyor; içinde `KpiSnap`, `RecentActivity`, `RptVolume` … `RptSecurity`, `Dash`, `ReportSub` varlık kümeleri var.

### 10.3 Yapılandırma değerleri (`ZDH_CONFIG`)

DocHub Yapılandırma → Ayarlar ekranından girin (Düzenle → Kaydet).

| Anahtar | Örnek | Anlamı |
| --- | --- | --- |
| `APP_URL` | `https://<ön-uç>/sap/bc/ui2/flp#DocHub-manage&/` | Abonelik e-postasındaki bağlantının ön eki. Rota öncesine kadar tam adres; `&/` ile biter. Mutlaka girin: boşsa bağlantı göreli kalır ve e-postadan açılmaz. |
| `STORAGE_CAP_GB` | `3000` | Depolama raporundaki kapasite çizgisi (GB). Boşsa çizgi çizilmez. |

### 10.4 Arka plan işleri (SM36)

| İş | Program | Zaman | Not |
| --- | --- | --- | --- |
| `ZDH_KPI_JOB` | `ZDH_KPI_JOB` | Her gün 02:00 | Panel KPI görüntüsünü (`ZDH_KPI_SNAP`) yazar. İlk kurulumda bir kez elle çalıştırın, yoksa panel kutucukları boş kalır. Değişkende (variant) **tarih boş** bırakılır: boşsa iş çalıştığı günü kullanır; tarih yazılırsa her gece aynı günün görüntüsü yazılır. |
| `ZDH_RPT_JOB` | `ZDH_RPT_JOB` | Her saat başı | Rapor aboneliklerini gönderir. Gün/saat sistem saat diliminde eşleşir; rapor alıcının yetkisi, dili (SU01) ve saat dilimiyle hesaplanır. `P_TEST` işaretliyse gönderim yapmaz, yalnız o saatte gönderilecek abonelikleri listeler. |

İşin kullanıcısı bir sistem kullanıcısıdır; parolası bu belgeye yazılmaz.

### 10.5 E-posta ön koşulu (SAPconnect)

Abonelikler `CL_BCS` ile gönderilir. Basis, SCOT'ta SMTP düğümünü tanımlamış ve SOST'ta gönderim işini planlamış olmalıdır. Alıcının e-posta adresi SU01'den okunur; adresi olmayan kullanıcıya gönderim yapılmaz ve iş listesine `ZDH/069` mesajı yazılır.

### 10.6 Ön uç

UI dağıtımını (6. adım) yeniden yapın; `zdh.main` artık rapor servisini ve `sap.ui.export`, `sap.f`, `sap.ui.layout` kütüphanelerini kullanır.

### 10.7 Kontrol

1. FLP → DocHub: açılış sayfası Gösterge paneli. KPI kutucukları dolu (`ZDH_KPI_JOB` çalıştıysa).
2. **Kartlar** ile bir kartı gizleyin → **Düzeni kaydet** → sayfayı yenileyin: kart gizli kalır.
3. Raporlar → her rapor açılıyor; **Excel** dosya indiriyor.
4. Bir rapora **Abone ol** (gün ve saat olarak bugünü ve içinde bulunulan saati seçin) → aynı saat içinde `ZDH_RPT_JOB`'ı `P_TEST` işaretli çalıştırın: abonelik konusuyla listede görünür.
5. Yönetici olmayan kullanıcıda “Kullanıcı etkinliği” ve “Erişim reddi ve güvenlik” raporları listede yok.

## 11. Onay akışları (M2)

Kod `ZDOCHUB_WF` paketindedir (abapGit alt klasörü `wf`). 1–10. adımlar yapılmışsa abapGit çekişi bu paketi de getirir.

### 11.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_WF` içindeki nesneleri etkinleştirin. Sıra sorun çıkarırsa önce veri öğeleri ve tablolar (`ZDH_WF`, `ZDH_WFT`, `ZDH_WF_STEP`, `ZDH_WF_EDGE`, `ZDH_WF_INST`, `ZDH_WF_TASK`, `ZDH_WF_LOG`, `ZDH_SUBST`), sonra CDS, sonra davranış tanımları ve servis tanımı `ZUI_DH_WF`.
2. `ZDOCHUB_DOC` içindeki `ZR_DH_Document` ve `ZC_DH_Document`'ı yeniden etkinleştirin: belge artık türünün akışını (`WfId`) taşır.
3. `ZDOCHUB_RPT` içindeki `ZC_DH_RptSla`, `ZCL_DH_KPI`, `ZCL_DH_REPORT`, `ZCL_DH_Q_REPORT` ve `ZUI_DH_RPT`'yi yeniden etkinleştirin (SLA raporu, bekleyen onay ve SLA KPI'ları).
4. ABAP Unit çalıştırın: `ZCL_DH_WF_*` sınıfları, `ZBP_R_DH_FLOW`, `ZBP_R_DH_FLOWINSTANCE`, `ZBP_R_DH_TASK`, ayrıca `ZCL_DH_KPI` ve `ZCL_DH_REPORT` (`ZBP_R_DH_SUBST` birim testi içermez).

**Tamam sayılır:** tüm testler yeşil.

### 11.2 Servis bağlaması

4\. adımdaki yolu izleyin:

| Alan | Değer |
| --- | --- |
| Servis tanımı | `ZUI_DH_WF` |
| Bağlama adı | `ZUI_DH_WF_O4` |
| Tür | OData V4 - UI |
| Paket | `ZDOCHUB_WF` |

Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile `ZUI_DH_WF_O4` grubunu yayınlayın. Uygulamanın beklediği adres:

```
/sap/opu/odata4/sap/zui_dh_wf_o4/srvd/sap/zui_dh_wf/0001/
```

Hem `zdh.main` hem `zdh.explorer` (belge sayfasındaki **Akış başlat**) bu adresi kullanır.

**Tamam sayılır:** `$metadata` açılıyor; içinde `Flow`, `FlowInstance`, `Task`, `WfLog`, `Subst`, `FlowKpi`, `FlowBottleneck`, `FlowDaily` varlık kümeleri var.

### 11.3 Ana veriler

1. **Birim yöneticileri.** DocHub Yapılandırma → Organizasyon ekranında her birimin **Yönetici** alanına SAP kullanıcısını girin. “Belgenin birimi yöneticisi” atamaları, SLA aşımında yöneticiye bildirim/devir ve vekâlet zinciri bu alanı kullanır. Yöneticisi boş birimde ilgili adım hata iletisiyle durur; akış izleme ekranından **Yeniden ata** ile kişi verilir.
2. **E-posta.** Görev atama ve SLA aşımı bildirimleri `CL_BCS` ile gider; 10.5'teki SAPconnect ön koşulu geçerlidir. Bildirimdeki bağlantı `ZDH_CONFIG` `APP_URL` değerinden kurulur (10.3).

### 11.4 İlk akış

1. DocHub → Akış tasarımcısı → **Yeni akış**: kimlik (ör. `WF01`), ad, belge türleri.
2. Paletten adımları sürükleyin, tutamaçtan sürükleyerek bağlayın; adımı seçip sağ panelden atama, SLA (saat), kararlar ve SLA aşım işlemini girin. Koşul adımının çıkışlarına koşul (alan, işleç, değer) verin.
3. **Doğrula** (hata yoksa uyarılar yalnız bilgi verir) → **Simüle et** ile örnek değerlerle yolu izleyin → **Yayınla**.
4. DocHub Yapılandırma → Belge türleri → türü açın → **Akış** alanına akış kimliğini, **Başlatma** alanına `A` (yüklemede otomatik) ya da `M` (belge sayfasından elle) girin.

Yayınlanmış bir akışın yeni taslağı açık örnekleri etkilemez; açık örnekler başladıkları sürümle biter.

### 11.5 Arka plan işi (SM36)

| İş | Program | Zaman | Not |
| --- | --- | --- | --- |
| `ZDH_WF_JOB` | `ZDH_WF_JOB` | Her saat başı | Süresi geçmiş açık görevlere adımın SLA işlemini bir kez uygular (yöneticiye bildirim, yöneticiye devir ya da otomatik onay). `P_TEST` işaretliyse işlem yapılıp listelenir ve geri alınır; e-posta gitmez. |

İşin kullanıcısı bir sistem kullanıcısıdır; parolası bu belgeye yazılmaz. `ZDH_KPI_JOB` (10.4) artık bekleyen onay ve SLA uyumu KPI'larını da yazar.

#### 11.5.1 SAP ve kod adımları kuyruğu (`ZDH_WF_RUN`)

Akıştaki SAP fonksiyonu ve kod (ABAP sınıfı) adımları kullanıcının isteğinde çalışmaz: motor adımı `ZDH_WF_QUEUE`'ya yazar, örnek bekler. `ZDH_WF_RUN` raporu (`ZCL_DH_WF_RUNNER`) kuyruktaki her satırı kendi LUW'unda çalıştırır, akışı sürdürür ve COMMIT eder.

1. **Kilit nesnesi.** SE11 → Kilit nesnesi `EZDH_WF_QUEUE` etkin olmalı (abapGit getirir; etkinleşince `ENQUEUE_EZDH_WF_QUEUE` / `DEQUEUE_EZDH_WF_QUEUE` üretilir). Etkin değilse iş kısa dökümle (`CALL_FUNCTION_NOT_FOUND`) durur.
2. **Sistem kullanıcısı `ZDH_WF_BATCH`.** SU01 → kullanıcı tipi **B (Sistem)**. Parolayı SU01'de siz verirsiniz; bu belgeye, depoya ya da sohbete yazılmaz. Roller:
   - `ZDH_ADMIN` **verilmez**.
   - DocHub akış yetkisi: `ZDH_APP` ACTVT `16` (`ZDH_USER` rolü yeterlidir).
   - Yalnız izin listesindeki (`ZDH_WF_FUNC`) fonksiyonların kendi istediği yetkiler (ör. BAPI'nin denetlediği yetki nesneleri). Listeye fonksiyon eklendikçe Basis/yetki yöneticisi bu rolü genişletir. Eksik yetki BAPI'nin RETURN iletisi olarak adımın hatasına düşer.
   - Kod adımı sınıfları (`ZDH_WF_ACTION`) ek yetki isterse aynı rol.
3. **İş.** SM36 → iş adı `ZDH_WF_RUN` → adım: rapor `ZDH_WF_RUN`, kullanıcı `ZDH_WF_BATCH`, değişken: `P_MAX` 50 (varsayılan), `P_TEST` boş → **Periodic**, **her dakika**.
4. **İzin listesi.** DocHub → **Akış izin listeleri** ekranında en az bir fonksiyon (ör. `BAPI_COMPANYCODE_GETDETAIL` gibi salt okuyan bir FM) ya da örnek kod sınıfı `ZCL_DH_WF_ACT_SAMPLE` ekleyip etkin yapın. Liste boşken tasarımcıda SAP/kod adımı kurulamaz ve aşağıdaki "Tamam sayılır" denetimi yapılamaz.
5. **Yetki denetimi.** Fonksiyon arayüzü `TFDIR`/`FUPARAREF` tablolarından okunur (kaynak kod yüklenmez, `S_DEVELOP` gerekmez). Yine de bir SAP adımını `ZDH_WF_BATCH` ile bir kez çalıştırın (test akışı başlatın; `ZDH_WF_RUN` işi bu kullanıcıyla satırı alır), sonra SU53 → **Başka kullanıcı için göster** → `ZDH_WF_BATCH` ile son yetki hatasına bakın (gerekirse ST01 yetki izi); eksik nesneyi role ekleyin.

| İş | Program | Zaman | Not |
| --- | --- | --- | --- |
| `ZDH_WF_RUN` | `ZDH_WF_RUN` | Her dakika | Vadesi gelen en çok `P_MAX` kuyruk satırı. `P_TEST` işaretliyse adımlar çalışır ama her satırdan sonra geri alınır (BAPI COMMIT de yapılmaz). |

> `P_TEST` uyarısı: geri alma yalnız açık LUW'u kapsar. Kendi içinde `COMMIT WORK` yapan fonksiyon ya da kod sınıfı (ör. bazı eski FM'ler, `CALL FUNCTION ... DESTINATION`, `IN BACKGROUND TASK`) `P_TEST`'te de kalıcı iş yapar; bu tür adımları test sisteminde deneyin.

**Commit ayarı (`commit`).** `auto` (varsayılan): başarıda `BAPI_TRANSACTION_COMMIT` (WAIT), hatada `BAPI_TRANSACTION_ROLLBACK`. `none` ("BAPI commit yok"): `BAPI_TRANSACTION_COMMIT` çağrılmaz, hatada `ROLLBACK WORK`; ancak `ZDH_WF_RUN` satırın LUW'unu her durumda `COMMIT WORK` ile kapatır, yani fonksiyonun kendi değişiklikleri (doğrudan tablo yazımı, güncelleme görevine bıraktığı işler) **yine kaydedilir**. `none`, BAPI COMMIT istemeyen ya da kendi COMMIT'ini yapan fonksiyonlar içindir; "hiçbir şey kaydedilmesin" anlamına gelmez.

Davranış:

- Her satır `EZDH_WF_QUEUE` ile kilitlenir ve yalnız hâlâ `W` ise `R`'ye çekilir: iki iş aynı satırı iki kez çalıştırmaz.
- Örnek artık sürmüyorsa (iptal, bitti) ya da satır eski bir tura aitse (örnek geri dönüşle yeni tura geçti) satır `S` olur, adım çalışmaz (günlükte `SYSSKIP`).
- Başarı: adım `commit: auto` ise `BAPI_TRANSACTION_COMMIT` (WAIT), çıktılar değişkenlere yazılır, akış sürer, satır `D`. COMMIT'in RETURN'ü `E`/`A` gelirse (güncelleme görevi hatası) adım başarısız sayılır. Bu durumda adımın yazdığı çıktı değişkenleri adım öncesi değerlerine döner.
- Hata: önce geri alınır (`BAPI_TRANSACTION_ROLLBACK` ya da `ROLLBACK WORK`). Deneme hakkı varsa satır `W`'ye döner, `waitMin` dakika sonra yeniden denenir (günlükte `SYSRETRY`). Hak bitince satır `E`, hata metni `LAST_ERROR`'a yazılır, akış adımın `onError` ayarına göre sürer (durdur, hata kenarı ya da yönetici kararı).
- Hata metninde parametre ya da değişken değeri yoktur; yalnız fonksiyon/sınıf/parametre/değişken adı ve RETURN iletisi.
- `returnVar` verilmişse RETURN'ün ilk hata/uyarı (`E`/`A`/`W`) iletisi değişkene yazılır (yoksa boş). Adım son kez başarısız olduğunda bu ileti geri almadan sonra yeniden yazılır: hata kenarındaki adım ve yönetici iletiyi görür.
- Koşucunun günlük satırları (`SYSRETRY`, `SYSSKIP`, `SYSERR`) örneği başlatan kullanıcı adına yazılır, toplu iş kullanıcısı adına değil.
- Adım başarıyla bittikten sonra beklenmeyen bir istisna olursa (ör. akışın sonraki adımında) iş geri alınır, satır `E` olur (ileti 189 + istisna sınıfı), akış sürdürülmez; iş sonraki satırla devam eder. BAPI o sırada COMMIT edilmiş olabilir: yönetici SAP'de bakıp **Atla** ya da **Yeniden dene** seçer.
- İş süreci adımın ortasında çökerse satır `R` kalır: bir sonraki çalıştırma 30 dakikadan eski `R` satırını `E` (`abandoned`) yapar ve günlüğe `SYSERR` yazar. Akış **sürdürülmez** (`onError` uygulanmaz): çöken adımın BAPI'si COMMIT edilmiş olabilir. Örnek adımda bekler; yönetici SAP'de belgenin oluşup oluşmadığına bakar, oluştuysa **Atla**, oluşmadıysa **Yeniden dene** seçer.

Yönetici eylemleri (akış izleme, `ZUI_DH_WF` → `FlowInstance` eylemleri `retrySystemStep` ve `skipSystemStep`; yetki: yönetici `ZDH_APP` ACTVT `02` ya da akış sahibi):

- Yalnız örnek sürüyorsa ve güncel turdaki son kuyruk satırı `E` ise, örnek de o adımda bekliyorsa kullanılabilir. Örnek iki durumda bekler: adımın `onError` ayarı `wait` (yönetici kararı) ya da satır akış sürdürülmeden `E` olmuş (`abandoned` ya da başarı sonrası istisna; kuyrukta `NO_RESUME = X`). Diğer durumlarda `ZDH/190`.
- **Yeniden dene:** satır `W`, deneme sayısı 0, hemen vadesi gelir; günlükte `SYSRETRY`. `ZDH_WF_RUN` bir dakika içinde adımı yeniden çalıştırır.
- **Atla:** gerekçe zorunlu (`ZDH/191`). Satır `S`, günlükte `SYSSKIP` ve gerekçe; akış adımın normal kenarından sürer (hata kenarı izlenmez), değişkenler olduğu gibi kalır.

İzleme varlıkları:

| Varlık | Görünürlük (DCL) |
| --- | --- |
| `ZC_DH_WfQueue` (`WfQueue`) | Örneğin belgesini gören (akış örneği ve geçmişiyle aynı). `LastError`'da parametre ya da değişken değeri yoktur. |
| `ZC_DH_WfVar` (`WfVar`) | **Yalnız yönetici (`ZDH_APP` ACTVT `02`) ve akış sahibi.** Değişken değerinde iş verisi (tutar, müşteri, belge numarası) olabilir; belgeyi görmek yetmez. |

**Dene (tasarımcı).** SAP/kod adımının panelindeki **Dene** düğmesi ve simülasyondaki "SAP ve kod adımlarını gerçekten çağır (geri alınır)" seçeneği adımı gerçekten çalıştırır ve sonucu (çıktı parametreleri, RETURN iletileri, değişkenlerin sonraki değerleri, hata) ekranda gösterir. Okuma `ZUI_DH_WF` → `WfTry` (özel varlık `ZC_DH_WfTry`, sorgu `ZCL_DH_WF_TRY_Q`); filtre `Flow`, `Ver`, `Step` ve isteğe bağlı `Vars` (JSON `{"AD":"değer"}`).

- **Yalnız yönetici** (`ZDH_APP` ACTVT `02`); değilse tek hata satırı (`ZDH/194`), fonksiyon çağrılmaz. Yalnız izin listesinde etkin fonksiyon/sınıf çalışır (`ZDH/184`, `ZDH/185`).
- Kaydedilmiş taslak denenir: tasarımcı kaydedilmemiş değişiklik varsa önce kaydeder.
- Çağrı uzaktan çağrılabilen `Z_DH_WF_TRY` (fonksiyon grubu `ZDH_WF_TRY`) ile `DESTINATION 'NONE'` üzerinden ayrı oturumda yapılır. **`NONE` hedefi yerleşiktir, SM59 tanımı gerekmez.** Oturum aynı kullanıcıyla açılır: yöneticinin **fonksiyonun kendi yetkilerine** (BAPI'nin denetlediği nesneler) sahip olması gerekir; yoksa RETURN'de yetki iletisi görünür. Ayrıca `S_RFC` (fonksiyon grubu `ZDH_WF_TRY`, ACTVT `16`) gerekir.
- **Her zaman geri alınır:** `Z_DH_WF_TRY` hiç COMMIT etmez, adımın `commit` ayarını yok sayar (`BAPI_TRANSACTION_COMMIT` çağrılmaz) ve sonunda `ROLLBACK WORK` yapar. Kendi içinde `COMMIT WORK` yapan, `DESTINATION`/`IN BACKGROUND TASK` ile başka oturuma iş bırakan fonksiyonların değişiklikleri **kalır**; ekran bunu uyarır. Bu tür adımları test sisteminde deneyin.
- Kısa döküm ya da bağlantı hatası (`SYSTEM_FAILURE`, `COMMUNICATION_FAILURE`) isteği düşürmez: hata satırı iletiyle döner (`ZDH/189`).
- Değişkenler veritabanına, deneme günlüğe (`ZDH_WF_LOG`) yazılmaz; değerler yalnız isteyen yöneticiye döner. Belge alanları (`DOC.*`, `IDX.*`) denemede boştur.

Yayın kısıtı: SAP (fonksiyon adı dolu) ya da kod adımı içeren akış sürümünü yalnız yönetici yayınlar (`ZDH/188`; arka uçta `ZCL_DH_WF_DESIGN`, buton atlatılsa da). `Flow` varlığındaki `NeedsAdmin` alanı bunu ön uca bildirir. Atama adımı ve ifadeli koşul serbesttir.

> İlk etkinleştirmede doğrulanacak: `ZC_DH_WfFuncParam` CDS görünümünün `Type` ve `Optional` öğe adları (ayrılmış sözcüklere benzer). Etkinleştirme reddederse metni bildirin.

**Tamam sayılır:** (4. adımdaki izin listesi dolu iken) SM37'de `ZDH_WF_RUN` dakikada bir "Finished"; SAP adımlı bir test akışı başlatıldığında bir dakika içinde akış izlemede adım "Bitti" görünür.

### 11.6 Ön uç

UI dağıtımını (6. adım) yeniden yapın: `zdh.main` (Görevlerim, Akış izleme, Akış tasarımcısı, panelde akış kartları, SLA raporu) ve `zdh.explorer` (**Akış başlat** düğmesi).

### 11.7 Kontrol

1. Akış tasarımcısında bir akış çizin, doğrulayın, yayınlayın; belge türüne bağlayın (`A`).
2. O türde bir belge yükleyin → ilk adımın kişisinde Görevlerim'de görev görünür; sol menüdeki görev sayısı artar.
3. Görevi **Onayla** → akış bir sonraki adıma geçer; Akış izleme'de örneğin adımı değişir. **Reddet** açıklama ister.
4. Başlatması `M` olan türde belge sayfasında **Akış başlat** → “Akış başlatıldı”; ikinci kez basınca `ZDH/089` (belgenin açık akışı var).
5. Bir görevin son tarihini geçirin (test sisteminde SLA'yı 1 saat yapın) → `ZDH_WF_JOB`'ı `P_TEST` işaretli çalıştırın: görev listede görünür.
6. Gösterge paneli: “Bekleyen onay” ve “SLA uyumu” kutucukları, “Akış durumu” grafiği ve “Bekleyen işlerim” kartı dolu. Raporlar → “Akış performansı (SLA)” tablo ve grafikle açılır.

## 12. Paylaşım ve iş birliği (M3)

Kod `ZDOCHUB_COLLAB` paketindedir (abapGit alt klasörü `collab`). Paylaşım, yorum, etiket, favori, takip, ilişkili belgeler, bildirim zili, belge kilidi (teslim al/teslim et) ve kurum dışı bağlantı sayfası bu adımlarla açılır.

### 12.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_CORE` içinde `ZDH_ACTION` alan adını (yeni değer `SH` Paylaş), `ZDH` ileti sınıfını (097–124) ve `ZCL_DH_AUTH`'u etkinleştirin.
2. `ZDOCHUB_DOC` içinde `ZDH_DOC` tablosunu (yeni kilit sütunları), sonra `ZR_DH_Document`, `ZI_DH_DocVisible`, `ZC_DH_Document` ve davranış tanımlarını yeniden etkinleştirin. Tablo yapısı değiştiği için SE14'te ayar gerekebilir (tablo boş değilse **Activate and adjust database**, verileri koruyarak).
3. `ZDOCHUB_COLLAB` içindeki nesneleri etkinleştirin. Sıra sorun çıkarırsa önce tablolar (`ZDH_SHARE`, `ZDH_SHARE_OPEN`, `ZDH_SHARE_OTP`, `ZDH_SHARE_PASS`, `ZDH_DOC_GRANT`, `ZDH_COMMENT`, `ZDH_TAG`, `ZDH_FAV`, `ZDH_FOLLOW`, `ZDH_DOC_REL`, `ZDH_NOTIF`), sonra CDS, sonra davranış tanımları ve servis tanımı `ZUI_DH_COLLAB`.
4. `ZDOCHUB_RPT` (`ZCL_DH_MAIL`, `ZDH_RPT_SUB`) ve `ZDOCHUB_WF` (`ZCL_DH_WF_NOTIFY`: görev bildirimi artık zile de düşer) içindeki değişen nesneleri yeniden etkinleştirin.
5. ABAP Unit çalıştırın: `ZCL_DH_SHARE`, `ZCL_DH_SHARE_HTTP`, `ZCL_DH_PBKDF2`, `ZCL_DH_CHECKOUT`, `ZCL_DH_NOTIF`, `ZCL_DH_DOC_ACCESS`, `ZCL_DH_DOC_TRACK`, `ZBP_R_DH_SHARE`, `ZBP_R_DH_COMMENT`, `ZBP_R_DH_TAG`, `ZBP_R_DH_FAVORITE`, `ZBP_R_DH_FOLLOW`, `ZBP_R_DH_DOCRELATION`, `ZBP_R_DH_NOTIFICATION`, ayrıca `ZCL_DH_AUTH`, `ZBP_R_DH_DOCUMENT` ve `ZCL_DH_WF_NOTIFY`.

> Bu testler geliştirme ortamında çalıştırılamadı (yalnız abaplint denetimi yapıldı). Sistemde ilk kez burada çalışacaklar; kırmızı test çıkarsa bildirin.

**Tamam sayılır:** tüm testler yeşil.

### 12.2 Servis bağlaması

4\. adımdaki yolu izleyin:

| Alan | Değer |
| --- | --- |
| Servis tanımı | `ZUI_DH_COLLAB` |
| Bağlama adı | `ZUI_DH_COLLAB_O4` |
| Tür | OData V4 - UI |
| Paket | `ZDOCHUB_COLLAB` |

Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile `ZUI_DH_COLLAB_O4` grubunu yayınlayın. Beklenen adres:

```
/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/
```

`ZDH_USER` ve `ZDH_ADMIN` rollerinin menüsüne (5.1) `ZUI_DH_COLLAB_O4` grubunu ekleyip profili yeniden üretin. Hem `zdh.main` (Paylaşımlar, zil) hem `zdh.explorer` (belge sayfası bölümleri) bu adresi kullanır.

**Tamam sayılır:** `$metadata` açılıyor; içinde `Share`, `ShareKpi`, `ShareRules`, `ShareOpenDaily`, `Comment`, `Tag`, `Favorite`, `Follow`, `DocRelation`, `DocRelated`, `DocTrack`, `DocAccess`, `DocAccessLog`, `Notification`, `NotifCount` varlık kümeleri var.

### 12.3 Paylaş yetkisi (`SH`)

DocHub Yapılandırma → Roller ve yetkiler ekranında paylaşabilecek rollerde **Paylaş** sütununu işaretleyin. `SH` yetkisi olmayan kullanıcı belge sayfasında **Paylaş** düğmesini kullanamaz (ileti 100). Paylaşılan kişiye verilen tek belgelik izin (`ZDH_DOC_GRANT`) silme ve paylaşma yetkisi vermez.

### 12.4 Paylaşım kuralları (`ZDH_CONFIG`)

DocHub Yapılandırma → Ayarlar ekranından girin. Gizlilik düzeyleri: 0 Genel, 1 Kuruma özel, 2 Gizli, 3–4 Çok gizli.

| Anahtar | Önerilen | Anlamı |
| --- | --- | --- |
| `SHARE_BASE_URL` | `https://<dış-adres>/sap/bc/zdh_share` | Kurum dışından görünen bağlantı adresi (12.5). **Boşsa bağlantı ve e-posta paylaşımı kapalıdır** (ileti 101); kişiye paylaşım çalışır. |
| `SHARE_MAX_DAYS` | `30` | Dış paylaşımın en uzun süresi (gün). |
| `SHARE_DOMAINS` | `*.uz,*.gov.uz` | E-postayla paylaşılabilecek alan adları, virgülle. Boş = tüm alan adları. |
| `SHARE_EXT_MAX_CONF` | `1` | Dışarı paylaşılabilecek en yüksek gizlilik. `1`: “Kuruma özel”e kadar; “Gizli” ve üstü dışarı çıkamaz. |
| `SHARE_NOPW_MAX_CONF` | `0` | Parolasız bağlantının en yüksek gizliliği. `0`: yalnız “Genel”. Üstündeki e-posta paylaşımı tek kullanımlık kod ister. |
| `SHARE_WM_STRICT` | boş | `X`: filigranlı dış paylaşımda sunucuda damgalanamayan PDF (xref akışlı, şifreli) hiç verilmez (403, denetimde `WM_BLOCK`). Boş: asıl dosya yalnız ekran filigranıyla gider (denetimde `WM_SKIP`). |
| `SHARE_APPROVE_CONF` | `1` | Bu ve üstü gizlilikteki dış paylaşım birim yöneticisinin onayını bekler (yönetici kendi biriminin belgesini paylaşırsa onay gerekmez). `5` yazılırsa onay kapalıdır. |

Bildirimlerdeki bağlantılar 10.3'teki `APP_URL`'den kurulur.

### 12.5 Dış bağlantı servisi (SICF)

Dış alıcılar SAP'ye kullanıcıyla girmez; bağlantı `/sap/bc/zdh_share/<jeton>` adresinde açılır.

1. SICF → `default_host/sap/bc` altında yeni alt düğüm **`zdh_share`** (bağımsız hizmet).
2. **Handler List**: `ZCL_DH_SHARE_HTTP`.
3. **Logon Data**: "Required with Logon Data" (anonim). Bu düğüm için ayrı bir **sistem kullanıcısı** (ör. `ZDH_SHARE_SRV`, tür *System*) açın. Kullanıcının parolasını yalnız SICF ekranında girin; depoya, belgelere ya da sohbete yazılmaz.
   - Kullanıcıya yalnız ZDH_SHARE*, ZDH_DOC, ZDH_DOC_VER, ZDH_CONFIG, ZDH_NOTIF, ZDH_AUDIT okuma/yazma ve içerik deposuna (OAC0) okuma için gereken yetkiler verilir; DocHub uygulama rolü **verilmez**.
4. **Security Requirement**: SSL (yalnız HTTPS). Çerez `Secure` işaretlidir; HTTP'de geçiş çalışmaz.
5. Düğümü etkinleştirin. Dışarıdan erişim için Web Dispatcher/ters vekilde yalnız `/sap/bc/zdh_share/` yolunu açın.
6. `ZDH_CONFIG` → `SHARE_BASE_URL` = dışarıdan görünen tam adres, ör. `https://dochub.ornek.uz/sap/bc/zdh_share`. Boşsa bağlantı ve e-posta paylaşımı kapalıdır (101).
7. Tek kullanımlık kod e-postası SAPconnect ile gider (bkz. 10.5).

Kontrol: tarayıcıda `https://<adres>/sap/bc/zdh_share/deneme` → "Link not found" sayfası (404) ve yanıt başlıklarında `Cache-Control: no-store`, `X-Frame-Options: DENY`.

Dış sayfanın sınırları (kodda sabit): tek kullanımlık kod saatte en çok 3 kez gönderilir ve saatte toplam 5 yanlış deneme hakkı vardır (yeni kod istemek sayacı sıfırlamaz). 15 dakikada 10 yanlış paroladan sonra bağlantı 15 dakika parola kabul etmez (HTTP 429). Belge çöpe taşınırsa ya da gizliliği `SHARE_EXT_MAX_CONF` üstüne çıkarılırsa açık bağlantılar “This document is no longer shared” sayfasını gösterir.

> **Filigran sınırı.** Filigranlı paylaşımda PDF sunucuda damgalanır (`ZCL_DH_PDF_STAMP`): alıcının kaydettiği dosyada da filigran vardır. Yalnız klasik xref tablolu PDF damgalanabilir; xref akışlı (güncel Word/tarayıcı/LaTeX çıktılarının çoğu) ya da şifreli PDF damgalanmaz, denetime `WM_SKIP` yazılır ve dosya yalnız ekran katmanıyla gider — bunu istemiyorsanız `SHARE_WM_STRICT = X` (12.4). Resim ve Office dosyalarında filigran yalnız ekrandadır. Damga artımlı güncellemedir: PDF araçlarıyla kaldırılabilir, DRM değildir; gerçekten dışarı çıkmaması gereken belgeyi dış bağlantıyla paylaşmayın. Paylaşım penceresi bu notu filigran seçiliyken gösterir.
>
> Kontrol (12.8 ile): klasik xref'li bir PDF'i filigranlı bağlantıyla açın, görüntüleyiciden kaydedin; kaydedilen dosyada çapraz filigran görünmeli. `ZCL_DH_PDF_STAMP` ve `ZCL_DH_SHARE_HTTP` ABAP Unit testleri yeşil olmalı.

> **Güvenlik uyarısı.** Bu düğüm kimlik doğrulamasız açılan tek DocHub yoludur. Web Dispatcher/ters vekilde yalnız `/sap/bc/zdh_share/` önekini dışarı açın; `/sap/opu/`, `/sap/bc/ui2/`, `/sap/bc/ui5_ui5/` ve diğer yollar iç ağda kalmalı. Hizmet kullanıcısı iletişim (System) türünde olmalı, iletişim dışı girişi kapalı kalmalı ve parolası düzenli değiştirilmeli. Jetonlar yalnız SHA-256 özeti, parolalar PBKDF2 ile, kodlar tuzlu özet olarak saklanır; düz metin bağlantı yalnız oluşturma anında bir kez gösterilir.

### 12.6 E-posta

Paylaşım e-postası, tek kullanımlık kod ve onay sonucu e-postaları `CL_BCS` ile gider; 10.5'teki SAPconnect ön koşulu geçerlidir. Gönderim kuyruğu SOST'ta izlenir. E-posta, paylaşanın oturum dilindedir.

### 12.7 Ön uç

UI dağıtımını (6. adım) yeniden yapın: `zdh.main` (Paylaşımlar ekranı, bildirim zili) ve `zdh.explorer` (belge sayfasında Paylaş, Teslim al / Teslim et, e-posta, bağlantı, favori, etiket, yorumlar, ilişkili belgeler, iz, erişim bölümleri).

### 12.8 Kontrol

1. Bir belgede **Teslim al** → başlıkta kilit çipi; başka kullanıcıyla aynı belgeye yeni sürüm yüklemeyi deneyin → ileti 097. Sahibi **Teslim et** (yeni sürümle) ya da **Kilidi bırak** ile açar.
2. Belgeye yorum yazın ve `@` ile bir kullanıcıyı anın → o kullanıcının zilinde “sizi andı” bildirimi; tıklayınca belge açılır, sayı bir azalır.
3. **Paylaş** → **Süreli bağlantı** (Genel belgede) → bağlantıyı kurum dışındaki bir cihazda açın → belge görüntüleyicide açılır; Paylaşımlar ekranında açılma sayısı artar, belgenin **İz** bölümünde açılış görünür.
4. “Kuruma özel” bir belgeyi e-postayla paylaşın → paylaşım “Onay bekliyor”; birim yöneticisi Paylaşımlar ekranında **Onayla** → alıcıya e-posta gider, bağlantı kod ister.
5. Paylaşımlar ekranında bir bağlantıyı **İptal et** → bağlantı “This link was revoked” sayfasını gösterir.
6. “Gizli” bir belgeyi dışarı paylaşmayı deneyin → izin verilmez (ileti 102 ya da paylaşım iletişim kutusunda seçenek kapalı).

## 13. İşaretleme, tarayıcıda Office düzenleme ve belge inceleme (M4)

Kod `ZDOCHUB_COLLAB` (işaretler, OnlyOffice, nihai sürüm) ve `ZDOCHUB_DOC` (sürüm etiketi, nihai kilit, belge eylemleri) paketlerindedir. Belge üzerinde işaretleme (PDF ve görseller), işaretli PDF indirme, DOCX/XLSX/PPTX'i tarayıcıda OnlyOffice ile düzenleme, değişiklik izleme (kabul/ret), belge inceleme ekranı ve akışın nihai sürüm adımı bu adımlarla açılır.

> **Gizli bilgiler.** OnlyOffice JWT anahtarı depoya, belgelere ya da sohbete yazılmaz. Yalnız iki yere girilir: Document Server'ın `local.json` dosyası ve SAP'de `ZDH_OO_SECRET` raporu (13.5). ICF hizmet kullanıcısının parolası yalnız SICF ekranında girilir.

### 13.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_CORE` içinde `ZDH` ileti sınıfını (125–136), `ZDH_ACTION_LOG` alan adını (yeni değer `MPDF`: işaretli PDF indirme) etkinleştirin.
2. `ZDOCHUB_DOC` içinde `ZDH_DOC` (nihai kilit) ve `ZDH_DOC_VER` (sürüm etiketi, ara sürüm, not) tablolarını etkinleştirin. Tablolar dolu olduğu için SE14 → **Activate and adjust database** (verileri koruyarak) gerekir. Sonra `ZR_DH_DocVersion`, `ZC_DH_DocVersion` (ve DCL, meta veri uzantısı), `ZR_DH_Document`, `ZC_DH_Document`, `ZI_DH_DocEditor`, soyut varlıklar `ZA_DH_DecideChanges`, `ZA_DH_EditOnline`, `ZA_DH_MarkedPdf`, `ZA_DH_OoConfig`, davranış tanımları ve `ZCL_DH_VERSION`.
3. `ZDOCHUB_COLLAB` içinde önce tablolar (`ZDH_MARKUP`, `ZDH_OO_SESS`, `ZDH_SECRET`, `ZDH_FINAL_REQ`), sonra `ZR_DH_Markup` / `ZC_DH_Markup` (ve DCL, uzantı, davranış tanımları), özel varlıklar `ZC_DH_DocChange`, `ZC_DH_DocText`, `ZC_DH_CollabVersion`, `ZC_DH_DocWork`, sınıflar (`ZCL_DH_SECRET`, `ZCL_DH_JWT`, `ZCL_DH_DOCX`, `ZCL_DH_MARKUP`, `ZCL_DH_OO`, `ZCL_DH_OO_FETCH`, `ZCL_DH_OO_HTTP`, `ZCL_DH_FINAL`, `ZCL_DH_Q_COLLAB`), raporlar `ZDH_OO_SECRET` ve `ZDH_FINAL_JOB`, son olarak servis tanımı `ZUI_DH_COLLAB`.
4. `ZDOCHUB_WF` içinde `ZDH_WF_EVENT` alan adını (yeni değerler `WAIT`, `RESUME`), `ZCL_DH_WF_ENGINE` ve `ZCL_DH_WF_COND`'u; `ZDOCHUB_RPT` içinde `ZCL_DH_REPORT`'u (işaretli PDF indirme sayılır) yeniden etkinleştirin.
5. SE54 → `ZDH_SECRET` → **Authorization Group** = `ZDHS` (yoksa SE54'te oluşturun). Böylece tablo SE16'da yalnız `S_TABU_DIS` / `ZDHS` yetkisi olanlara açılır. abapGit bu ayarı taşımaz. İçerik zaten SSF zarfıyla şifrelidir; bu ikinci bir kilittir.
6. ABAP Unit çalıştırın: `ZCL_DH_JWT`, `ZCL_DH_DOCX`, `ZCL_DH_MARKUP`, `ZCL_DH_OO`, `ZCL_DH_OO_HTTP`, `ZCL_DH_FINAL`, `ZCL_DH_VERSION`, `ZBP_R_DH_MARKUP`, `ZBP_R_DH_DOCUMENT`, `ZCL_DH_WF_ENGINE`, `ZCL_DH_REPORT`.

> Bu testler geliştirme ortamında çalıştırılamadı (yalnız abaplint denetimi yapıldı). Sistemde ilk kez burada çalışacaklar; kırmızı test çıkarsa bildirin.

**Tamam sayılır:** tüm testler yeşil.

### 13.2 Servis yayını

`ZUI_DH_COLLAB_O4` bağlaması (12.2) yeni varlıkları alır: bağlamayı açıp **Publish**'i yeniden yapın, `/IWFND/V4_ADMIN`'de grubun önbelleğini temizleyin (`/IWFND/CACHE_CLEANUP` da olur). `ZUI_DH_MAIN_O4` için de aynısını yapın (yeni belge eylemleri).

**Tamam sayılır:** collab `$metadata` içinde `Markup`, `DocChange`, `DocText`, `CollabVersion`, `DocWork`; main `$metadata` içinde `editOnline`, `forceSave`, `decideChanges`, `logMarkedPdf` eylemleri var.

### 13.3 OnlyOffice Document Server (kurucu)

Document Server (Community ya da Enterprise, 7.x ve üstü) SAP'den ayrı bir sunucuya kurulur; kurulumu kurumun BT ekibi yapar.

1. Sunucuya HTTPS sertifikası takın; tarayıcılar ve SAP bu adrese HTTPS ile ulaşmalı.
2. JWT'yi açın: `/etc/onlyoffice/documentserver/local.json` içinde
   - `services.CoAuthoring.token.enable.browser = true`
   - `services.CoAuthoring.token.enable.request.inbox = true`
   - `services.CoAuthoring.token.enable.request.outbox = true`
   - `services.CoAuthoring.secret.inbox/outbox/session.string` = en az 32 karakterlik rastgele bir anahtar (üçü aynı).
   Anahtarı başka bir yere yazmayın; 13.5'te SAP'ye aynısını girersiniz. Sonra `supervisorctl restart all`.
3. Document Server'dan SAP'nin `/sap/bc/zdh_oo` adresine (13.7) HTTPS çıkışı açık olmalı (dosya indirme ve kayıt geri çağırması bu yoldan gelir).
4. PDF/A dönüştürme: nihai sürüm adımı ConvertService'e `pdf.pdfa = true` gönderir. Kurulu sürümün PDF/A ürettiğini 13.10'daki kontrolle doğrulayın; desteklemiyorsa çıktı sıradan PDF olur (kararlar: M4).

### 13.4 SSL ve SSF uygulaması `ZDHOO`

1. STRUST → **SSL client (Standard)** PSE'sine Document Server sertifikasının kök/ara sertifikalarını ekleyin, kaydedin.
2. SSFA → yeni uygulama **`ZDHOO`** (SE16'da `SSFAPPLIC`'e yoksa önce SM30 `V_SSFAPPLIC` ile ekleyin). Ayar: **SSF Format** PKCS#7, **Private Address Book** sistem PSE'si (`SAPSYS.pse` ya da STRUST'ta bu iş için oluşturulan PSE), **Encryption Algorithm** AES256-CBC. `ZCL_DH_SECRET` anahtarı bu PSE'ye zarflar; yalnız bu sistem açabilir.

### 13.5 JWT anahtarını girin (`ZDH_OO_SECRET`)

SE38 → `ZDH_OO_SECRET` → **Key** `OO_JWT` (varsayılan) → **Value**: 13.3'teki anahtarın aynısı (yazarken görünmez). Çalıştırın → "OO_JWT: saved (SSF enveloped)." Rapor `ZDH_APP` ACTVT 02 ister, 32 karakterden kısa anahtarı reddeder (127), denetim kaydına yalnız anahtarın adını yazar. Ekranda varyant kaydetme kapalıdır (değer varyantta düz metin kalırdı); anahtarın baştaki ve içindeki boşlukları korunur, yalnız sondaki boşluklar düşer. Anahtar değişirse aynı raporu yeniden çalıştırın.

### 13.6 SM59 hedefi `ZDH_ONLYOFFICE`

SM59 → **HTTP Connections to External Server** (tür G):

| Alan | Değer |
| --- | --- |
| Hedef | `ZDH_ONLYOFFICE` |
| Target Host | Document Server adı (ör. `oo.ornek.uz`) |
| Service No. | `443` |
| Path Prefix | boş |
| Logon & Security | **No Logon**, **SSL Active**, SSL Certificate: **DEFAULT** (13.4'teki istemci PSE) |
| Vekil | gerekiyorsa **Special Options** → HTTP proxy |

**Connection Test** → HTTP 200 (ya da Document Server'ın karşılama sayfası). SAP'den Document Server'a giden tüm çağrılar (komut, dönüştürme, kaydedilmiş dosyanın indirilmesi) bu hedefle yapılır; geri çağırmadaki dosya adresi ayrıca `OO_URL` sunucusuna ait olmalıdır.

### 13.7 Document Server'ın SAP'ye girişi (SICF `/sap/bc/zdh_oo`)

Document Server belgeyi bu düğümden indirir ve kaydı buraya bildirir. Kullanıcıyla girmez; her istek imzalı JWT ve tek seferlik oturum jetonu taşır (jetonlar yalnız SHA-256 özeti olarak saklanır).

1. SICF → `default_host/sap/bc` altında yeni alt düğüm **`zdh_oo`** → **Handler List**: `ZCL_DH_OO_HTTP`.
2. **Logon Data**: anonim giriş için ayrı bir **sistem kullanıcısı** (ör. `ZDH_OO_SRV`, tür *System*). Parolasını yalnız SICF ekranında girin.
   - Yetkiler: `ZDH_OO_SESS`, `ZDH_DOC`, `ZDH_DOC_VER`, `ZDH_CONFIG`, `ZDH_SECRET` (okuma), `ZDH_AUDIT` yazma ve içerik deposuna (OAC0) okuma/yazma. DocHub uygulama rolü **verilmez**. `ZDH_SECRET` için `S_TABU_DIS` / `ZDHS` gerekmez (sınıf tabloyu doğrudan okur), SSF için `S_RFC` / `SSFG` ve PSE erişimi gerekir.
3. **Security Requirement**: SSL (yalnız HTTPS).
4. Düğümü etkinleştirin. Web Dispatcher / güvenlik duvarında `/sap/bc/zdh_oo/` yolunu **yalnız Document Server'ın ağından** açın; internete açmayın.

Kontrol: tarayıcıda `https://<sap>/sap/bc/zdh_oo/deneme` → 404; `/sap/bc/zdh_oo/file?token=x` → 403 (imza yok). Yanıtlarda `Cache-Control: no-store`.

### 13.8 Yapılandırma (`ZDH_CONFIG`)

| Anahtar | Örnek | Anlamı |
| --- | --- | --- |
| `OO_URL` | `https://oo.ornek.uz/` | Document Server'ın tarayıcıdan görünen adresi. Tarayıcı `…/web-apps/apps/api/documents/api.js`'i buradan yükler. **Boşsa tarayıcıda düzenleme kapalıdır** (ileti 126). |
| `OO_SAP_URL` | `https://sap.ornek.uz/sap/bc/zdh_oo` | Document Server'ın SAP'ye ulaştığı adres (13.7). |
| `OO_SESSION_HOURS` | `8` | Düzenleme oturumunun geçerlilik süresi (saat). Süre dolunca Document Server'ın dosya indirmesi ve kayıt bildirimi reddedilir: o ana kadar **Ara sürüm kaydet** ile kaydedilmemiş düzenlemeler SAP'ye yazılmaz. Kullanıcıların bir oturumda çalıştığı süreden kısa tutmayın. |

Fiori Launchpad'in içerik güvenliği ilkesi (CSP) kullanılıyorsa `OO_URL` sunucusunu `script-src` ve `frame-src`'e ekleyin.

### 13.9 Nihai sürüm işi (SM36)

`ZDH_FINAL_JOB` raporu akışların **Nihai sürüm** adımında bekleyen istekleri işler: Office belgesini PDF/A'ya dönüştürür (PDF ve görseller olduğu gibi kopyalanır), kilitli v1.0'ı yazar, belgeyi kilitler ve akışı sürdürür.

SM36 → iş `ZDH_FINAL_JOB` → adım: rapor `ZDH_FINAL_JOB`, varyantsız (P_TEST boş), `ZDH_APP` 02 yetkili bir arka plan kullanıcısıyla → **Periodic** her **5 dakika**.

- Açık (karar verilmemiş) değişiklik izi kalmış belge işlenmez: istek ileti 132 ile `X` olur. Önce **Belge inceleme**'de değişiklikleri kabul ya da reddedin (akış da açık değişiklik varken nihai adıma geçmez).
- Açık düzenleyici oturumu olan belge bir sonraki çalışmaya kalır.
- Hata alan istek `X` durumuna geçer ve kendiliğinden yeniden denenmez. SE16 `ZDH_FINAL_REQ`'te iletiyi (`MSG`) okuyup nedeni giderin, sonra satırın durumunu `W` yapın (SE16N ya da küçük bir düzeltme raporu) → bir sonraki çalışmada işlenir.
- Elle deneme: SE38 → `ZDH_FINAL_JOB` → **P_TEST** işaretli → yalnız listeler, bir şey yazmaz.

### 13.10 Ön uç

UI dağıtımını (6. adım) yeniden yapın: `zdh.lib` (işaret katmanı, işaretli PDF, OnlyOffice düzenleyici, metin karşılaştırma; yeni üçüncü taraf `pdf-lib`, MIT), `zdh.explorer` (belge sayfasında **İşaretle**, **Tarayıcıda düzenle**, sürümlerde **Değişiklikleri incele** / **Karşılaştır**) ve `zdh.main` (**İş akışları → Belge inceleme** ekranı).

### 13.11 Kontrol

1. Bir PDF açın → **İşaretle** → vurgu, kalem, not ve damga ekleyin → **İşaretli PDF** → indirilen dosyada işaretler görünür; **Raporlar → Erişim** etkinliğinde indirme sayılır. Başka bir kullanıcı sizin işaretinizi silemez (ileti 131).
2. Bir DOCX'te **Tarayıcıda düzenle** → OnlyOffice açılır (değişiklik izleme açık) → metni değiştirin → **Ara sürüm kaydet** ya da pencereyi kapatın → birkaç saniye sonra yeni ara sürüm (v0.x) görünür.
3. WF02 benzeri bir sözleşme akışında inceleme görevini **Belge inceleme** ekranında açın → değişiklikler yazar renkleriyle listelenir → birini **Kabul et**, sayaç azalır → iki sürümü **Karşılaştır** → **Turu tamamla**: açık değişiklik varsa akış yeni tura döner, yoksa onaya geçer.
4. Onaylar bittikten sonra 5 dakika içinde belge **v1.0 (Nihai)** olur ve kilitlenir; yeni sürüm yükleme ve düzenleme 129 iletisiyle reddedilir. Office belgesinde v1.0 dosyasının PDF/A olduğunu doğrulayın (ör. Acrobat **Standartlar** paneli ya da veraPDF).
5. `OO_URL` boşken **Tarayıcıda düzenle** → ileti 126 (düzenleme kapalı) — kurulum bitmeden kullanıcıya açılmaz.

## 14. Gelen-giden evrak (M5)

Kod `ZDOCHUB_REG` paketindedir (abapGit alt klasörü `reg`). Resmî gelen ve giden yazıların kaydı, yıl bazlı numara (GLN-/GDN-), birime havale, cevap süresi, cevap yazma, gönderme, kabinete dosyalama ve barkod etiketi bu adımlarla açılır.

### 14.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_CORE` içinde `ZDH` ileti sınıfını (137–144) ve `ZCL_DH_SETUP`'ı; `ZDOCHUB_COLLAB` içinde `ZDH_NOTIF_KIND` alan adını (yeni değer `REG`) etkinleştirin.
2. `ZDOCHUB_REG` içindeki nesneleri etkinleştirin. Sıra sorun çıkarırsa:
   1. Alan adları `ZDH_REG_*` ve tablolar `ZDH_REG`, `ZDH_REG_DOC`, `ZDH_REG_LOG`, `ZDH_NUM`.
   2. Sınıflar `ZIF_DH_CALENDAR`, `ZCL_DH_CALENDAR`, `ZCL_DH_NUMBER`, `ZCL_DH_REG`.
   3. CDS `ZI_DH_RegVisible`, `ZI_DH_RegPath`, `ZI_DH_RegDocCount`, `ZR_DH_Registry`, `ZC_DH_Registry`, `ZC_DH_RegDoc`, `ZC_DH_RegLog` (ve DCL'leri), soyut varlıklar `ZA_DH_Reg*`, özel varlık `ZC_DH_RegKpi` ve `ZCL_DH_Q_REG`.
   4. Davranış tanımları `ZR_DH_Registry` / `ZC_DH_Registry`, `ZBP_R_DH_REGISTRY`, son olarak servis tanımı `ZUI_DH_REG`.
3. ABAP Unit çalıştırın: `ZCL_DH_REG`, `ZCL_DH_NUMBER`, `ZCL_DH_SETUP` (`ZCL_DH_CALENDAR` birim testi içermez; `ZCL_DH_REG` testleri sahte takvimle çalışır).

> Bu testler geliştirme ortamında çalıştırılamadı (yalnız abaplint denetimi yapıldı). Sistemde ilk kez burada çalışacaklar; kırmızı test çıkarsa bildirin.

**Tamam sayılır:** tüm testler yeşil.

### 14.2 Servis bağlaması

4\. adımdaki yolu izleyin:

| Alan | Değer |
| --- | --- |
| Servis tanımı | `ZUI_DH_REG` |
| Bağlama adı | `ZUI_DH_REG_O4` |
| Tür | OData V4 - UI |
| Paket | `ZDOCHUB_REG` |

Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile `ZUI_DH_REG_O4` grubunu yayınlayın. Uygulamanın beklediği adres:

```
/sap/opu/odata4/sap/zui_dh_reg_o4/srvd/sap/zui_dh_reg/0001/
```

`ZDH_USER` ve `ZDH_ADMIN` rollerinin menüsüne (5.1) `ZUI_DH_REG_O4` grubunu ekleyip profili yeniden üretin.

**Tamam sayılır:** `$metadata` açılıyor; içinde `Registry`, `RegDoc`, `RegLog`, `RegKpi`, `UserName`, `OrgName`, `FolderName` varlık kümeleri ve `register`, `route`, `reply`, `send`, `close`, `fileToCabinet`, `attach` eylemleri var.

### 14.3 Kurulum verileri (`ZDH_SETUP`)

SE38 → `ZDH_SETUP` raporunu yeniden çalıştırın. Rapor var olan kayıtlara dokunmaz, yalnız eksikleri ekler:

- Belge türleri **`ZEV_IN`** (Gelen evrak) ve **`ZEV_OUT`** (Giden evrak), dizin alanları ile birlikte. Gelen türün alanları: evrak no, gönderen, gönderen sayısı, konu, evrak türü, cevap son tarihi. Giden türün alanları: evrak no, alıcı, konu, ilgi sayısı.
- Taslak akışlar **WF05** (Birim yöneticisi havalesi, SLA 8 saat) ve **WF06** (Birim yöneticisi onayı, SLA 24 saat).
- Kabinet klasörü **Gelen-giden evrak** ve `ZDH_CONFIG` `REG_FOLDER`.

Türlerin içerik deposu `REG_REPO` doluysa oradan, boşsa geliştirme deposundan (`ZD`) alınır. Raporu çalıştırmadan önce `REG_REPO`'yu girin (14.4). Sonra Yapılandırma → Belge türleri ekranında depoyu, saklama süresini (120 ay) ve gizlilik varsayılanını gözden geçirin.

### 14.4 Yapılandırma (`ZDH_CONFIG`)

| Anahtar | Örnek | Anlamı |
| --- | --- | --- |
| `REG_REPO` | OAC0 depo kimliği | Evrak dosyalarının deposu. Content Server bilgileri gelince girin. |
| `REG_FOLDER` | (kurulum yazar) | Kayıtlı evrakın otomatik dosyalandığı kök klasör. Altında yıl ve ay klasörleri kendiliğinden açılır. |
| `REG_IN_FMT` | `GLN-{YYYY}-{NNNNNN}` | Gelen evrak numarası. `{YYYY}` yıl, `{N…}` sıfır dolgulu sıra (N sayısı kadar hane). Boşsa bu varsayılan kullanılır. Sıra yeri olmayan biçim 138 iletisiyle reddedilir. |
| `REG_OUT_FMT` | `GDN-{YYYY}-{NNNNNN}` | Giden evrak numarası. Kurallar aynı. |
| `REG_CALENDAR` | `TR` | Cevap süresinin iş günü hesabında kullanılan fabrika takvimi (SCAL). Boşsa ya da tanımsızsa Pazartesi–Cuma sayılır. |

Sayaçlar `ZDH_NUM` tablosunda nesne ve yıl bazında tutulur ve her yıl 1'den başlar. Canlıya geçişte eski sistemden süren numara gerekiyorsa SE16'da o yılın satırına son numarayı girin.

### 14.5 Akışlar ve yetkiler

1. **Akışlar.** Akış tasarımcısında WF05 ve WF06'yı açın. Atama “Belgenin birimi yöneticisi” olarak gelir. Gerekiyorsa adımları değiştirin, sonra **Doğrula** → **Yayınla**. Türler bu akışlara elle başlatma (`M`) ile bağlıdır. WF06 giden yazının onayıdır: akış sürerken **Gönder** 141, akış reddedildiyse 142 iletisiyle kapalıdır.
2. **Birim yöneticileri.** Havale edilen birimin yöneticisi (11.3) havale bildirimini ve sorumluluğu alır. Yöneticisi boş birime havalede sorumlu kişiyi havale penceresinden seçin.
3. **İzinler.** Yapılandırma → Roller ve yetkiler ekranında evrak birimlerinde çalışacak rollere `ZEV_IN` ve `ZEV_OUT` türleri için izin verin. Görüntüle yetkisi listeyi, değiştir yetkisi havale/cevap/gönder/kapat işlemlerini, sil yetkisi taslak silmeyi açar. Kişi kendi kaydettiği ve sorumlu olduğu evrakı izinsiz de görür. Gizli evrakı yalnız gizlilik seviyesi yeterli olanlar görür.

### 14.6 Ön uç

UI dağıtımını (6. adım) yeniden yapın:

- `zdh.lib`: Code 128 barkod.
- `zdh.main`: **İçerik → Gelen-giden evrak** ekranı.

Zildeki evrak bildirimleri bu ekranda ilgili kaydı açar.

### 14.7 Kontrol

1. **Gelen evrakı kaydet** → gönderen, konu ve birim girin, dosya ekleyin → **Kaydet ve havale et**. Beklenen:
   - Numara `GLN-<yıl>-000001` olur ve durum “Havale edildi”.
   - Cevap süresi iş günüyle hesaplanır.
   - Barkod etiketi yazdırma penceresi açılır.
   - Dosya “Gelen-giden evrak / <yıl> / <ay>” klasöründe görünür.
2. Birim yöneticisinin zilinde bildirim görünür. Bildirimi açın → kayıt seçili gelir. **Havale et** ile başka birime aktarın → zaman çizelgesi ve birim değişir.
3. **Cevap yaz** → giden taslak açılır; ilgi sayısı ve “Ynt: …” konusu dolu gelir. **Kaydet** ile giden kaydedin → durum “Onayda”. Belge sayfasından WF06'yı başlatıp onaylayın → **Gönder**. Beklenen: giden “Gönderildi”, ilgili gelen “Cevaplandı”.
4. **Kabinete dosyala** ile başka bir klasör seçin → evrakın dosyaları o klasöre de bağlanır.
5. Süresi geçmiş bir kayıtta durum “Süresi geçti” görünür ve “Geciken” sayacı artar.
6. Yetkisi olmayan bir kullanıcı bu kaydı listede görmez; gizlilik seviyesi yetmeyen kullanıcı da göremez ve eylem yapamaz (040).
7. Kayıttan sonra belge gezgininde evrak numarasıyla arayın → dosya bulunur (`REGNO` dizini).
8. **Önemli:** 1. adımda havale ve numara oluşmuyorsa (durum taslakta kalıyorsa) bildirin: yalnız eylem içeren isteklerde ek kaydetmenin çağrılması gerekir (kararlar: M5 son inceleme).

## 15. Kalite doküman yönetimi (M6)

Kod `ZDOCHUB_QM` paketindedir (abapGit alt klasörü `qm`). ISO 9001 madde 7.5 için şu işlevler bu adımlarla açılır:

- Kontrollü dokümanlar: kod, kategori, revizyon, yürürlük, gözden geçirme takvimi, dağıtım listesi.
- Okuma onayları ve hatırlatmaları.
- Değişiklik talepleri.
- Kalite paneli.

### 15.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_CORE` içinde `ZDH` ileti sınıfını (145–153) etkinleştirin. `ZDOCHUB_COLLAB` içinde `ZDH_NOTIF_KIND` alan adını etkinleştirin (yeni değerler `ACK`, `CR`).
2. `ZDOCHUB_REG` içindeki `ZCL_DH_NUMBER`'ı (yeni nesne `QCR`) ve `ZDOCHUB_COLLAB` içindeki `ZCL_DH_FINAL`'ı yeniden etkinleştirin. Nihai sürüm artık bağlı kontrollü dokümanı yürürlüğe alır.
3. `ZDOCHUB_QM` içindeki nesneleri etkinleştirin. Sıra sorun çıkarırsa şu sırayı izleyin:
   1. Alan adları ve veri öğeleri: `ZDH_QDOC_STATUS`, `ZDH_QDOC_CAT`, `ZDH_QDIST_KIND`, `ZDH_QCR_STATUS`, `ZDH_QCR_REASON`, `ZDH_QCR_PRIO`, `ZDH_QACK_STATUS`.
   2. Tablolar: `ZDH_QDOC`, `ZDH_QREV`, `ZDH_QDIST`, `ZDH_QCR`, `ZDH_QACK`.
   3. Sınıf: `ZCL_DH_QDM`.
   4. Görünür kılma görünümleri: `ZI_DH_QDocCh`, `ZI_DH_QDocVisible`, `ZI_DH_QAckCount`, `ZI_DH_QDecider`, `ZI_DH_QWho`.
   5. İş nesneleri `ZR_DH_QDoc`, `ZR_DH_QDist`, `ZR_DH_QCr`, `ZR_DH_QAck` ve projeksiyonları `ZC_DH_QDoc`, `ZC_DH_QDist`, `ZC_DH_QRev`, `ZC_DH_QCr`, `ZC_DH_QAck`, `ZC_DH_QDocPick`, DCL'leriyle birlikte.
   6. Soyut varlıklar: `ZA_DH_QRelease`, `ZA_DH_QCount`, `ZA_DH_QNote`.
   7. Davranış tanımları ve havuzları `ZBP_R_DH_QDOC`, `ZBP_R_DH_QCR`, `ZBP_R_DH_QACK`; en son servis tanımı `ZUI_DH_QM`.
4. ABAP Unit çalıştırın: `ZCL_DH_QDM`, `ZCL_DH_NUMBER`, `ZCL_DH_FINAL`.

> Bu testler geliştirme ortamında çalıştırılamadı; yalnız abaplint denetimi yapıldı. Sistemde ilk kez burada çalışacaklar; kırmızı test çıkarsa bildirin. Şu yapıların sistemde ilk kez etkinleştirmede doğrulanması gerekir:
>
> - İlişki koşulunda `$session.user` (`_MyCh`, `_MyDec`).
> - `ZI_DH_QWho` içinde `bintohex`.
> - Projeksiyon görünümünde hesaplanan alanlar.
>
> Etkinleştirme hatası verirlerse bildirin.

**Tamam sayılır:** tüm nesneler etkin, tüm testler yeşil.

### 15.2 Servis bağlaması

4\. adımdaki yolu izleyin:

| Alan | Değer |
| --- | --- |
| Servis tanımı | `ZUI_DH_QM` |
| Bağlama adı | `ZUI_DH_QM_O4` |
| Tür | OData V4 - UI |
| Paket | `ZDOCHUB_QM` |

Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile `ZUI_DH_QM_O4` grubunu yayınlayın. Uygulamanın beklediği adres:

```
/sap/opu/odata4/sap/zui_dh_qm_o4/srvd/sap/zui_dh_qm/0001/
```

`ZDH_USER` ve `ZDH_ADMIN` rollerinin menüsüne (5.1) `ZUI_DH_QM_O4` grubunu ekleyin ve profili yeniden üretin. Okuma onayı her kullanıcıyı ilgilendirdiği için grup `ZDH_USER`'da da bulunmalıdır.

**Tamam sayılır:** `$metadata` açılıyor. İçinde şunlar bulunmalı:

- Varlık kümeleri: `QDoc`, `QDist`, `QRev`, `QCr`, `QAck`, `RoleName`, `OrgName`, `UserName`, `DocPick`.
- Eylemler: `release`, `startRevision`, `reviewed`, `withdraw`, `remind`, `accept`, `reject`, `acknowledge`.

### 15.3 Yapılandırma (`ZDH_CONFIG`)

| Anahtar | Varsayılan | Anlamı |
| --- | --- | --- |
| `QACK_DAYS` | `7` | Yürürlüğe almadan sonra okuma onayı için tanınan gün. Son tarih = yürürlük tarihi + bu süre. Son tarihi geçen onay “Gecikti” görünür. |
| `QCR_FMT` | `DDT-{YYYY}-{NNNN}` | Değişiklik talebi numarası. Kurallar `REG_IN_FMT` ile aynıdır (14.4). Sayaç `ZDH_NUM`'da `QCR` nesnesi ve yıl bazında tutulur. |

İki anahtar da boşsa varsayılan kullanılır; girmek zorunlu değildir. E-postalardaki bağlantı `APP_URL`'den kurulur (10.3).

### 15.4 Yetkiler ve birim yöneticileri

1. **Kalite sorumluları.** Kontrollü dokümanı oluşturmak, yürürlüğe almak, revizyona açmak, kaldırmak ve dağıtım listesini değiştirmek için gereken yetki, belgenin türünde ve biriminde **değiştir** (`CH`) iznidir. İzin gizlilik seviyesiyle birlikte aranır. Alternatif olarak belgeye `E` (düzenle) paylaşımı verilebilir. Yapılandırma → Roller ve yetkiler ekranında kalite rolüne kontrollü dokümanların belge türleri için `CH` verin.
2. **Okuyucular.** Yürürlükteki ve revizyondaki kontrollü dokümanı, belgeyi görebilen herkes görür. Yürürlükten kalkmış dokümanı yalnız `CH` yetkilisi görür.
3. **Değişiklik talebi kararı.** Kararı dokümanın sahip biriminin yöneticisi (11.3) ya da `CH` yetkilisi verir. Talebi, kontrollü dokümanı görebilen herkes görür. Yöneticisi boş birimde talebi yalnız `CH` yetkilisi karara bağlar ve yeni talep bildirimi gitmez. Kalite birimlerinin yöneticilerini Yetkilendirme → Organizasyon ekranında doldurun.
4. **Dağıtım listesi.** Okuma onayı yalnız “Okuma onayı gerekli” işaretli satırlara gider:
   - Rol satırı rolün tüm kullanıcılarına.
   - Birim satırı birim ve alt birimlerindeki tüm kullanıcılara (`ZDH_ORG_FLAT`).
   - Kişi satırı o kişiye.
   - Aynı kişi birden çok satırdan gelse de bir kez sayılır.

### 15.5 Akış bağlantısı

Kontrollü dokümana bağlı belgenin onay akışı **Nihai sürüm** adımına (v1.0 kilidi) ulaşınca doküman kendiliğinden yürürlüğe girer:

- Belge taslak (T) ya da revizyonda (R) olmalıdır.
- Yürürlük tarihi o gündür.
- Okuma onayları dağıtılır.

Bunun için ek ayar gerekmez. Akışı olmayan belgede kalite sorumlusu **Yürürlüğe al** düğmesini kullanır.

### 15.6 Ön uç

UI dağıtımını (6. adım) yeniden yapın. `zdh.main` içinde **Kalite** grubunun dört ekranı açılır:

- Kalite paneli
- Kontrollü dokümanlar
- Değişiklik talepleri
- Okuma onayları

Kalite paneli menüsündeki rozet kullanıcının bekleyen okuma onayı sayısıdır ve dakikada bir yenilenir. Zildeki okuma onayı bildirimi Kalite panelini, değişiklik talebi bildirimi ilgili talebi açar.

### 15.7 Kontrol

1. **Kontrollü dokümanlar → Yeni kayıt.** Bir belge seçin, kod girin (örn. `PR-KYS-001`) → **Kaydet**. Beklenen: “Taslak” durumunda satır.
2. **Dağıtım listesi → Ekle.** Bir birim ekleyin (“Okuma onayı gerekli” işaretli) → **Yürürlüğe al** → tarih ve özet girin. Beklenen:
   - Bildirimde “Rev.1 · N kişiye okuma onayı gönderildi” yazar.
   - Birimdeki kişilere e-posta ve zil bildirimi gider.
   - Bu kişilerin Kalite paneli menüsünde rozet çıkar, “Okuma onayı beklediğim dokümanlar” tablosunda satır görünür.
3. Bu kişilerden biriyle **Okudum, anladım** → **Onaylıyorum**. Beklenen:
   - Satır kalkar ve rozet düşer.
   - Okuma onayları ekranında satır “Onaylandı” olur.
   - Paneldeki oran artar.
4. **Hatırlatma gönder**: onaylamamış kişilere e-posta gider. Gönderilen sayı bildirimde yazar.
5. **Değişiklik talepleri → Oluştur.** Beklenen:
   - Numara `DDT-<yıl>-0001` olur.
   - Sahip birimin yöneticisine bildirim ve e-posta gider.
6. Yöneticiyle **Kabul et**. Beklenen:
   - Doküman “Revizyonda” olur ve talep numarası ayrıntıda görünür.
   - Talep edene bildirim gider.
   - Okuyucular hâlâ yürürlükteki revizyonu görür.
   - Notsuz **Reddet** uyarı verir.
7. Revizyondaki belgenin akışını başlatıp nihai sürüme kadar götürün. Beklenen:
   - Doküman kendiliğinden “Yürürlükte” olur ve revizyon numarası bir artar.
   - Talep “Tamamlandı” olur.
   - Okuma onayları yeni revizyon için yeniden dağıtılır. Eski revizyonun onaylanmamış satırları ve rozetleri kalkar; onaylananlar kayıt olarak kalır.
   - Aynı dokümanda kabul edilmiş başka talepler de “Tamamlandı” olur.
   - Elle **Yürürlüğe al** değişiklik özeti ister; özetsiz onaylanmaz.
8. **Yürürlükten kaldır** açıklama ister. Kaldırılan doküman `CH` yetkisi olmayan kullanıcının listesinden kalkar. Bekleyen okuma onayları ve rozetler kalkar; açık talepler kaldırma gerekçesiyle “Reddedildi” olur.
9. **Gözden geçirildi (değişiklik yok)** sonraki gözden geçirme tarihini aralık kadar ileri alır. Tarihi geçmiş doküman panelde “Gecikmiş” görünür.
10. **Önemli:** 2., 3. ya da 6. adımda durum değişmiyorsa bildirin. Bu eylemler M5'teki gibi ek kaydetmeye dayanır (14.7 madde 8).

## 16. Sistem doğrulama paketi

Geliştirme ortamında denenemeyen konuları (`docs/bekleyen-kararlar.md` bölüm B) kurulumda hızla doğrulamak içindir. Her konunun hazır bir yedeği vardır. Tüm bölümlerin etkinleştirmesi bitince (§22 dahil), ilk kabul testinden önce çalıştırın; sorun çıkarsa çıktıyı bana iletin.

### 16.1 `ZDH_VERIFY` (arka uç)

SE38 → `ZDH_VERIFY` (`ZDOCHUB_CORE`). Rapor yalnız okur: veritabanına yazmaz, gizli değer göstermez. Yetki: `ZDH_APP` ACTVT `02`.

| Seçim | Anlamı |
| --- | --- |
| `P_DAYS` | Sertifika bitişine bu kadar günden az kaldıysa FAIL (varsayılan 30). |
| `P_CS` | Content Server deposundan var olan bir sürümü okuyarak erişimi dener. |

Her satır PASS / FAIL / SKIP ve bir ipucu verir:

| Kod | Denetim | FAIL ise |
| --- | --- | --- |
| CFG | `ZDH_CONFIG` temel anahtarları, `ZDH_REPO` etkin depo, `ZDH_SECRET` `OO_JWT` satırı (yalnız var/yok) | 3., 8. ve 13.5. adım |
| B2 | Eylem izi (evrak günlüğü, kalite revizyonu) oluşturmadan ayrı bir istekte yazılmış mı. Kanıt yoksa SKIP olur; 14.7 madde 1 ve 15.7 madde 2 elle denenir. | Eylemlere `ChangedAt` güncellemesi eklenir (bana bildirin). |
| B3 | `ZC_DH_QDoc.CanEdit`, `ZC_DH_QCr.CanDecide` okunuyor | `docs/yedek/B3-session-user.md` |
| B4 | `ZI_DH_QWho` rol kimliğini `ZDH_QDIST` biçiminde veriyor, dağıtım adları dolu | `docs/yedek/B4-bintohex.md` |
| B6 | STRUST sertifika bitişleri (SSL istemci/sunucu, `ZDHOO`), SM20 başarısız giriş (veritabanındaki denetim günlüğü; yedek kaynak `USR02`), Content Server erişimi | Ekranda "—" görünür; bitiş tarihi elle girilir (B6 kabul). |
| B7 | `ZI_DH_OrgAll`, `ZI_DH_RoleCover`, `ZI_DH_UserScope` çalıştıran kullanıcı için okunuyor | Etkinleştirme hatasını bildirin. |

B7 ve B3 çalıştıran kullanıcıya göre sonuç verir: rolü atanmış bir test kullanıcısıyla da çalıştırın.

**Tamam sayılır:** FAIL satırı yok ya da her FAIL için yedek uygulandı.

### 16.2 ABAP Unit (B1, tüm paket)

Bütün sınıfların testleri tek seferde, ana paket `ZDOCHUB` ve alt paketleriyle (`ZDOCHUB_CORE`, `_DOC`, `_ADMIN`, `_RPT`, `_WF`, `_COLLAB`, `_REG`, `_QM`) çalıştırılır:

- **ADT:** `ZDOCHUB` → sağ tık → **Run As → ABAP Unit Test** (alt paketler dahil).
- **SAP GUI:** SE80 `ZDOCHUB` → sağ tık → **Çalıştır → Birim testleri**; ya da SE38 `RS_AUCV_RUNNER` ile paket `ZDOCHUB`, alt paketler işaretli.
- **ATC:** `ZDOCHUB` paketini alt paketleriyle bir ATC denetimine verin; ABAP Unit sonuçları da listelenir.

Kırmızı testin adını ve ileti metnini bildirin.

### 16.3 Yedeklerin uygulanması

`docs/yedek/` altındaki her dosya bir konu içindir: ne zaman gerektiği, değişen nesnelerin tam kaynağı ve üç adımlık uygulama. Kaynakları abapGit üzerinden (dosyayı depoda değiştirip **Pull**) ya da ADT'de nesnenin içeriğini değiştirerek alın; birlikte etkinleştirin, servis bağlamasını yeniden yayınlayın, `ZDH_VERIFY`'ı yeniden çalıştırın. Yedek yalnız FAIL olan konu için uygulanır.

### 16.4 Gerçek `$metadata` karşılaştırması (B5)

1. Tarayıcıda servis adresinin sonuna `$metadata` ekleyip açın (ör. `…/zui_dh_qm/0001/$metadata`) ve XML olarak kaydedin. Her servis için ayrı dosya.
2. Depoda `ui/` klasöründe çalıştırın:

   ```
   node scripts/compare-metadata.mjs <kaydedilen-metadata.xml>
   ```

   Betik aynı şema adlı sahte metaveriyi (`ui/*/webapp/localService/**/metadata.xml`) kendisi bulur; ikinci argümanla belirli bir dosya verilebilir. `--nullable` Nullable farklarını da yazar.
3. `FARK` satırları ekranda boş sütun ya da hata yapar; çıktıyı bana iletin. `bilgi` satırları (yalnız gerçek serviste olan alanlar) zararsızdır.

**Tamam sayılır:** her servis için `Toplam 0 fark.`

## 17. Gizli/tüm birim evrak izni, geri çekme bildirimi, ETag (bekleyen kararlar C3, C5, C10)

Yeni tablo alanı yoktur; abapGit çekmesi yeter.

### 17.1 Etkinleştirme ve birim testleri (arka uç)

1. `ZDOCHUB_REG` içinde yeni CDS `ZI_DH_UserRegApp`'i, sonra `ZI_DH_RegVisible`'ı ve `ZCL_DH_REG`'i etkinleştirin. `ZI_DH_UserRegApp` `ZDH_ROLE_APP` (M7a) tablosunu okur; önce o tablo etkin olmalı.
2. Davranış tanımlarını yeniden etkinleştirin: `ZR_DH_Registry`, `ZC_DH_Registry`, `ZBP_R_DH_REGISTRY`, `ZR_DH_QDoc`, `ZC_DH_QDoc`, `ZBP_R_DH_QDOC`. İkisi artık `etag master ChangedAt` taşır, projeksiyonlar `use etag`.
3. ABAP Unit: `ZCL_DH_REG` (`ltcl_visible`, `ltcl_reg_app`, `ltcl_flow` yeni testleri), `ZCL_DH_QDM` (`withdraw_notifies_requesters`).

> Testler geliştirme ortamında çalıştırılamadı (yalnız abaplint). `use etag` ya da `etag master` etkinleştirme hatası verirse hata metnini bildirin.

### 17.2 Kontrol

1. **C3:** Bir role evrak izinlerinden (`ZDH_ROLE_APP`, alan `REG`) G dışında bir izin verin (ör. `I`), "Gizli evrakı görür" (`G`) vermeyin. Bu roldeki kişi kendi birimindeki gizlilik 2 ve üstü evrakı listede görmez, eylem de yapamaz (040). `G` verilince görür. "Tüm birimlerin evrakını görür" (`A`) verilince kapsamı dışındaki birimlerin evrakı da listelenir. Rolünde hiç evrak izni satırı olmayan kişide eski (M5) kural sürer.
2. **C5:** Açık değişiklik talebi olan dokümanı **Yürürlükten kaldır** → talep sahibinin zilinde ve e-postasında ret bildirimi görünür.
3. **C10:** İki tarayıcıda aynı taslak evrakı açın. Birinde **Düzenle → Taslak kaydet**, ötekinde aynı taslağı yenilemeden kaydedin. Beklenen: ikinci kayıt reddedilir (412, "başka kullanıcı değiştirdi" anlamında ileti); yeniledikten sonra kaydedilir. Kalite dokümanında da eylem (ör. **Gözden geçirildi**) eski görüntüden yapılınca aynı ret gelir.

## 18. Yetkilendirme ekranları (M7a)

Ekranlar: **Organizasyon**, **Roller ve izinler**, **Kullanıcılar**, **Yetki analizi**. Rol atamasına kapsam (kendi birimi, sektör, belirli birim, tüm şirket) ve geçerlilik tarihi eklenir. Rolün uygulama izinleri (paylaşım, evrak, menü, kabinet) ve alan kısıtları (gizle, maskele, salt okunur) bu sürümde zorlanır.

Tüm adımlar SAP GUI ya da ADT'de yapılır. Parola, anahtar ya da sertifika istenmez.

### 18.1 Etkinleştirme sırası

abapGit çekmesi toplu etkinleştirir. Takılan nesne olursa şu sırayla elle etkinleştirin:

1. `ZDOCHUB_CORE`:
   1. İleti sınıfı `ZDH` (154 kapsam/birim, 155 OM eşitlemesi kurulu değil, 156 kilit nedeni zorunlu).
   2. Alan adı `ZDH_ACTION` (yeni değerler `DW` indir, `PR` yazdır, `WF` akış başlat, `SG` imzala). `ZDH_SCOPE` alan adı ve veri öğesi.
   3. Tablolar `ZDH_USER`, `ZDH_USER_LOCK`, `ZDH_ROLE_APP`, `ZDH_FLD_RULE`. Değişen tablolar `ZDH_USER_ROLE` (`SCOPE`, `VALID_FROM`, `VALID_TO`), `ZDH_ORG` (`COST_CENTER`, `COMP_CODE`), `ZDH_ROLET` (`DESCR`). Eski atama satırlarında `SCOPE` boş kalır; boş kapsam "belirli birim" (eski kural) sayılır.
   4. CDS: `ZI_DH_OrgAll`, `ZI_DH_RoleCover`, `ZI_DH_UserScope`, `ZI_DH_UserRoleCount`, `ZI_DH_UserFieldRule`, `ZI_DH_MyFieldRule`.
   5. Sınıf `ZCL_DH_AUTH`, rapor `ZDH_PERM_SEED`.
2. `ZDOCHUB_ADMIN`:
   1. Taslak tabloları `ZDH_USER_D`, `ZDH_USER_LOCK_D`, `ZDH_ROLE_APP_D`, `ZDH_FLD_RULE_D` ve değişen `ZDH_ORG_D`, `ZDH_ROLET_D`, `ZDH_USER_ROLE_D`.
   2. `ZI_DH_UserInfo`; `ZR_DH_User`, `ZR_DH_UserLock`, `ZR_DH_RoleApp`, `ZR_DH_FieldRule` ve değişen `ZR_DH_Org`, `ZR_DH_Role`, `ZR_DH_RoleTx`, `ZR_DH_UserRole`.
   3. Soyut varlıklar `ZA_DH_Count`, `ZA_DH_LockReason`; özel varlıklar `ZC_DH_EffAuth`, `ZC_DH_AuthStep` ve sorgu sınıfı `ZCL_DH_Q_AUTH`.
   4. Projeksiyonlar (`ZC_DH_User`, `ZC_DH_UserLock`, `ZC_DH_RoleApp`, `ZC_DH_FieldRule`, değişen `ZC_DH_Org`, `ZC_DH_Role`, `ZC_DH_RoleTx`, `ZC_DH_UserRole`), DCL'leri ve DDLX'leri.
   5. Davranış tanımları `ZR_DH_User`, `ZC_DH_User`, `ZR_DH_Org`, `ZC_DH_Org`, `ZR_DH_Role`, `ZC_DH_Role`, `ZR_DH_UserRole`, `ZC_DH_UserRole` ve havuzları `ZBP_R_DH_USER`, `ZBP_R_DH_ORG`, `ZBP_R_DH_ROLE`, `ZBP_R_DH_USERROLE`.
3. `ZDOCHUB_DOC`: `ZR_DH_DocIndex`, `ZC_DH_DocIndex` (DCL ile), yeni `ZC_DH_DocIndexMasked` (DCL, DDLX), `ZC_DH_Document`, `ZR_DH_Document` davranış tanımı ve `ZBP_R_DH_DOCUMENT`, `ZCL_DH_Q_CONTENT`. En son servis tanımı `ZUI_DH_MAIN` (yeni kümeler `User`, `UserLock`, `RoleApp`, `FieldRule`, `EffAuth`, `AuthStep`, `DocIndexMasked`).
4. Değişen sınıflar: `ZCL_DH_SHARE`, `ZCL_DH_SHARE_HTTP`, `ZCL_DH_DOC_ACCESS` (`ZDOCHUB_COLLAB`); `ZCL_DH_REG`, `ZI_DH_RegVisible`, `ZI_DH_UserRegApp` (`ZDOCHUB_REG`); `ZBP_R_DH_FLOWINSTANCE`, `ZBP_R_DH_SUBST`, `ZC_DH_Subst` DCL'i, `ZCL_DH_WF_ASSIGN` (`ZDOCHUB_WF`); `ZCL_DH_QDM` (`ZDOCHUB_QM`).
5. `ZUI_DH_MAIN_O4` servis bağlamasını açıp **Publish** deyin (yeni kümeler bağlamaya ancak yeniden yayımlayınca girer).

> Şu yapılar sistemde ilk kez etkinleştirmede doğrulanacak. Hata verirlerse metni bildirin:
>
> - `ZC_DH_DocIndex` DCL'inde `RuleRank is null` koşulu. Reddedilirse `RuleRank`, `ZR_DH_DocIndex`'te `coalesce` ile 0'a çevrilip koşul `RuleRank <= 1` yapılır.
> - `ZI_DH_UserFieldRule` içinde `ON ... or Rule.doctype = '*'` (M7a Task 11 ile aynı yapı).
> - `ZC_DH_DocIndexMasked` içinde `concat`, `right`, `length` (`lpad` kaldırıldı: uzunluğu sabit ister; maske sabit dört yıldızdır).
> - Projeksiyon `ZC_DH_Document` içinde yeni ilişki `_IndexMasked`.

### 18.2 Birim testleri

ABAP Unit çalıştırın: `ZCL_DH_AUTH` (`ltcl_explain`, `ltcl_scope`, `ltcl_mask` dahil), `ZCL_DH_Q_AUTH`, `ZCL_DH_SHARE`, `ZCL_DH_REG`, `ZCL_DH_Q_CONTENT`, `ZBP_R_DH_FLOWINSTANCE`, `ZCL_DH_DOC_ACCESS`, `ZCL_DH_WF_ASSIGN`, `ZCL_DH_QDM`.

> Testler geliştirme ortamında çalıştırılamadı; yalnız abaplint denetimi yapıldı. Kırmızı test çıkarsa test adını ve iletiyi bildirin.

### 18.3 Veri hazırlığı

1. **İzin tohumu (zorunlu).** M7a ile indirme (`DW`) ve akış başlatma (`WF`) rolde ayrı izin oldu. Tohumsuz kurulumda belgeyi görebilen kişi indiremez ve akış başlatamaz.
   1. SE38 → `ZDH_PERM_SEED` → **P_TEST** işaretli çalıştırın. Rapor, `RD` izni olan her rol ve belge türü için eksik `DW`/`WF` satırlarını listeler, hiçbir şey yazmaz.
   2. Listeyi gözden geçirin. Uygunsa **P_TEST** boş bırakıp yeniden çalıştırın. Rapor tekrar çalıştırılabilir; var olan satıra dokunmaz.
   3. İndirmemesi gereken roller varsa **Roller ve izinler** ekranında o rolün **İndir** sütunundaki işaretleri kaldırıp **Kaydet** deyin.
2. **Şirket adı ve kodu.** Yönetim uygulamasındaki **Ayarlar** (`Config`) ekranında iki anahtar girin: `COMPANY_NAME` (ör. şirketin tam adı) ve `COMPANY_CODE` (SAP şirket kodu). Girilmezse organizasyon ağacının kökü "Şirket" diye görünür.
3. **Kişi eşitleme.** **Kullanıcılar** ekranında **SAP'den eşitle**. Diyalog kullanıcısı (`USTYP = A`) olup kilitli olmayan ve DocHub'da olmayan SAP kullanıcıları eklenir. Rol atamaları elle yapılır.
4. **SAP OM eşitlemesi (isteğe bağlı).** **Organizasyon** ekranındaki **SAP OM'den eşitle** düğmesi, sistemde `ZCL_DH_ORG_SYNC` sınıfı (statik `RUN` yöntemi, sonuç sayısı döner) varsa çalışır. Yoksa ileti 155 gelir; birimler elle bakılır. Bu sınıf DocHub'la gelmez, OM yapınıza göre yazılmalıdır.
5. **Kişilerin ana birimi.** "Kendi birimi" ve "sektör" kapsamları kişinin ana birimine (`ZDH_USER.ORG_ID`) bakar. Ana birimi boş kişide bu iki kapsam hiçbir belge göstermez (Yetki analizinde 4. adım "Ana birim tanımlı değil"). Eşitlemeden sonra **Kullanıcılar** ekranında her kişinin birimini kontrol edin.

### 18.4 Kontrol

1. **Organizasyon:** ağaçta şirket, sektörler ve birimler görünür; sayılar birimin ve altının kişileridir. **Birim ekle** ile yeni birim ağaca eklenir.
2. **Kullanıcılar:** bir kişiye **Rol ata** ile kapsamı "Tümü" (tüm şirket) olan bir rol verin; atama listesinde görünür. Kapsamı "Belirli birimler" seçip birim boş bırakırsanız kayıt reddedilir. **Kilitle** nedensiz kaydedilmez; nedenli kilitten sonra durum "Kilitli", **Kilidi aç** ile "Aktif".
3. **Yetki analizi:** kilitli bir kişi seçin; izni olan hücreler `✕`, hücreye tıklayınca "Reddedildi". Kilitsiz kişide `✓` hücresi "İzinli" ve kaynak rolleri (rol · kapsam) gösterir. **Belge ile test et** alanına bir belge başlığı ya da 32 haneli belge kimliği girin: "Görebilir"/"Göremez"; olmayan değerde "Belge bulunamadı.".
4. **Roller ve izinler:** bir rolde matris onay kutusunu değiştirip **Kaydet** → "Rol kaydedildi, değişiklik denetim günlüğüne yazıldı". SE16 `ZDH_ROLE_PERM`'de satır değişir; denetim günlüğünde kayıt vardır.
5. **Paylaşım izinleri:** bir rolün **Paylaşım** sekmesinde yalnız "Kurum içi kişiyle paylaşabilir"i işaretleyin. Bu roldeki kişi dış e-posta paylaşımı yapamaz (100). "En uzun bağlantı süresi" 7 gün iken 30 günlük bağlantı reddedilir (104). Rolünde hiç paylaşım satırı olmayan kişide eski kurallar sürer.
6. **Evrak izinleri:** **Kabinet ve evrak** sekmesinde yalnız "Giden evrak kaydet"i işaretleyin; bu roldeki kişi gelen evrak oluşturamaz (040). "Havale et" verilmeyen kişi havale edemez (040).
7. **Menü:** yönetici olmayan bir kişiye **Uygulama izinleri**nden yalnız "Organizasyon yönetimi"ni verin; sol menüde Yetki grubunda yalnız Organizasyon görünür.
8. **Alan kısıtı:** bir role `ZFI_INV` için bir dizin alanına "Maskele" kuralı ekleyin. Yalnız bu role sahip kişi belgenin **Index** tablosunda alanı görmez; **Masked index** tablosunda değer `******7890` biçiminde görünür. Kişiye kuralsız ikinci bir rol verilince alan normal görünür (en serbest kural kazanır). "Salt okunur" kuralında alan görünür ama düzenlenemez.
9. **İndirme ve akış:** `ZDH_PERM_SEED` sonrası belge indirme ve **Akış başlat** eskisi gibi çalışır. Bir rolde **İndir** kaldırılınca yalnız o role sahip kişi indiremez (içerik boş döner, denetim günlüğüne `DENY`).

## 19. Sistem ekranları (M7b)

Ekranlar: **Entegrasyonlar**, **Depolar ve sunucular**, **Denetim günlüğü**, **Çöp kutusu**, **Ayarlar** ve panodaki **İçerik sunucusu yanıt süresi** kartı. Ekranlar yöneticiye (`ZDH_APP` `ACTVT 02`) açıktır; çöp kutusunu herkes görür, kalıcı silmeyi yalnız yönetici yapar.

Parola, anahtar ya da sertifika istenmez. Bağlantı kimlik bilgileri SM59'da, sertifikalar STRUST'ta durur.

### 19.1 Etkinleştirme sırası

abapGit çekmesi toplu etkinleştirir. Takılan nesne olursa şu sırayla elle etkinleştirin:

1. `ZDOCHUB_CORE`:
   1. İleti sınıfı `ZDH` (157 "Yalnız çöp kutusundaki belgeler kalıcı silinebilir"). Alan adı `ZDH_DOC_STATUS` (yeni değer `X` siliniyor), `ZDH_NOTIF_KIND` (`TRASH_DUE`, `PURGE_REQ`).
   2. Yeni tablolar `ZDH_SERVER`, `ZDH_INT_CFG`, `ZDH_INT_LOG`. Değişen tablolar `ZDH_REPO` (`SERVER_ID`, `SEC_MODE`), `ZDH_AUDIT` ve `ZDH_ACCESS_LOG` (`IP`, `CHANNEL`).
   3. Arayüz `ZIF_DH_HTTP_PROBE`; sınıflar `ZCL_DH_HTTP_PROBE`, `ZCL_DH_INT_LOG`, `ZCL_DH_SERVER`, `ZCL_DH_INT_TEST`, `ZCL_DH_SYS_STAT`, `ZCL_DH_Q_SYS`; değişen `ZCL_DH_AUDIT`, `ZCL_DH_CONFIG`, `ZCL_DH_LANGUAGE`, `ZCL_DH_SETUP`, `ZCL_DH_STORAGE_CS`.
   4. CDS `ZI_DH_UserLang` (değişti: tercih yoksa `DEFAULT_LANG`).
2. `ZDOCHUB_ADMIN`:
   1. Taslak tablosu `ZDH_REPO_D` (değişti).
   2. `ZR_DH_Server`, `ZR_DH_IntCfg`, değişen `ZR_DH_Repo`; soyut varlıklar `ZA_DH_TestResult`, `ZA_DH_TestSum`.
   3. Projeksiyonlar `ZC_DH_Server`, `ZC_DH_IntCfg`, `ZC_DH_IntLog`, `ZC_DH_AuditEvent`, `ZC_DH_RepoStat`, `ZC_DH_RepoMonth`, değişen `ZC_DH_Repo`, `ZC_DH_AccessLog`; DCL'leri ve DDLX'leri.
   4. Davranış tanımları `ZR_DH_Server`, `ZC_DH_Server`, `ZR_DH_IntCfg`, `ZC_DH_IntCfg`, değişen `ZR_DH_Repo`; havuzlar `ZBP_R_DH_SERVER`, `ZBP_R_DH_INTCFG`, değişen `ZBP_R_DH_REPO`, `ZBP_R_DH_USERROLE`.
3. `ZDOCHUB_DOC`: `ZC_DH_Trash`, sınıf `ZCL_DH_TRASH`, rapor `ZDH_TRASH_JOB`; değişen `ZR_DH_Document` / `ZC_DH_Document` davranış tanımları (`purge`, `requestPurge`) ve `ZBP_R_DH_DOCUMENT`. En son servis tanımı `ZUI_DH_MAIN`.
4. `ZDOCHUB_RPT`: `ZC_DH_RptServerMs`, değişen `ZCL_DH_MAIL`; servis tanımı `ZUI_DH_RPT`.
5. `ZDOCHUB_COLLAB`: değişen `ZCL_DH_SHARE`, `ZCL_DH_SHARE_HTTP`, `ZCL_DH_OO_HTTP`, `ZCL_DH_Q_COLLAB`, `ZC_DH_ShareRules` (`DefaultDays`).
6. `ZUI_DH_MAIN_O4` ve `ZUI_DH_RPT_O4` servis bağlamalarını açıp **Publish** deyin.

> Şu yapılar sistemde ilk kez etkinleştirmede doğrulanacak. Hata verirlerse metni bildirin:
>
> - `ZI_DH_UserLang` içinde `cast(substring(Cfg.conf_value,1,2) as zdh_lang)` ve iç içe `coalesce`.
> - `ZC_DH_AuditEvent` içindeki üç kollu `union all` (denetim, erişim günlüğü, akış görevi kararları).

### 19.2 Birim testleri

ABAP Unit çalıştırın: `ZCL_DH_INT_LOG`, `ZCL_DH_INT_TEST`, `ZCL_DH_SERVER`, `ZCL_DH_SYS_STAT`, `ZCL_DH_TRASH`, `ZCL_DH_AUDIT`, `ZCL_DH_CONFIG`, `ZCL_DH_LANGUAGE`, `ZCL_DH_SETUP`, `ZCL_DH_SHARE`, `ZBP_R_DH_DOCUMENT`, `ZCL_DH_TEXT_CDS_TEST` (`ltcl_user_lang`).

> Testler geliştirme ortamında çalıştırılamadı; yalnız abaplint denetimi yapıldı. Kırmızı test çıkarsa test adını ve iletiyi bildirin.

### 19.3 Veri hazırlığı

1. **Tohum.** SE38 → `ZDH_SETUP` çalıştırın (tekrar çalıştırılabilir, var olan satıra dokunmaz). `ZDH_INT_CFG`'ye 9 entegrasyon satırı (`ALINK`, `CS`, `HR`, `SSO`, `MAIL`, `ESIGN`, `OCR`, `API`, `SCAN`) ve eksik `ZDH_CONFIG` varsayılanları (`TRASH_DAYS` 30 dahil) eklenir. `DEFAULT_LANG` bilerek tohumlanmaz: boş kaldıkça dil tercihi olmayan kişi SAP oturum dilini görür. Bir değer seçilirse (ör. `uz`) tercihi olmayan **herkesin** arayüz dili ve sunucu metinleri o dile geçer; kurum kararıyla seçin.
2. **İçerik sunucuları (`ZDH_SERVER`).** Content Server bilgileri geldiğinde (§8) **Depolar ve sunucular → Sunucu ekle** ile her sunucuyu girin:
   - **Sunucu kimliği** (ör. `CS-PRD-01`), **açıklama** (ör. "Felaket kurtarma kopyası").
   - **Adres:** tam adres, şema ve yol dahil, ör. `https://cs01.<alan>:1090/ContentServer/ContentServer.dll`. Sınama bu adrese `?serverInfo&pVersion=0047` ekler.
   - Ya da **SM59 hedefi** (tür G): hedef doluysa adres yerine o kullanılır. Hedefin kimlik bilgileri ve sertifikası SM59/STRUST'ta durur.
   - **Sertifika bitişi:** yalnız tarih. 30 günden az kalınca kart uyarı gösterir.
   - Her yoklama en çok 5 saniye bekler; yanıt gelmeyen sunucu Çevrimdışı sayılır.
3. **Depo ↔ sunucu.** **Depo ve sunucu kayıtları** (yönetim uygulaması, Depolar) → her depoda **Sunucu** ve **Güvenlik** (`İmzalı URL`, `İmzalı URL · şifreli`) alanını doldurun → **Kaydet**.
4. **Entegrasyon hedefleri (`ZDH_INT_CFG`).** **Entegrasyonlar → Yapılandır** ile gerekiyorsa SM59 hedef adını girin. Hedef boşsa test "Yapılandırma tamam" döner; dolu HTTP hedefinde (tür G/H) bağlantı yoklanır, yalnız 2xx/3xx yanıt başarı sayılır (401/404 hata); ABAP RFC hedefinde (tür 3) yalnız hedefin varlığı denetlenir, bağlantıyı SM59 sınar. Planlanan entegrasyonlarda (`ESIGN`, `OCR`) test "Sağlayıcı seçilmedi" der.
5. **E-posta göndereni.** `ZDH_CONFIG` → `MAIL_SENDER` boşsa e-posta testi hata verir.
6. **Çöp kutusu işi.** SM36 → iş adı `ZDH_TRASH_JOB`, adım: rapor `ZDH_TRASH_JOB`, değişkende (variant) **Çalışma tarihi boş** bırakılır (boşsa iş o günün tarihini kullanır; tarih yazılırsa iş her gece aynı günü işler), başlangıç her gün **03:00**, periyodik. İş, süresi **o gün** dolan çöp belgeleri için yöneticilere bir kez bildirim gönderir (iş bir gün çalışmazsa o günün belgeleri bildirilmez; çöp kutusu ekranında "0 gün" görünür); **kendiliğinden silmez**. Silme yönetici onayıyla ekrandan yapılır.

### 19.4 Bu sürümde uygulanan ve uygulanmayan ayarlar

**Ayarlar** ekranındaki her değer `ZDH_CONFIG`'e yazılır ve denetim günlüğüne girer. Arka uçta şu an kullanılanlar:

| Anahtar | Nerede uygulanır |
|---|---|
| `MAX_FILE_MB`, `ALLOWED_EXTENSIONS` | Yükleme denetimi |
| `TRASH_DAYS` | Çöp kutusu kalan gün ve `ZDH_TRASH_JOB` |
| `SHARE_DEFAULT_DAYS` | Paylaşım penceresinin varsayılan süresi (1–365, dışında 7) |
| `DEFAULT_LANG` | Dil tercihi olmayan kullanıcının arayüz dili (`tr/en/ru/uz`) |

Kaydedilen ama **henüz uygulanmayan** anahtarlar (ilgili özellik gelince bağlanır): `TIMEZONE`, `DATE_FORMAT`, `CURRENCY`, `VIRUS_SCAN` (SAP VSI profili kurulunca), `PDFA`, `SESSION_MIN` (oturum süresi SICF/profil parametresinde kalır), `WATERMARK`, `BULK_APPROVAL`, `DOC_NO_FORMAT`, `RETENTION_YEARS`, `DESTROY_APPROVAL`.

### 19.5 Kontrol

1. **Entegrasyonlar:** 9 kart görünür. **SAP Content Server** kartında **Test** → sunucular tanımlıysa "Bağlantı başarılı" ve sayılar; tanımlı değilse "Sunucu tanımlı değil". Her test **Son entegrasyon çağrıları** tablosuna ve SE16 `ZDH_INT_LOG`'a satır ekler.
2. **Depolar ve sunucular:** **Tümünü test et** → her kartta durum, yanıt süresi ve disk doluluğu tazelenir (`ZDH_SERVER-LAST_TEST_AT`). Durum kuralı: çalışıyor ve 500 ms altı → Çevrimiçi; yavaş ya da disk ≥ %90 → Uyarı; yanıt yok → Çevrimdışı. Depo tablosunda belge sayısı ve boyut görünür; grafikler aylık büyümeyi ve 30 günlük okuma/yazma hatalarını gösterir.
3. **Denetim günlüğü:** bugünün tarihi seçili; grafik saat bazında işlemleri, tablo kayıtları gösterir. Kişi, işlem, kanal ve belge süzgeçleri çalışır; **Excel** indirilir. **IP** sütunu: `ZCL_DH_AUDIT` IP'yi `TH_USER_INFO` ile alır. Fiori (HTTP) oturumunda bu alan boş gelebilir; boşsa bildirin, adres `CL_HTTP_SERVER` üzerinden alınacak şekilde değiştirilir.
4. **Çöp kutusu:**
   1. Bir belgeyi silin; çöp kutusunda görünür, **Kalan** = `TRASH_DAYS`.
   2. **Geri yükle** → belge eski yerinde, durum Aktif.
   3. Yönetici olmayan kişi **Seçilenleri kalıcı sil** → "Yönetici onayı istendi"; yöneticilere bildirim gider.
   4. Yönetici kalıcı siler → onay penceresinden sonra belge ve sürümleri depodan ve `ZDH_DOC`'tan silinir. **Kayıt sırası kontrolü:** silme RAP kayıt evresinde (`save_modified`) yapılır. Silmeden sonra SE16'da belge `ZDH_DOC`'ta kalmışsa (durum `X`), ekranda yeniden **kalıcı sil** deyin ve durumu bildirin.
   5. Çöpte olmayan bir belge için kalıcı silme ileti 157 verir.
   6. Bir evraka ya da kalite dokümanına bağlı ya da süren akışı olan belge kalıcı silinemez (ileti 158); önce bağ kaldırılır ya da akış biter. Silinen belgenin paylaşım bağlantıları, ilişkileri (iki yön), işaretlemeleri, takipleri, Office oturumları ve nihai sürüm istekleri de silinir.
   7. Bildirimler: yöneticinin bildirim listesinde "… kalıcı silme onayı istiyor: <başlık>" ve "Çöp kutusunda süresi doldu: <başlık>" görünür; tıklayınca Çöp kutusu açılır.
5. **Ayarlar:** `SHARE_DEFAULT_DAYS` = 14 kaydedin; bir belgede **Paylaş** → süre "Özel tarih", bugün + 14. `DEFAULT_LANG` = `ru` kaydedin; dil tercihi olmayan bir kullanıcı (SE16 `ZDH_USER_PREF`'te satırı yok) uygulamayı Rusça açar.
6. **Pano:** yönetici olarak **Kartlar** menüsünde "İçerik sunucusu yanıt süresi" görünür; kart son 30 günün günlük ortalamasını sunucu başına çizer (sunucu testleri ve depo çağrıları `ZDH_INT_LOG`'tan).

## 20. Belge türleri ve kabinet şablonları (M7c)

Ekranlar: **Belge türleri ve indeksler** ve **Kabinet şablonları** (menü Yapılandırma). İkisi de yönetim ekranıdır; uygulama izni `DTYPE`. Seçim listeleri (değer listeleri) Fiori Elements yönetim sayfasında kalır; Belge türleri ekranındaki **Seçim listeleri** düğmesi o sayfayı açar.

Parola, anahtar ya da sunucu adresi istenmez.

### 20.1 Etkinleştirme sırası

abapGit çekmesi toplu etkinleştirir. Takılan nesne olursa şu sırayla elle etkinleştirin:

1. `ZDOCHUB_CORE`:
   1. İleti sınıfı `ZDH`: 158 (artık üreticide), 160–165 (şablon denetimi ve yayın iletisi). Alan adı `ZDH_NOTIF_KIND` yeni değer `RET_DUE`.
   2. Değişen tablolar:
      - `ZDH_DTYPE`: `SAP_OBJ`, `SAP_OBJ_TEXT`, `RET_START`, `LEGAL_BASIS`, `HOLD_ALLOWED`, `FORMATS`, `MAX_MB`, `MAX_VERSIONS`, `MUTE_ASSIGN`, `MUTE_SLA`, `NOTIF_RET90`.
      - `ZDH_DTFLD`: `SAP_SRC`.
      - `ZDH_CAB_TPL`: `PUBLISHED_AT`, `PUBLISHED_BY`.
      - `ZDH_CAB_LVL`: `LVL_NAME`, `META`, `OPEN_MODE`, `SRC`, `INHERIT`, `DYN_AUTH`, `SAP_MATCH`, `AUTO_SUB`.
      - Taslak tabloları da (`…_D`) aynı alanlarla değişir.
   3. Yeni tablo `ZDH_CAB_TPLT` (şablon adı ve açıklaması, dil başına) ve taslağı `ZDH_CAB_TPLT_D`.
   4. Değişen sınıf `ZCL_DH_FILE_RULES` (belge türüne özel biçim ve boyut).
2. `ZDOCHUB_WF`: değişen `ZCL_DH_WF_NOTIFY` (bildirim e-postasını kapatma bayrakları).
3. `ZDOCHUB_ADMIN`:
   1. Sınıflar `ZCL_DH_DTYPE_SUGGEST`, `ZCL_DH_CAB_TPL`.
   2. Soyut varlıklar `ZA_DH_SapObj`, `ZA_DH_FieldSug`, `ZA_DH_TplIssue`; CDS `ZI_DH_CabTplFolders`.
   3. `ZR_DH_CabinetTplTx` ve değişen `ZR_DH_DocType`, `ZR_DH_DocTypeField`, `ZR_DH_CabinetTpl`, `ZR_DH_CabinetLevel`.
   4. Projeksiyonlar `ZC_DH_CabinetTplTx` ve değişen `ZC_DH_DocType`, `ZC_DH_DocTypeField`, `ZC_DH_CabinetTpl`, `ZC_DH_CabinetLevel`; DDLX'leri.
   5. Davranış tanımları `ZR_DH_DocType` / `ZC_DH_DocType` (`suggestFields`), `ZR_DH_CabinetTpl` / `ZC_DH_CabinetTpl` (`validate`, `publish`, `copy`, metin çocuğu); havuzlar `ZBP_R_DH_DOCTYPE`, `ZBP_R_DH_CABINETTPL`.
4. `ZDOCHUB_DOC`: sınıflar `ZCL_DH_RETENTION`, `ZCL_DH_INDEX_REBUILD`; rapor `ZDH_INDEX_JOB`; değişen `ZDH_TRASH_JOB` ve `ZBP_R_DH_DOCUMENT`; en son servis tanımı `ZUI_DH_MAIN`.
5. `ZUI_DH_MAIN_O4` servis bağlamasını açıp **Publish** deyin.

> İlk etkinleştirmede doğrulanacak: `ZI_DH_CabTplFolders` (`count(*)` + `group by`) ve `CabinetTpl`'deki `_Folders.FolderCount` alanı. Hata verirse metni bildirin.

### 20.2 İş planı: indeksleri yeniden oluştur

Ekrandaki **İndeksleri yeniden oluştur** düğmesi işi çalıştırmaz; yalnız gece işinin planlı olduğunu bildirir. İşi bir kez kurun:

1. SM36: iş adı `ZDH_INDEX_JOB`, adım ABAP programı `ZDH_INDEX_JOB` (parametre `P_TYPE` boş = tüm türler).
2. Başlangıç: her gün 01:00, periyodik.
3. İş her indeks satırının arama değerini (`ZDH_INDEX-VALUE_S`) yeniden hesaplar ve değişen satır sayısını iş günlüğüne yazar.

Saklama uyarısı (`NOTIF_RET90`) ayrı iş istemez: var olan `ZDH_TRASH_JOB` her çalışmada `ZCL_DH_RETENTION=>notify_due` çağırır. `ZDH_TRASH_JOB` günlük planlı değilse (§19) planlayın.

### 20.3 Belge türü alanları: hangisi uygulanıyor

| Alan | Durum |
|---|---|
| `FORMATS`, `MAX_MB` | Uygulanır: yüklemede belge türü değeri doluysa genel `ALLOWED_EXTENSIONS` / `MAX_FILE_MB` yerine geçer (0 / boş = genel ayar) |
| `MUTE_ASSIGN`, `MUTE_SLA` | Uygulanır: işaretliyse akış adımı atama ve SLA aşımı e-postası gitmez; uygulama içi bildirim kalır. Ekranda ters gösterilir ("e-posta gönder" çipi) |
| `NOTIF_RET90` | Uygulanır: saklama süresinin bitmesine tam 90 gün kalan belgeler için yöneticilere bir kez bildirim |
| `WF_ID`, `WF_START`, `RETENTION_MONTHS`, `RET_ACTION` | Önceden uygulanıyordu |
| `SAP_OBJ`, `SAP_OBJ_TEXT`, `SAP_SRC` | Bilgi ve **SAP'den alan öner** için (DD03L'den en çok 3 öneri) |
| `RET_START`, `LEGAL_BASIS` | Saklanır; saklama hesabı şimdilik oluşturma tarihinden yapılır |
| `MAX_VERSIONS` | Saklanır, uygulanmaz (eski sürüm silmek geri alınamaz; ayrı karar) |
| `HOLD_ALLOWED` | Saklanır; hukuki kilit (M8) bu bayrağı okuyacak |

Kabinet şablonunda **Yayınla** yalnız yayın tarihini ve kişiyi yazar. Klasörlerin kalıba göre açılması Kabinetler ekranının (M7d) işidir.

### 20.4 Kontrol

1. **Belge türleri:** liste belge sayısına göre sıralı; ilk tür seçili, 4 KPI (belge, indeks alanı, indeksi eksik, saklama). Sayılar `ZUI_DH_RPT` `RptQuality`'den gelir.
2. **SAP'den alan öner:** **Genel** sekmesinde SAP nesne türü `BKPF` olan bir türde düğmeye basın → tanımlı olmayan en çok 3 alan tabloya eklenir. **Kaydet** → alanlar `ZDH_DTFLD`'de.
3. **Kayıt hatası:** aynı belge türünü başka bir oturumda (Fiori Elements yönetim sayfası) düzenlemeye açık bırakın, bu ekranda bir değer değiştirip **Kaydet** deyin. Kilit iletisi gelir; SE16 `ZDH_DTYPE`'ta eski değer kalır. Öbür oturumu kapatıp yeniden **Kaydet** → kayıt geçer (bu ekranın taslağı geride kalmamıştır).
4. **Yükleme kuralı:** bir türde **İzin verilen biçimler** `pdf`, **En büyük dosya** 1 MB kaydedin. O türe `.docx` yükleyin → ileti 002; 2 MB PDF → boyut iletisi. Alanları boşaltınca genel ayar geçerli olur.
5. **Bildirim bayrakları:** bir türde "Akış adımı atandığında e-posta" çipini kapatın. O türden bir belgenin akışında görev açılınca e-posta gitmez (SOST'ta yok), uygulama içi bildirim gelir.
6. **Kabinet şablonları:** K1 seçili; zincirde düzeyler, önizlemede örnek değerler. Kalıba var olmayan bir alan yazıp **Doğrula** → ileti 162 listede. Düzeltip **Yayınla** → ileti 165; SE16 `ZDH_CAB_TPL-PUBLISHED_AT` dolu. **Kopyala** → `<kod>_K` adlı yeni şablon, düzeyler aynı.
7. **İndeks işi:** SM37'de `ZDH_INDEX_JOB` 01:00'de çalışmış, günlükte değişen satır sayısı.

## 21. Belge gezgini, Kabinetler, Belge yükle (M7d)

Ekranlar:
- **Belge gezgini** (`explorer`): koşul satırları, kayıtlı aramalar, toplu indirme, akış başlatma, Excel.
- **Kabinetler** (`cabinets`): şablondan klasör, kabinet izinleri V/C/U/A/X, otomatik bağlantı.
- **Belge yükle**: prototip düzeni, SAP'den doldurma, taslak, gizlilik.

Belge detayında iki yenilik var: **Yetki analizinde aç** ve taslak için **Arşivle**.

Parola, anahtar ya da sunucu adresi istenmez.

### 21.1 Etkinleştirme sırası

abapGit çekmesi toplu etkinleştirir. Takılan nesne olursa şu sırayla elle etkinleştirin:

1. `ZDOCHUB_CORE`:
   - İleti sınıfı `ZDH`: 166 (klasöre belge ekleme izni yok), 167 (şablon yayınlanmamış), 168 (alan boş), 170 (yeni belge yalnız A ya da D), 171 (yalnız taslak arşivlenir).
2. `ZDOCHUB_DOC`:
   1. Alan adı `ZDH_DOC_STATUS` yeni değer `D` (Taslak).
   2. Tablo `ZDH_FOLDER` yeni alanlar `LVL_SEQ`, `META`, `NO_INHERIT`.
   3. Sınıflar:
      - yeni: `ZCL_DH_CAB_AUTH`, `ZCL_DH_CAB_OPEN`, `ZCL_DH_Q_CABFOLDER`, `ZCL_DH_SAP_FILL`;
      - değişen: `ZCL_DH_FOLDER_ACL_CALC`, `ZCL_DH_SEARCH`, `ZCL_DH_Q_SEARCH`.
   4. Soyut varlıklar `ZA_DH_FolderGrant`, `ZA_DH_FolderInherit`, `ZA_DH_FolderRef`, `ZA_DH_NewCabinet`, `ZA_DH_OpenChild`.
   5. Özel varlıklar `ZC_DH_CabFolder`, `ZC_DH_CabFolderAcl`, `ZC_DH_CabRolePerm`.
   6. Değişen CDS:
      - `ZI_DH_FolderUserRule` (rol kolu `ZI_DH_RoleCover` ile);
      - `ZR_DH_Folder`, `ZC_DH_Folder` (DDLX ile birlikte);
      - `ZC_DH_SearchResult` (yeni alanlar).
   7. Davranış tanımları ve havuzları:
      - `ZR_DH_Folder` / `ZC_DH_Folder` (`newCabinet`, `openChild`, `grantFolder`, `revokeFolder`, `removeFolder`, `setInherit`), havuz `ZBP_R_DH_FOLDER`;
      - `ZR_DH_Document` / `ZC_DH_Document` (`archive`, klasör U denetimi 166), havuz `ZBP_R_DH_DOCUMENT`.
3. `ZDOCHUB_ADMIN`:
   - soyut varlıklar `ZA_DH_SapFill` ve `ZA_DH_IndexValue`;
   - `ZR_DH_DocType` / `ZC_DH_DocType` (`fillFromSap` fonksiyonu), havuz `ZBP_R_DH_DOCTYPE`;
   - değişen `ZCL_DH_Q_AUTH` (belge kimliği tireli de kabul edilir).
4. `ZDOCHUB_COLLAB`:
   - tablo `ZDH_SAVED_SRCH`;
   - `ZR_DH_SavedSearch`, `ZC_DH_SavedSearch` (DCL ve DDLX ile birlikte), davranış tanımları, havuz `ZBP_R_DH_SAVEDSEARCH`;
   - değişen `ZCL_DH_NOTIF` (`folder_doc`: klasör takibi bildirimi);
   - en son servis tanımı `ZUI_DH_COLLAB`.
5. `ZDOCHUB_DOC`: en son servis tanımı `ZUI_DH_MAIN`.
6. Servis bağlamaları `ZUI_DH_MAIN_O4` ve `ZUI_DH_COLLAB_O4`'ü açıp **Publish** deyin. Yayın zaten varsa yeniden yükleyin (`/IWFND/V4_ADMIN` → hizmet grubunu yenile).
7. Arayüz: `zdh.lib`, `zdh.main`, `zdh.upload`, `zdh.explorer` yeniden dağıtılır (`docs/toplu-kurulum.md` §8'deki sırayla).

> İlk etkinleştirmede doğrulanacak: kabinet eylemleri `static action ( authorization : none )` olarak tanımlı; izin denetimi eylemin içinde yapılır. Söz dizimi reddedilirse metni bildirin.

### 21.2 Kabinet izinleri

Kabinet izinleri **Roller** ekranında (menü Yetkilendirme) verilir. Her rol için kabinet başına beş harf vardır:

| Harf | Anlamı | Nerede denetlenir |
|---|---|---|
| V | Görüntüle | Kabinet ağacı (`ZC_DH_CabFolder`); V'siz kökün hiçbir klasörü görünmez |
| C | Alt klasör aç | `openChild` |
| U | Belge ekle | Belgeyi klasöre bağlarken (yükleme ya da bağlantı), ileti 166 |
| A | Klasör yetkisi ver/al, devralmayı değiştir | `grantFolder`, `revokeFolder`, `setInherit` |
| X | Boş klasörü sil | `removeFolder` (dolu klasörde ileti 041) |

Kurallar:
- Kişinin geçerli rollerinin harfleri birleşir (VEYA). Geçerli rol, süresi geçmemiş, kilitsiz ve kapsamı olan bir rol atamasıdır (`ZI_DH_RoleCover`).
- Sistem yöneticisi (`ZDH_APP 02`) tüm harflere sahiptir.
- **Taşı** ve **Yeni kabinet** yalnız yöneticidedir.

Kurulumdan önce izin verilmemiş kabinetler yönetici dışındakilere görünmez. İlk iş olarak roller ekranında kabinet izinlerini verin.

Klasör kuralları (`ZDH_FOLDER_ACL`) artık kapsam türüne uyar. Klasörün birimi doluysa rol kuralı yalnız o birimi kapsayan rol atamasında geçerlidir. Birimi boş klasörde rolü taşıyan herkese uygulanır.

### 21.3 İlk kabinetin açılışı

1. **Kabinet şablonları** ekranında şablonu **Yayınla**. Yayınlanmamış şablondan kabinet açılmaz (ileti 167).
2. **Kabinetler** → **Yeni kabinet** (yönetici): şablonu ve adı seçin.
3. Kabineti seçip **Alt klasör** deyin. Pencere sıradaki düzeyin üst veri alanlarını ister; ad, düzeyin ad kalıbından üretilir. Boş zorunlu alan ileti 168 verir.
4. Düzeyin otomatik alt klasörleri (ör. Faturalar, Yazışmalar) kendiliğinden açılır.
5. Şablon yayından sonra bozulduysa klasör açılmaz; şablon denetiminin ilk iletisi gösterilir.

Şablonun açılış biçimi `OPEN_MODE = 'S'` (SAP kaydında otomatik açılış) bu aşamada uygulanmaz. Klasörler elle açılır: SAP'de sözleşme açılınca klasör kendiliğinden açılmaz.

### 21.4 SAP'den doldurma

**Belge yükle** ekranında **SAP'den doldur**, türün indeks alanlarından `SAP_SRC` (`TABLO-ALAN`) dolu olanları SAP tablosundan okur.

- Nesne anahtarı boşlukla bölünür ve tablonun anahtar alanlarına eşlenir (MANDT hariç).
- Türün SAP nesnesi tablosu (`SAP_OBJ`) temeldir; başka tablolar anahtar alan **adıyla** eşlenir. Eşlenemeyen tablo atlanır.
- Her tablo okuması `S_TABU_NAM` (ACTVT 03, TABLE = tablo adı) denetimine tabidir. Yükleme yapan kullanıcılara okunacak tablolar için bu yetkiyi verin. Yetki yoksa alan boş kalır, kullanıcı elle doldurur.

Nesne anahtarı belgeye SAP bağlantısı (`ZDH_DOC_OBJ`) olarak yazılır.

### 21.5 Taslak ve arşivleme

- **Taslak kaydet** belgeyi `D` durumunda oluşturur; akış başlamaz. Taslak, belgeyi görmeye yetkili herkese görünür.
- Belge detayındaki **Arşivle** yalnız taslakta görünür. Belgeyi `A` yapar; türün akışı otomatikse (`WF_START = 'A'`) akışı başlatır.
- **Barkodlu toplu tarama** kartının düğmeleri bilgi penceresi açar. Geç arşivleme (barkod) ikinci aşamadadır ve SAP OAC0/OAM1 yapılandırması gerektirir.

### 21.6 Kontrol

1. **Görünürlük:** V izni olmayan bir kullanıcıyla Kabinetler'i açın. O kabinet ağaçta yok; gezginde o kabinetin klasör süzgeci boş gelir.
2. **C:** V'si olan ama C'si olmayan kullanıcıda **Alt klasör** düğmesi kapalı.
3. **U:** U'su olmayan kullanıcı o klasöre yükleme yaptığında ileti 166 gelir; **Buraya yükle** kapalıdır.
4. **Otomatik bağlantı:** "Faturalar" düzeyi SAP eşleşmeli bir sözleşme klasöründe, indeksinde o sözleşme numarasını taşıyan faturalar listelenir. `ZDH_FOLDER_DOC`'ta satır yoktur.
5. **Kayıtlı arama:** gezginde koşullu bir arama kaydedin (**Herkesle paylaş** işaretli). Başka bir kullanıcıda çip görünür ama silinemez.
6. **Toplu indir:** 3 belge seçin → `DocHub-<tarih>.zip`. 51 belge seçilirse ileti gelir, indirme olmaz.
7. **Yetki analizi:** belge detayı → Kimler erişebilir → **Yetki analizinde aç**. Yetki analizi belgeyle açılır ve "Görüntüleyebilir" sonucunu gösterir.
8. **Arşivle:** bir taslağı açıp **Arşivle** deyin. Durum Arşivlendi olur ve düğme kaybolur.

## 22. Hukuki kilit, giden yazı şablonları, CSV ve e-posta içe aktarma (M8)

Bu bölüm dört özellik getirir:
- **Hukuki kilit:** belge detayında **Hukuki kilit koy** / **Kilidi kaldır**. Kilitli belge silinemez, çöpe atılamaz, imha adayı olmaz.
- **Giden yazı şablonları:** Evrak kayıt ekranında **Yazı şablonları** (yönetici). Giden evrakta şablon seçilirse Word yazısı doldurulup evraka eklenir.
- **CSV ile toplu içe aktarma:** Belge yükle ekranında **Toplu içe aktar** kartı.
- **E-posta kutusu:** kural adreslerine gelen postalar Belge yükle ekranında bekler. **Al** formu doldurur ve ekleri ekler.

Parola, anahtar ya da sunucu adresi istenmez. E-posta yalnız SAPconnect (SO50) ile alınır; POP/IMAP hesabı tanımlanmaz.

### 22.1 Etkinleştirme sırası

abapGit çekmesi toplu etkinleştirir. Takılan nesne olursa şu sırayla elle etkinleştirin:

1. `ZDOCHUB_CORE`:
   - İleti sınıfı `ZDH`: 172 (hukuki kilit: silinemez), 173 (tür kilide izin vermiyor), 174 (kilit durumu zaten bu), 175 (yalnız yeni posta işlenir).
   - Değişen `ZCL_DH_AUTH` (yetki analizinde `HOLD` adımı).
2. `ZDOCHUB_DOC`:
   1. Tablo `ZDH_DOC` yeni alanları `HOLD`, `HOLD_REASON`, `HOLD_BY`, `HOLD_AT`.
   2. Tablolar `ZDH_MAIL_RULE` (+ taslak `ZDH_MAIL_RULE_D`), `ZDH_MAIL_IN`, `ZDH_MAIL_ATT`.
   3. Sınıflar:
      - yeni: `ZCL_DH_HOLD`, `ZCL_DH_MAIL_STORE`, `ZCL_DH_MAIL_INBOUND`;
      - değişen: `ZCL_DH_TRASH`, `ZCL_DH_RETENTION`, `ZCL_DH_SEARCH`, `ZCL_DH_Q_SEARCH`.
   4. Soyut varlıklar `ZA_DH_HoldReason`, `ZA_DH_MailDocs`.
   5. CDS:
      - değişen `ZR_DH_Document`, `ZC_DH_Document`, `ZC_DH_SearchResult` (kilit alanları);
      - yeni `ZI_DH_MailVisible`, `ZI_DH_MailAttCount`, `ZR_DH_MailIn`, `ZC_DH_MailInbox`, `ZC_DH_MailAttachment` (DCL ile birlikte);
      - yeni `ZR_DH_MailRule`, `ZC_DH_MailRule` (DCL ve DDLX ile birlikte).
   6. Davranış tanımları ve havuzları:
      - `ZR_DH_Document` / `ZC_DH_Document` (`placeHold`, `releaseHold`; silme ve çöpe atma 172), havuz `ZBP_R_DH_DOCUMENT`;
      - `ZR_DH_MailIn` / `ZC_DH_MailInbox` (`markImported`, `discard`), havuz `ZBP_R_DH_MAILIN`;
      - `ZR_DH_MailRule` / `ZC_DH_MailRule`, havuz `ZBP_R_DH_MAILRULE`.
   7. En son servis tanımı `ZUI_DH_MAIN`.
3. `ZDOCHUB_REG`:
   - tablo `ZDH_LTR_TPL`, sınıf `ZCL_DH_LETTER`;
   - `ZR_DH_LetterTpl`, `ZC_DH_LetterTpl`, davranış tanımları, havuz `ZBP_R_DH_LETTERTPL`;
   - en son servis tanımı `ZUI_DH_REG`.
4. Servis bağlamaları `ZUI_DH_MAIN_O4` ve `ZUI_DH_REG_O4`'ü yeniden yükleyin (`/IWFND/V4_ADMIN` → hizmet grubunu yenile).
5. Arayüz: `zdh.lib`, `zdh.main`, `zdh.upload`, `zdh.explorer`, `zdh.admin` yeniden dağıtılır (`docs/toplu-kurulum.md` §8'deki sırayla).

> `ZCL_DH_MAIL_INBOUND` yerel denetimden (abaplint) geçmez: `IF_INBOUND_EXIT_BCS` arayüzü denetim bağımlılıklarında yok. Sınıf SAP imzasına göre yazıldı (`CREATE_INSTANCE`, `PROCESS_INBOUND`). Etkinleştirmede söz dizimi hatası çıkarsa metni bildirin. Kuyruk ve ekranlar bu sınıftan bağımsız çalışır.

### 22.2 Hukuki kilit

Kilidi koyabilecek kişiler:
- Sistem yöneticisi (`ZDH_APP 02`).
- **Roller** ekranında uygulama izni `HOLD` verilmiş rolü taşıyanlar.

Kilit, yalnız **Hukuki kilit** işareti açık belge türlerinde konur (Belge türleri ekranı, mevcut alan `HOLD_ALLOWED`). İşaret kapalı türde ileti 173 gelir.

Kurallar:
- Kilit koyarken ve kaldırırken gerekçe zorunludur (168). Kilidi koyan, zamanı ve gerekçe belgede görünür; koyma ve kaldırma denetim kaydına `HOLD` olayı olarak yazılır.
- Kilitli belgede silme, çöpe atma ve kalıcı silme 172 ile reddedilir.
- Çöp kutusu ve saklama süresi işleri kilitli belge için bildirim üretmez; belge imha adayı olmaz.
- Belge gezgini listesinde ve belge detayında kilitli belge **Hukuki kilit** çipiyle görünür.
- Yetki analizinde kilitli belgenin silme sorusu "Hukuki kilit" adımında durur.

### 22.3 Giden yazı şablonları

Yönetici, Evrak kayıt ekranının başındaki **Yazı şablonları** düğmesiyle şablonları yönetir:
- Word dosyası (`.docx`, en çok 2 MB) ve ad zorunludur.
- Şablon etkin/pasif yapılabilir, indirilebilir, silinebilir.

Şablon Word'de hazırlanır. Yer tutucular çift süslü parantezle yazılır:

| Yer tutucu | Değer |
|---|---|
| `{{EvrakNo}}` | Evrak numarası (ör. GDN-2026-000123) |
| `{{Tarih}}` | Kayıt tarihi |
| `{{Alici}}` | Karşı taraf (alıcı) |
| `{{Konu}}` | Konu |
| `{{Ilgi}}` | İlgi (bağlı evrak numarası) |
| `{{Birim}}` | Sorumlu birim |
| `{{Hazirlayan}}` | Kaydı yapan kişi |

Word bir yer tutucuyu birden çok parçaya bölse de doldurulur. Listede olmayan yer tutucu olduğu gibi kalır (yazım hatası yazıda görünür). Değerlerdeki `&`, `<`, `>` kaçışlanır.

Kullanım: Evrak kayıt → yön **Giden** → **Şablon** seçilir → kaydet. Yazı `<Evrak no> <Konu>.docx` adıyla evraka eklenir. Evrakta başka dosya yoksa yazı ana belge olur. Doldurma başarısız olursa evrak kayıtlı kalır; hata gösterilir, yazı elle eklenir.

Şablonları okuma herkese açıktır (`ZC_DH_LetterTpl` yapılandırma görünümü); yazma yalnız yöneticidedir.

### 22.4 CSV ile toplu içe aktarma

Belge yükle → **Toplu içe aktar** kartı → **CSV ile içe aktar**:
1. CSV listesini seçin (UTF-8, `;` ya da `,` ayırıcı; ilk satır başlık; en çok 500 satır).
2. Belge dosyalarını seçin (çoklu seçim).
3. **Denetle**: her satır için durum ve hata gösterilir.
4. **İçe aktar**: hazır satırlar sırayla yüklenir; hedef klasör formdaki klasördür. **Taslak olarak aktar** işaretliyse belgeler taslak oluşur.

Sütunlar:

| Sütun | Zorunlu | Anlamı |
|---|---|---|
| `Dosya` | evet | Seçilen dosyalardan birinin adı |
| `Tur` | evet | Belge türü kodu (büyük/küçük harf fark etmez) |
| `Baslik` | hayır | Belge başlığı |
| `Birim` | hayır | Birim kodu (`Org.Code`) |
| `Gizlilik` | hayır | 1–4; boşsa türün varsayılanı |
| Türün alan adları | türe göre | İndeks değerleri. Sayı `1.234,56`, tarih `GG.AA.YYYY`, liste değeri kod olarak |

Örnek:

```
Dosya;Tur;Baslik;Birim;VENDOR;DOCDATE;AMOUNT
fatura-0412.pdf;INVOICE;Fatura 0412;EN;V100;13.12.2026;1.234,56
fatura-0413.pdf;INVOICE;Fatura 0413;EN;V100;14.12.2026;980,00
```

Örnekteki `VENDOR`, `DOCDATE`, `AMOUNT` yerine kendi türünüzün alan adlarını yazın. Mükerrer belge bulunan satır atlanır. Elle başlatılan akışlar (WF_START = 'M') CSV ile başlamaz.

### 22.5 E-posta içe aktarma

Akış:
1. Basis, SCOT'ta SMTP **girişini** açar (gelen posta). 10.5'teki gönderim ayarı yetmez; SAP sunucusunun SMTP portu açılmış ve DNS/posta sunucusunda ilgili adresler SAP'ye yönlendirilmiş olmalıdır.
2. SO50'de her DocHub adresi için bir kural: **İletişim türü** İnternet posta, **Alıcı adresi** kuraldaki adres (ör. `fatura@kurum.uz`), **Çıkış adı/sınıfı** `ZCL_DH_MAIL_INBOUND`.
3. Yönetici, Entegrasyonlar ekranındaki **E-posta kuralları** düğmesiyle kuralları tanımlar:
   - **Adres:** SO50'deki alıcı adresi (büyük/küçük harf fark etmez).
   - **Belge türü**, **Birim** (boşsa tüm birimler), **Klasör** (isteğe bağlı): Al'da forma geçer.
   - **Etkin**.
4. Gelen posta kurala uyarsa kuyruğa yazılır. Ekler belge türünün biçim ve boyut kurallarından geçer; uymayan ek alınmaz.
5. Kullanılabilir ek yoksa postanın gövdesi (`<konu>.html` ya da `.txt`) ek olur. Bunu içe aktarabilmek için türün biçimlerine `html` ve `txt` eklenmelidir.
6. Kurala uymayan posta kuyruğa yazılmaz; Entegrasyon günlüğüne `MAILIN` uyarısı düşer.

Kullanıcı tarafı:
- Postayı kuralın türünü taşıyan kullanıcılar görür (rol kapsamı türü ve birimi kapsamalı); yönetici hepsini görür.
- **Al:** tür, birim, klasör ve başlık (konu) forma, ekler yükleyiciye gelir. Kullanıcı indeksi tamamlayıp yükler; belge oluşunca posta kutudan düşer (`markImported`).
- **Yok say:** posta kutudan düşer, belge oluşmaz.
- İşlenmiş postayı ikinci kez almak 175 verir.

Kuyruk temizliği bu aşamada yok: işlenmiş ve yok sayılmış postalar `ZDH_MAIL_IN` / `ZDH_MAIL_ATT`'de kalır. Gerekirse tablo boyutu SE16'dan izlenir.

### 22.6 Birim testleri

SE80 ya da ADT'de ABAP Unit:
- `ZCL_DH_HOLD`;
- `ZCL_DH_TRASH`, `ZCL_DH_RETENTION` (`trash_job_skips_held`, `retention_skips_held`);
- `ZCL_DH_LETTER`;
- `ZCL_DH_MAIL_STORE` (kural eşleşmesi, CC ve büyük/küçük harf, gövde eki, 175).

### 22.7 Kontrol

1. **Kilit:** türde **Hukuki kilit** işaretini açın. Bir belgede **Hukuki kilit koy**: gerekçe girin. Çip görünür; **Çöpe at** 172 verir. **Kilidi kaldır** gerekçeyle çipi kaldırır. Denetim kaydında iki `HOLD` olayı vardır.
2. **Tür izni:** işareti kapalı türde kilit 173 verir.
3. **Şablon:** **Yazı şablonları** → `{{EvrakNo}}` ve `{{Alici}}` içeren bir .docx ekleyin. Giden evrak kaydedin, şablonu seçin. Evrakın eklerinde `GDN-… <konu>.docx` vardır; açınca numara ve alıcı dolu, `{{` kalmamıştır.
4. **CSV:** yukarıdaki örnekle iki dosya içe aktarın; iki belge oluşur. Bilinmeyen türlü bir satır kırmızı kalır, aktarılmaz.
5. **E-posta:** kural adresine ekli bir posta gönderin (adres CC'de de olabilir). SOIN'de posta görünür, Belge yükle → E-posta kutusunda satır çıkar. **Al** → yükle: belge oluşur, satır kutudan düşer.
6. **Kural dışı:** kural adresi olmayan bir alıcıya gönderilen posta kutuda görünmez; Entegrasyon günlüğünde `MAILIN` uyarısı vardır.

## 23. Gözden geçirme düzeltmeleri (14.12.2026)

Toplu kurulumda aşağıdaki nesneler de etkinleştirilir; ayrı bir taşıma gerekmez.

### 23.1 Yeni ve değişen nesneler

| Nesne | Değişiklik |
|---|---|
| `ZDH_DOC` | Yeni alan `STATUS_PREV` (çöpe atılmadan önceki durum). Tablo, `ZR_DH_Document` ve BDEF'ten önce etkinleştirilir. |
| `ZDH` ileti sınıfı | Yeni ileti 176 (içeriği silinmiş belge geri yüklenemez). |
| `ZA_DH_NewDoc` | Yeni soyut varlık: `createWithFile` eyleminin parametresi. `ZR_DH_Document` BDEF'inden önce etkinleştirilir. |
| `ZR_DH_Document` BDEF | Yeni statik fabrika eylemi `createWithFile`; `StatusPrev` salt okunur. |
| Belge servisi | `DocIndexMasked` servise açıldı; servis bağlaması yeniden yayımlanır. |
| `ZDH_TRASH_JOB`, `ZDH_KPI_JOB` | Yeni parametre `P_DATE`. Varyantta **boş** bırakılır; boşsa iş günün tarihini kullanır. |
| `ZI_DH_UserAddr` | Yeni görünüm varlığı (`USR21` + `ADRP`); `USER_ADDR` yerine. `ZI_DH_UserInfo`, `ZI_DH_WfUserVH`, `ZR_DH_FlowInstance`, `ZR_DH_Task`, `ZC_DH_WfLog`, `ZC_DH_RecentActivity`'den önce etkinleştirilir. |
| `ZC_DH_FolderName` | Yeni özel varlık (yalnız görünür klasör adları); belge ve evrak servislerinde `FolderName` artık buna bağlıdır. İki servis bağlaması yeniden yayımlanır. |
| `ZC_DH_FacetCount` | `@Search.searchable` eklendi. |
| İşbirliği BDEF'leri | Altı nesnede `internal update`; `ZR_DH_UserPref` `authorization master ( global, instance )`. |
| Yönetim BDEF'leri | `ZR_DH_Repo`, `ZR_DH_DocType`, `ZR_DH_Org`, `ZR_DH_Role`, `ZR_DH_ValueList`: `delete ( precheck )`. |
| `ZDH` ileti sınıfı | Yeni ileti 177 (kayıt kullanımda, silinemez); 118, 129, 165, 176 metinleri kısaltıldı. |
| `ZDH_CONFIG` `MAIL_SENDER` | Artık bütün DocHub e-postalarının gönderen adresi. |

### 23.2 İlk denenecekler

1. Belge yükle ekranından tek dosya yükleyin (`createWithFile`). Hata alınırsa `/IWFND/ERROR_LOG` çıktısını saklayın: ikili parametreli statik fabrika eylemi 7.57'de bu projenin en riskli varsayımıdır.
2. Yönetim ekranında yeni belge türü ve yeni rol oluşturun (üst taslak → satırlar → etkinleştir).
3. Bir taslak belgeyi çöpe atıp geri yükleyin: taslak olarak dönmelidir.
4. İnceleme ekranında iki sürümü karşılaştırın.
5. Dili değiştirin; sayfayı yenileyince seçilen dil kalmalıdır.
6. Kişi adlarının göründüğünü denetleyin (görev listesi, akış günlüğü): `ZI_DH_UserAddr`.
7. Belge sayfasında favori ekleyip kaldırın; 20 karakterden uzun etiket deneyin (sunucu iletisi görünmelidir).
8. Kabinet izni olmayan kullanıcıyla belge yükle ekranını açın: klasör listesi boş olmalıdır.
9. Bir belge türünün kullandığı depoyu silmeyi deneyin: 177 ile reddedilmelidir; kullanılmayan depo silinebilmelidir.
10. Aramada iki belge türü seçin: ikisi de listelenmelidir. Geniş bir indeks koşuluyla (ör. tutar > 0) gerçek hacimde arayın.
11. Bir bildirim e-postası gönderin: SOST'ta gönderen `MAIL_SENDER` adresi olmalıdır.
