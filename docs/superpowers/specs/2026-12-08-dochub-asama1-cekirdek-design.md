# DocHub — Aşama 1: Çekirdek katman — Tasarım

Tarih: 2026-12-08 · Durum: onaylandı (kullanıcı cevapları işlendi)
Üst belge (rapor): https://claude.ai/artifact/9Jg5ucM1ndenoaYJ8xio8D
Prototip (ekran tasarımı): https://claude.ai/artifact/Lsqmgkn65dagARnPXehUwj
Sistem bilgileri: `docs/sistem-bilgileri.md` · Kütüphaneler: `docs/gorsellestirme.md`

## 1. Amaç ve neden

DocHub, SAP Content Server'daki belgeleri tek bir Fiori uygulamasından yönetmek için yazılıyor. Aşama 1, sonraki her şeyin üzerine kurulacağı temeli verir: belgeyi saklamak, belge türü ve indeksle tanımlamak, kabinete koymak, bulmak ve kimin neyi gördüğünü denetlemek.

Aşama 1'in sonunda bir kullanıcı DocHub'dan belge yükleyebilir, indekslerini girebilir, kabinette görebilir, indeks ve filtrelerle arayıp bulabilir ve önizleyebilir. Bu, rapordaki ilk geçiş kapısıdır: "Belge yükleme ve arama canlıda".

Aşama 2 (GOS ile SAP ekranlarından ekleme) bu katmanın belge türü, indeks, kabinet ve saklama yapısını doğrudan kullanacak. Bu yüzden bu yapılar Aşama 1'de GOS'u da taşıyacak biçimde kurulur.

## 2. Hedefler

