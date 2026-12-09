# DocHub Aşama 1 — Kurulum ve kabul testi

Bu belge, kodu sisteme almaktan iki kullanıcıyla kabul testine kadar sırayla izlenir. Her adımın sonunda "Tamam sayılır" satırı vardır. O satır sağlanmadan bir sonraki adıma geçmeyin.

**Mimari.** İki sistem vardır:
- **Arka uç:** S/4HANA 2022, SAP_BASIS 7.57. ABAP kodu, CDS, RAP ve OData V4 servis bağlaması burada durur.
- **Ön uç:** Fiori/Gateway hub, SAP_UI 7.57. UI5 uygulamaları, Launchpad içeriği ve OData V4 servis grubu yayını burada durur.

Sistem bilgileri `docs/sistem-bilgileri.md` içindedir.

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
   - Folder logic: `PREFIX`. Alt paketler `abap/src/core`, `abap/src/doc` ve `abap/src/admin` klasörlerinden gelir.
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

**Tamam sayılır:** SE16'da `ZDH_CONFIG` tablosunda 3 satır var; geliştirme istemcisinde `ZDH_REPO` tablosunda `ZD` satırı var.

## 4. Servis bağlaması ve yayın

### 4.1 Arka uç: servis bağlaması

ADT (Eclipse) ile yapın:

1. `ZUI_DH_MAIN` servis tanımında sağ tık → **New Service Binding**.
2. Alanları doldurun:
   - Ad: `ZUI_DH_MAIN_O4`
   - Tür: **OData V4 - UI**
   - Paket: `ZDOCHUB`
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
| `ZDH_USER` | **SAP Gateway OData V4 Backend Service Group and Assignments** (`G4BA`) → `ZUI_DH_MAIN_O4` | `ZDH_APP` ACTVT `16` |
| `ZDH_ADMIN` | `ZDH_USER` ile aynı | `ZDH_APP` ACTVT `02`, `16` |

Menüdeki öğe `S_SERVICE` yetkisini kendisi üretir.

### 5.2 Ön uç rolleri

| Rol | Menü | Ek |
| --- | --- | --- |
| `ZDH_USER` | Katalog `ZDH_CATALOG_USER` ve grup `ZDH_GROUP_USER` | Hub'da V4 servis grubu için `S_SERVICE` (menüde **SAP Gateway: Service Groups Metadata**, `IWSG`, `ZUI_DH_MAIN_O4`) |
| `ZDH_ADMIN` | Ek olarak katalog `ZDH_CATALOG_ADMIN` ve grup `ZDH_GROUP_ADMIN` | Aynı |

Hub'daki `IWSG` menü öğesinin V4 grubu için adı sürüme göre değişebilir. PFCG listede `ZUI_DH_MAIN_O4` göstermiyorsa SU53 çıktısını bana iletin.

**Test kullanıcıları:**

| Kullanıcı | Arka uç ve ön uç rolü | DocHub rol ataması |
| --- | --- | --- |
| `DH_TEST_A` (yetkili) | Her iki sistemde `ZDH_ADMIN` | Kendi birimine bir DocHub rol ataması (Yönetim → Rol atamaları) |
| `DH_TEST_B` (yetkisiz) | Her iki sistemde `ZDH_USER` | Yok |

**Tamam sayılır:** Rollerin kullanıcı karşılaştırması yeşil (PFCG → **User Comparison**).

## 6. UI dağıtımı (ön uç)

Ön uca altı UI5 projesi dağıtılır. Kütüphane önce gelir. Kullanıcılar yalnız **DocHub ana uygulamasını** (`zdh.main`) açar: sol menüdeki her ekran (belge gezgini, kabinet, yükleme, yapılandırma, yetkilendirme, çöp kutusu, ayarlar) bu uygulamanın içinde açılır; diğer beş proje ona iç içe bileşen olarak yüklenir.

| Proje | BSP uygulaması (UI5 deposu) | Uygulama kimliği |
| --- | --- | --- |
| `ui/zdh.lib` | `ZDH_LIB` | `zdh.lib` (kütüphane) |
| `ui/zdh.explorer` | `ZDH_EXPLORER` | `zdh.explorer` |
| `ui/zdh.upload` | `ZDH_UPLOAD` | `zdh.upload` |
| `ui/zdh.cabinet` | `ZDH_CABINET` | `zdh.cabinet` |
| `ui/zdh.admin` | `ZDH_ADMIN` | `zdh.admin` |
| `ui/zdh.main` | `ZDH_MAIN` | `zdh.main` (ana uygulama, sol menü) |

### Yol A: `npm run deploy` (Fiori araçlarının dağıtıcısı)

Ayarlar her projenin `ui5-deploy.yaml` dosyasındadır. Ortam değişkenleri dağıtımı yapan kişinin terminalinde ayarlanır. Kullanıcı adı ve parolayı araç dağıtım sırasında sorar.

```bash
cd ui
npm ci
npm i -D @sap/ux-ui5-tooling            # bir kez
export DOCHUB_ABAP_URL=https://<ön-uç>:<port>
export DOCHUB_ABAP_CLIENT=<istemci>
export DOCHUB_TRANSPORT=<taşıma isteği>
for p in zdh.lib zdh.explorer zdh.upload zdh.cabinet zdh.admin zdh.main; do (cd $p && npm run deploy); done
```