1. **Saklama katmanı, parametrik:** Belge içeriği seçilen saklama yerine yazılır, okunur, silinir. Saklama yeri ve Content Server depo kimlikleri koda yazılmaz; ayar ekranından girilir.
2. **Belge türleri ve indeks alanları:** Tür başına indeks alanları (tip, uzunluk, zorunlu, aranabilir, seçim listesi), saklama süresi, KVKK işareti, mükerrer kuralı.
3. **Kabinet şablonları ve kabinet ağacı:** Şablon tabanlı, sınırsız derinlikte klasör ağacı. Bir belge birden çok klasörde görünebilir.
4. **Yükleme:** Sürükle-bırak çoklu yükleme, belge türü seçimi, indeks girişi, hedef klasör.
5. **Sürüm:** Bir belgeye yeni sürüm yükleme ve sürüm geçmişi (karşılaştırma Aşama 3'te).
6. **Arama:** İndeks alanlarıyla koşullu arama, genel arama çubuğu, faset (filtre özeti) sayıları.
7. **Önizleme:** PDF ve resim (TIFF dahil) tarayıcıda önizleme; diğer türler indirme.
8. **Mükerrer kontrolü:** Aynı içerik (SHA-256 özeti) veya belge türünün tanımlı indeks anahtarıyla aynı değerler yüklenince uyarı; kullanıcı gerekçe yazarak devam edebilir veya vazgeçer.
9. **Yetki:** Rol + organizasyon birimi kapsamı + belge türü + eylem (görüntüle, yükle, değiştir, sil). Klasör yetkisi ve üst klasörden devralma. Yetki CDS erişim kontrolüyle (DCL) zorlanır.
10. **Denetim ve KVKK:** Tüm değişiklikler denetim günlüğüne yazılır (yalnız ekleme). KVKK işaretli belge türlerinde görüntüleme ve indirme de günlüğe yazılır.
11. **Yönetim ekranları:** Organizasyon, roller, kullanıcı–rol atamaları, belge türleri, kabinet şablonları, seçim listeleri, depolar ve ayarlar.
12. **Dört dil:** Arayüz metinleri TR, RU, UZ (Latin), EN. Belge türü, alan ve klasör adları da dile göre çevrilebilir.
13. **Görsel:** Ortak ECharts UI5 kontrolü ve kabinet doluluk ağaç haritası (treemap). Gösterge paneli ve raporlar Aşama 3'te.

## 3. Kapsam dışı (Aşama 1'de yok)

GOS ve SAP ekranlarından ekleme (Aşama 2), barkodlu tarama (Aşama 2), iş akışları ve görev kutusu (Aşama 3), paylaşım (Aşama 3), teslim al/teslim et kilidi (Aşama 3), sürüm karşılaştırma (Aşama 3), gösterge paneli ve raporlar (Aşama 3), REST API (Aşama 3), kalite modülü, e-imza, OnlyOffice, tam metin arama, OCR, e-posta arşivleme, KVKK silme talebi (Aşama 4). Saklama süresi alanı tutulur ama imha süreci Aşama 3'te çalışır.

## 4. Başarısızlık sayılacak durumlar (anti-hedefler)

- Kullanıcının yetkisi olmayan bir belgenin listede, aramada, faset sayısında veya önizlemede görünmesi.
- Depo kimliği, sunucu adresi gibi bir ortam bilgisinin koda sabit yazılması.
- Aşama 2'de GOS'u eklemek için tabloların yeniden tasarlanmasının gerekmesi.
- Silinen bir belgenin denetim kaydının da silinmesi.

## 5. Kısıtlar

- **Mimari:** Ayrı Fiori ön uç (Gateway hub, ABAP 7.52, SAP_UI 7.57) + arka uç S/4HANA 2022 (SAP_BASIS 7.57 SP01). Arayüz ön uçta; tüm ABAP kodu, tablolar ve servisler arka uçta.
- **Ağ:** Tarayıcı yalnız ön uca konuşur; arka uca yalnız Gateway üzerinden (OData) ulaşılır. Arka uçta ayrı bir ICF/REST servisi tarayıcıdan doğrudan erişilemez kabul edilir.
- **İnternet yok varsayımı:** Tüm JS kütüphaneleri uygulamaya paketlenir, CDN kullanılmaz.
- **Ortam bilgisi henüz yok:** Content Server adresi, MaxDB sürümü ve OAC0 depo kimlikleri sonra verilecek. Kod bunlar olmadan derlenip test edilebilmeli.
- **Bu çalışma ortamında SAP sistemi yok:** ABAP kodu burada yalnız statik olarak denetlenebilir (abaplint, v757). Derleme, ABAP Unit ve uçtan uca test müşterinin sisteminde yapılır.
- **Ad alanı:** `Z`, paket `ZDOCHUB` (alt paketler aşağıda). Önekler: tablo `ZDH_`, sınıf `ZCL_DH_`, arayüz `ZIF_DH_`, CDS arayüz `ZI_DH_`, CDS tüketim `ZC_DH_`, kök/RAP `ZR_DH_`.

## 6. Yaklaşımlar

### 6.1 Belge içeriğinin (dosyanın) tarayıcı ile arka uç arasında taşınması

| Yaklaşım | Artı | Eksi |
| --- | --- | --- |
| **A. RAP büyük nesne (LOB) alanı, OData V4** — belge sürümü varlığında `@Semantics.largeObject` | Tek servis, tek yetki modeli; Gateway hub üzerinden çalışır; RAP'in standart yolu | Dosya bellekte taşınır; çok büyük dosyalarda (yüzlerce MB) sınır; hub'da V4 yönlendirmesi doğrulanmalı |
| B. Ayrı OData V2 medya servisi (SEGW, `CREATE_STREAM` / `GET_STREAM`) | Hub'da V2 kesin çalışır; olgun | İkinci bir servis ve ikinci yetki kontrolü; RAP dışı kod |
| C. Arka uçta ICF REST servisi + Web Dispatcher yönlendirmesi | Akışla (streaming) büyük dosya, parçalı yükleme | Ağ ayarı (Web Dispatcher kuralı) gerekir; Basis bağımlılığı; ayrı kimlik doğrulama |

**Seçim: A.** Gerekçe: tek yetki modeli (DCL) hem üst veriyi hem içeriği korur; ek ağ ayarı gerekmez. Tek dosya üst sınırı ayardan gelir (varsayılan 100 MB). Hub'da V4 yönlendirmesi çalışmazsa aynı RAP servisi V2 bağlamasıyla yayınlanır (RAP, servis bağlamasında V2'yi de destekler); büyük nesne V2'de de medya akışı olarak sunulur. C, ileride çok büyük dosya ihtiyacı çıkarsa eklenir.

### 6.2 Saklama yeri

| Yaklaşım | Artı | Eksi |
| --- | --- | --- |
| **A. Saklama arayüzü + değiştirilebilir uygulamalar** (`ZIF_DH_STORAGE`: Content Server uygulaması ve geliştirme için veritabanı uygulaması) | Ortam bilgisi gelmeden geliştirme ve test; ayardan geçiş; birim testinde sahte saklama | Bir soyutlama katmanı daha |
| B. Doğrudan ArchiveLink (`ARCHIV_CONNECTION_INSERT`) | GOS ile aynı yol | Her belgenin bir SAP nesnesine bağlanması gerekir; Content Server olmadan test edilemez |

**Seçim: A.** Content Server uygulaması KPro/HTTP Content Server arayüzünü (`SCMS_DOC_CREATE`, `SCMS_DOC_READ`, `SCMS_DOC_DELETE` ailesi) kullanır; depo kimliği belge türü → depo eşlemesinden gelir. ArchiveLink bağlantısı (TOA01) Aşama 2'de, SAP nesnesine bağlı belgeler için bu katmanın üstüne eklenir. Veritabanı uygulaması yalnız geliştirme/test içindir; üretimde ayar ekranı bunu seçtirmez (sistem rolü üretimse uyarı).

### 6.3 İndeks değerlerinin tutulması

| Yaklaşım | Artı | Eksi |
| --- | --- | --- |
| **A. Satır başına bir değer (EAV): `ZDH_INDEX` (belge, alan, metin değeri, sayı değeri, tarih değeri)** | Yeni alan için tablo değişmez; belge türleri yönetim ekranından tanımlanır | Çok alanlı arama birleştirme gerektirir |
| B. Belge türü başına ayrı tablo | Hızlı ve tip güvenli sorgu | Her yeni tür için geliştirme; yönetim ekranından tanımlanamaz |

**Seçim: A** (prototipte de böyle). Tip ayrık sütunlar (metin, sayı, tarih) sayısal ve tarih aralığı aramasını doğru yapar. Aranabilir alanlar için ikincil indeks (alan + değer) tanımlanır.

### 6.4 Organizasyon kapsamlı yetki

| Yaklaşım | Artı | Eksi |
| --- | --- | --- |
| **A. DocHub kendi rol tablolarını tutar; DCL kullanıcıya göre izinli (birim, belge türü) çiftlerini bir CDS görünümünden okur** | Prototipteki rol/kullanıcı/organizasyon ekranlarıyla uyumlu; iş birimi yöneticisi yönetebilir | PFCG dışı; Basis'in alışık olduğu yer değil |
| B. PFCG yetki nesnesi (`ZDH_DOC`: eylem, belge türü, birim) | Standart SAP yetki yönetimi | Organizasyon ağacı ve klasör devralma PFCG ile ifade edilemez; prototipteki ekranlar boşa çıkar |

**Seçim: A**, artı tek bir PFCG yetki nesnesi yalnız "DocHub'a giriş" ve "DocHub yöneticisi" için. DCL koşulu: belgenin birimi ve türü, kullanıcının izinli çiftleri arasında olmalı **ve** (belge bir klasördeyse) klasör erişimi engellenmemiş olmalı. Gizlilik seviyesi: belgenin seviyesi kullanıcının seviyesini aşamaz.

## 7. Veri modeli (Aşama 1)