### Yol B: `/UI5/UI5_REPOSITORY_LOAD` (ek araç gerekmez)

1. Her proje için derleme yapın:

   ```bash
   cd ui/<proje>
   npx ui5 build --clean-dest
   ```

2. Oluşan `dist` klasörünü ZIP'leyin.
3. Ön uçta SE38 → `/UI5/UI5_REPOSITORY_LOAD` raporunu çalıştırın:
   - Ad: tablodaki BSP adı
   - Paket: `ZDOCHUB`
   - Taşıma isteğinizi seçin
   - Yükleme kaynağı: ZIP dosyası
4. Her yüklemeden sonra `/UI5/APP_INDEX_CALCULATE` raporunu çalıştırın. Uygulamaların `zdh.lib`'i, ana uygulamanın da iç içe açtığı dört uygulamayı bulması bu indekse bağlıdır. (İndeks bulamazsa ana uygulama `/sap/bc/ui5_ui5/sap/zdh_<ad>` yollarını kendisi dener; BSP adlarını değiştirmeyin.)

**Tamam sayılır:**
- SICF'te `/sap/bc/ui5_ui5/sap/zdh_main`, `/sap/bc/ui5_ui5/sap/zdh_explorer` (ve diğer dördü) etkin.
- `https://<ön-uç>/sap/bc/ui5_ui5/sap/zdh_lib/library.js` dosyası açılıyor.

## 7. Launchpad içeriği (ön uç)

### 7.1 Anlamsal nesneler

`/UI2/SEMOBJ` ile beş anlamsal nesne oluşturun:
- `DocHub` (ana uygulama — kullanıcıların açtığı tek döşeme)
- `DocHubDocument`
- `DocHubCabinet`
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
| `DocHubCabinet-display` | `zdh.cabinet` / `ZDH_CABINET` | Kabinet. Parametre `Folder` isteğe bağlı. |
| `DocHubUserPref-manage` | `zdh.admin` / `ZDH_ADMIN` | Dilim. Parametre `page=UserPref` (varsayılan değer). |

**`ZDH_CATALOG_ADMIN` — DocHub yönetim:**

| Anlamsal nesne - eylem | Uygulama kimliği / BSP | Döşeme başlığı |
| --- | --- | --- |
| `DocHubAdmin-manage` | `zdh.admin` / `ZDH_ADMIN` | DocHub Yapılandırma |

Döşeme başlıkları Launchpad'de katalog dilinde görünür. Uygulamanın içi kullanıcının DocHub dil tercihiyle açılır.

### 7.3 Gruplar

`/UI2/FLPD_CUST` → **Groups**:
- `ZDH_GROUP_USER`: kullanıcı kataloğundaki dört döşeme
- `ZDH_GROUP_ADMIN`: yönetim döşemesi

SAP_UI 7.57'de alanlar ve sayfalar (`/UI2/FLP_CUS_CONF` → Spaces and Pages) da kullanılabilir. Gruplar plana uygun olan yoldur. Hangisini seçeceğinize kurum standardınız karar verir.

### 7.4 Rollere bağlama

PFCG'de ön uç rollerinin menüsüne katalog ve grubu ekleyin (5.2).

**Tamam sayılır:** `DH_TEST_A` ile Launchpad'de beş döşeme görünüyor; `DH_TEST_B` ile dört döşeme görünüyor (yönetim yok).

## 8. Content Server deposu (bilgiler gelince)

Content Server adresi, sürümü ve OAC0 depo kimliği henüz verilmedi. Bu adım o bilgiler gelince yapılır. Kod hazırdır ve parametriktir.

1. **Basis, arka uçta:** OAC0'da HTTP Content Server deposu tanımlanır.
   - Depo kimliği 2 karakterdir (ör. `CS`).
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
| A3 | **Kabinet**: klasörü seç | Belgeler tabloda görünür. Ağaç haritası klasör boyutunu gösterir. |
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
| `ZDH_KPI_JOB` | `ZDH_KPI_JOB` | Her gün 02:00 | Panel KPI görüntüsünü (`ZDH_KPI_SNAP`) yazar. İlk kurulumda bir kez elle çalıştırın, yoksa panel kutucukları boş kalır. |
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
4. ABAP Unit çalıştırın: `ZCL_DH_WF_*` sınıfları, `ZBP_R_DH_FLOW`, `ZBP_R_DH_FLOWINSTANCE`, `ZBP_R_DH_TASK`, `ZBP_R_DH_SUBST`, ayrıca `ZCL_DH_KPI` ve `ZCL_DH_REPORT`.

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

> **Filigran sınırı.** M3'te filigran yalnız dış görüntüleyicide belgenin üstüne çizilen bir katmandır. “Yalnız görüntüle” paylaşımında indirme düğmesi yoktur, ama alıcı tarayıcının PDF görüntüleyicisinden dosyayı yine kaydedebilir. Sunucu tarafında PDF'e işlenen filigran M4'te gelir; o zamana kadar gerçekten dışarı çıkmaması gereken belgeyi dış bağlantıyla paylaşmayın. Paylaşım penceresi bu notu filigran seçiliyken gösterir.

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