Tümü arka uçta, istemci bağımlı. Anahtarlar UUID (RAW16) — RAP managed senaryosu için.

| Tablo | İçerik |
| --- | --- |
| `ZDH_USER_PREF` | Kullanıcı tercihleri: DocHub dili (en/tr/ru/uz), varsayılan klasör |
| `ZDH_CONFIG` | Anahtar–değer ayarlar (saklama yeri, varsayılan depo, en büyük dosya, izin verilen uzantılar, çöp kutusu süresi) |
| `ZDH_REPO` | Depo kaydı: depo kimliği (OAC0), açıklama, saklama yeri türü (CS / DB), etkin |
| `ZDH_ORG`, `ZDH_ORGT` | Organizasyon ağacı (sektör/birim), metinleri |
| `ZDH_ROLE`, `ZDH_ROLET`, `ZDH_ROLE_PERM` | Rol, metinleri, izinler (belge türü × eylem; `*` tüm türler) |
| `ZDH_USER_ROLE` | Kullanıcı × rol × birim kapsamı (birim + alt birimler bayrağı), gizlilik seviyesi |
| `ZDH_DTYPE`, `ZDH_DTYPET` | Belge türü: depo, saklama süresi, KVKK işareti, gizlilik varsayılanı, sürüm modu (otomatik/manuel), metinleri |
| `ZDH_DTFLD`, `ZDH_DTFLDT` | Belge türünün indeks alanları: teknik ad, tip, uzunluk, zorunlu, aranabilir, faset, seçim listesi, sıra; metinleri |
| `ZDH_DUPKEY` | Belge türü başına mükerrer anahtarı oluşturan alanlar |
| `ZDH_VLIST`, `ZDH_VLISTV`, `ZDH_VLISTT` | Seçim listeleri, değerleri, metinleri |
| `ZDH_CAB_TPL`, `ZDH_CAB_LVL` | Kabinet şablonu ve seviyeleri (seviye adı kalıbı, ör. `{BUKRS}` / `{GJAHR}` — Aşama 2'de GOS değişkenleriyle dolacak) |
| `ZDH_FOLDER`, `ZDH_FOLDERT` | Klasör ağacı (üst klasör, şablon, birim), metinleri |
| `ZDH_FOLDER_ACL` | Klasöre özel izin/engel (rol veya kullanıcı), devralma bayrağı |
| `ZDH_DOC` | Belge başlığı: tür, başlık, birim, gizlilik, durum, geçerli sürüm, oluşturan/değiştiren, silindi bayrağı |
| `ZDH_DOC_OBJ` | Belge × SAP nesnesi (nesne türü, anahtar), çoktan çoğa; Aşama 2'de dolar |
| `ZDH_ORG_FLAT`, `ZDH_FOLDER_EFF` | Önceden hesaplanmış ağaç tabloları (DCL için), her değişiklikte yeniden hesaplanır |
| `ZDH_DOC_VER` | Sürüm: sürüm no, dosya adı, MIME türü, boyut, SHA-256, depo, saklama nesne kimliği, yükleyen, zaman |
| `ZDH_FOLDER_DOC` | Belge × klasör (çoktan çoğa) |
| `ZDH_INDEX` | İndeks değerleri (belge, alan, metin/sayı/tarih değeri) |
| `ZDH_CONTENT_DEV` | Yalnız veritabanı saklama uygulaması için içerik (geliştirme/test) |
| `ZDH_AUDIT` | Denetim günlüğü: zaman, kullanıcı, nesne türü, nesne kimliği, eylem, eski/yeni değer özeti. Yalnız ekleme; silme/değiştirme kodu yok |
| `ZDH_ACCESS_LOG` | KVKK erişim günlüğü: zaman, kullanıcı, belge, sürüm, eylem (görüntüle/indir) |

Aşama 2 için öngörülen ama şimdi yazılmayacak: `ZDH_GOS_RULE`, `ZDH_GOS_MAP`, `ZDH_IDX_QUEUE`. SAP nesne bağlantısı `ZDH_DOC_OBJ` ile şimdiden çoktan çoğa kurulur.

## 8. Servisler (arka uç, RAP)

| İş nesnesi (kök CDS) | Tür | Not |
| --- | --- | --- |
| `ZR_DH_Document` (+ `_Version`, `_Index`, `_FolderLink`) | Managed + draft değil; saklama katmanı nedeniyle **ek kaydetme (additional save)** | Yükleme: belge + ilk sürüm (LOB) + indeksler tek işlemde. Eylemler: `uploadNewVersion`, `moveToTrash`, `restore`, `checkDuplicate` (statik işlev). Belirleme: SHA-256, varsayılan gizlilik. Doğrulamalar: zorunlu indeks, tip/uzunluk, uzantı ve boyut, mükerrer kuralı |
| `ZR_DH_DocType` (+ `_Field`, `_DupKey`, `_Text`) | Managed + draft | Yönetim ekranı |
| `ZR_DH_CabinetTpl` (+ `_Level`) | Managed + draft | Yönetim ekranı |
| `ZR_DH_Folder` (+ `_Acl`, `_Text`) | Managed | Ağaç işlemleri: oluştur, yeniden adlandır, taşı, sil (boşsa) |
| `ZR_DH_Org`, `ZR_DH_Role`, `ZR_DH_UserRole`, `ZR_DH_ValueList`, `ZR_DH_Repo`, `ZR_DH_Config` | Managed + draft | Yönetim ekranları |
| `ZC_DH_Audit`, `ZC_DH_AccessLog` | Salt okunur | Denetim ekranı |
| `ZC_DH_FacetCount` | Salt okunur, parametreli CDS | Arama koşullarına göre alan/değer sayıları; aynı DCL ile süzülür |
| `ZC_DH_FolderUsage` | Salt okunur | Klasör başına belge sayısı ve boyut (ağaç haritası için) |

Servis tanımı `ZUI_DH_MAIN`, bağlama OData V4 UI (gerekirse V2). Yetki: tüm tüketim görünümlerinde DCL; `ZCL_DH_AUTH` sınıfı aynı kuralı ABAP içinde de uygular (eylemlerde, saklama okumasında) ve tek doğruluk kaynağı olarak bir CDS görünümünü (`ZI_DH_UserScope`) kullanır.

## 9. Arayüz (ön uç)

Tek Fiori Launchpad kataloğu ve grubu "DocHub". Uygulamalar:

| Uygulama | Tür | Prototip ekranı |
| --- | --- | --- |
| Belge gezgini | Fiori Elements V4 liste raporu + özel faset paneli (UI5 uzantısı) | Belge gezgini |
| Belge | Fiori Elements V4 nesne sayfası + özel önizleme bölümü (PDF.js, UTIF.js) | Belge detayı |
| Belge yükle | Özel UI5 sayfası (Uppy) | Belge yükle |
| Kabinetler | Özel UI5 sayfası: sol ağaç, sağ belge listesi, üstte ECharts ağaç haritası | Kabinetler |
| Belge türleri ve indeksler | Fiori Elements V4 liste + nesne | Belge türleri |
| Kabinet şablonları | Fiori Elements V4 liste + nesne | Kabinet şablonları |
| Organizasyon, Roller, Kullanıcılar, Seçim listeleri | Fiori Elements V4 | Yönetim ekranları |
| Depolar ve ayarlar | Fiori Elements V4 | Depolar ve sunucular, Ayarlar |
| Denetim günlüğü | Fiori Elements V4 liste raporu | Denetim günlüğü |

Görünüm prototiple aynı tasarım dilindedir (MAKİ renkleri, kart düzeni), SAP Horizon temasının üstüne özel CSS ile. Ortak parçalar tek bir UI5 kütüphanesinde: `zdh.lib` (ECharts kontrolü, belge önizleme kontrolü, yükleme kontrolü, ortak biçimlendiriciler, ECharts teması).

## 10. Depo düzeni

```
abap/            abapGit biçiminde ABAP nesneleri (paket ZDOCHUB)
  src/zdochub_core/      saklama, yetki, denetim, ortak sınıflar
  src/zdochub_doc/       belge iş nesnesi
  src/zdochub_admin/     yönetim iş nesneleri
ui/
  zdh.lib/               ortak UI5 kütüphanesi
  zdh.explorer/ zdh.upload/ zdh.cabinet/ zdh.admin.* ...
docs/
.github/workflows/       abaplint (v757) ve UI5 lint
```

Aktarım: ABAP nesneleri abapGit ile arka uca çekilir. abapGit kullanılmazsa aynı dosyalar elle oluşturulabilir. UI5 uygulamaları ön uca `/UI5/UI5_REPOSITORY_LOAD` veya Fiori araçlarıyla yüklenir.

## 11. Test

- **Burada:** abaplint (v757 söz dizimi, adlandırma kuralları), UI5 lint, UI5 birim testleri (biçimlendiriciler, faset ve yükleme yardımcıları).
- **Sizin sisteminizde:** ABAP Unit testleri koda dahil edilir; saklama arayüzü sahte uygulamayla, yetki kuralı test verisiyle, mükerrer ve indeks doğrulamaları birim olarak test edilir. Uçtan uca kabul: yükle → kabinette gör → indeksle ara → faset sayıları → önizle → yeni sürüm → çöp kutusu → denetim kaydı; yetkisiz kullanıcıyla aynı adımlar.

## 12. Riskler ve doğrulanacaklar

- Arka uç SP 0001: RAP büyük nesne ve draft özelliklerinde SAP notu gerekebilir.
- Ön uçtaki kesin UI5 sürümü (`sap-ui-version.json`); Fiori Elements V4 yapı taşlarının bu sürümde bulunması.
- Content Server bilgileri geldiğinde Content Server saklama uygulamasının gerçek sunucuyla denenmesi.

## 13. Kurucuya bırakılanlar

Sınıf iç yapısı ve yöntem adları, CDS alan adları, birim testlerinin ayrıntısı, UI5 iç bileşen yapısı, çeviri metinlerinin ilk hâli (prototipteki `i18n.js` kaynak alınır).

## 14. Kararlar ve kimin verdiği

| Karar | Veren |
| --- | --- |
| Ortam bilgileri parametrik olacak, sonradan girilecek | Kullanıcı |
| Grafikler Apache ECharts 6; uyumlu açık lisanslı kütüphaneler | Kullanıcı (kütüphane seçimi: öneri) |
| Faset arama, mükerrer kontrolü, KVKK Aşama 1'de | Kullanıcı (rapordaki öneri onaylandı) |
| `Z` namespace, `ZDOCHUB` paketi, `ZDH_` önekleri | Kullanıcı bana bıraktı; kesin |
| İçerik RAP LOB alanıyla (6.1 A) | Benim kararım |
| Saklama arayüzü + geliştirme için veritabanı saklama (6.2 A) | Benim kararım |
| İndeks EAV (6.3 A) | Benim kararım (prototiple aynı) |
| DocHub'ın kendi rol tabloları + DCL (6.4 A) | Benim kararım (prototiple aynı) |
| Temel sürüm yönetimi Aşama 1'de | Benim kararım (veri modeli baştan sürümlü olmalı) |

## 15. Ayrıntı kararları (inceleme sonrası)

Bağımsız bir kurucu incelemesinde çıkan sorular ve verilen cevaplar. Hepsi benim kararım; değiştirmek isterseniz söyleyin.

1. **Belgenin birimi:** Varsayılan olarak hedef klasörün birimi. Yükleyen kişi, yükleme yetkisi olan başka bir birim seçebilir. Belgenin birimi klasörün biriminden farklı olabilir; yetkiyi belgenin birimi belirler.
2. **Klasör yetkisi yalnız daraltır.** Rol ve birim kapsamının vermediği bir erişimi klasör izni veremez.
   - Aynı klasörde engel her zaman izinden önce gelir. Kullanıcıya özel kural, role özel kuraldan önce gelir.
   - Devralma ağacın en altına kadar iner.
   - Birden çok klasördeki belge, engellenmemiş en az bir klasörde duruyorsa ya da hiçbir klasörde değilse görünür.
3. **Ağaç sorguları önceden hesaplanır.** DCL özyinelemeli ağacı izleyemez. Bu yüzden düzleştirilmiş iki tablo tutulur ve her değişiklikte yeniden hesaplanır:
   - `ZDH_ORG_FLAT`: birim ve tüm alt birimleri
   - `ZDH_FOLDER_EFF`: kullanıcı ya da rol bazında, klasörlerin geçerli engel durumu

   DCL bu tabloları okur.
4. **Mükerrer kontrolü:** Kontrol tüm belgelerde yapılır.
   - Eşleşen belgeyi kullanıcı görebiliyorsa belgenin adı ve bağlantısı gösterilir.
   - Göremiyorsa yalnız "erişiminiz olmayan benzer bir belge var" denir ve belgenin adı ya da kimliği verilmez.
   - "Yine de devam et" gerekçesi sürüm kaydına ve denetim günlüğüne yazılır.
5. **SAP nesne bağlantısı çoktan çoğa:** `ZDH_DOC`'taki tek alan yerine `ZDH_DOC_OBJ` tablosu (belge × SAP nesne türü × anahtar) şimdiden kurulur. Aşama 1'de boş kalır, Aşama 2'de GOS ile dolar.
6. **KVKK erişim günlüğü:** İşaretli belge türlerinde belge sayfasının açılması, önizleme ve indirme günlüğe yazılır. Arama sonucunda görünmek yazılmaz.
7. **Çöp kutusu:** Aşama 1'de hiçbir belge kalıcı olarak silinmez. Süresi dolan belgeler çöp kutusunda kalır; imha Aşama 3'teki onaylı süreçle yapılır.
8. **OData sürümü:** V4. Kullanıcı, Fiori sunucusunda OData V4'ün çalıştığını teyit etti.

## 16. Kullanıcı cevapları (2026-12-08)

- **SAP oturum dilleri:** EN, TR, RU. Özbekçe SAP'de kurulu değil.
- **Namespace:** Bana bırakıldı → `Z`, paket `ZDOCHUB`, önek `ZDH_` (kesin).
- **Yayın:** Fiori uygulamaları Fiori (Gateway) sunucusundaki Launchpad'de. OData V4 çalışıyor.

### Dil tasarımı (bu cevaba göre)

- **Arayüz metinleri** UI5 çeviri dosyalarında dört dilde (`i18n_en`, `_tr`, `_ru`, `_uz`). Özbekçe SAP'de kurulu olmasa da arayüz Özbekçe gösterilebilir.
- **DocHub dili kullanıcı tercihidir.** `ZDH_USER_PREF` tablosunda (kullanıcı → `en` / `tr` / `ru` / `uz`) tutulur. Boşsa oturum dili kullanılır. Arayüz açılırken bu tercih okunur.
- **Veri çevirileri** (belge türü, alan, klasör, rol, seçim listesi adları) `*T` tablolarında SAP dil anahtarıyla değil, **ISO dil koduyla** (`CHAR 2`: en, tr, ru, uz) tutulur.
  - CDS metin ilişkisi, kullanıcının DocHub dilini `$session.user` üzerinden `ZDH_USER_PREF`'ten okur.
  - O dilde metin yoksa İngilizce gösterilir, o da yoksa teknik ad.
- **ABAP mesajları** (mesaj sınıfı `ZDH`) EN, TR ve RU olarak çevrilir. Özbekçe arayüzde sunucudan gelen mesajlar, kullanıcının oturum dilinde görünür. Arayüzün kendi ürettiği mesajlar dört dilde olur.
