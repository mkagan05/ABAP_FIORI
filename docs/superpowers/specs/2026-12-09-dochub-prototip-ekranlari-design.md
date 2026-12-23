# DocHub — Prototipin tüm ekranları, belge işaretleme, tarayıcıda Office — Tasarım

- Tarih: 2026-12-09
- Durum: Taslak, uygulamaya esas
- Kaynak: `ui/prototype/` (kullanıcının gönderdiği prototip); ekran ekran envanter: `docs/prototip-envanteri.md` (alanlar, sütunlar, eylemler, örnek veri, iş kuralları)
- Önceki belge: `2026-12-08-dochub-asama1-cekirdek-design.md` (çekirdek katman; bu belge onun üstüne kurulur ve onu değiştirmez)

## 1. Amaç

Kullanıcının isteği: “bütün menü, özellik ve dizayn gönderdiğim prototiptekinin aynısı olsun.” Seçilen kapsam: **hepsi, şimdi**. Seçilen görünüm: **SAP Horizon teması + prototipin düzeni** (sol menü, üst çubuk, sayfa başlığı, KPI kartları, grafik kartları, sekmeler).

Ek istek: **belge üzerinde işaretleme** (PDF, TIFF, JPG, PNG; ayrı katman) ve **tarayıcıda Office düzenleme** (OnlyOffice, kurum içi).

Sol menülü tek uygulama (`zdh.main`) ve 26 menü öğesi hazır. 14 öğe şu an “Yakında” sayfasına gidiyor. Bu belge o 14 ekranı, prototip düzenine göre yeniden yapılacak 9 mevcut ekranı, belge detayının eksik sekmelerini ve iki yeni özelliği tanımlar.

## 2. Hedefler

1. Prototipteki 26 menü ekranı ve belge detayı, prototipteki bölümler, alanlar, eylemler, durum renkleri ve grafiklerle çalışır. Prototipte bildirim (toast) veren her eylem gerçek bir arka uç işlemine bağlanır ya da “Planlandı” olarak işaretlenir (bkz. §3).
2. Onay akışları gerçek bir ABAP akış motoruyla yürür: tasarımcıda çizilen akış yayınlanır, belge yüklenince başlar, görevler kişiye ve vekiline düşer, SLA izlenir.
3. Gelen-giden evrak, kalite (ISO 9001 §7.5), paylaşım, raporlar gerçek tablolardan beslenir.
4. Belge işaretleme: PDF/görsel üstüne vurgu, not, serbest çizim, damga; kişi ve zamanla ayrı katmanda saklanır; işaretli PDF indirilebilir.
5. Office düzenleme: DOCX/XLSX/PPTX tarayıcıda OnlyOffice ile açılır, değişiklik izleme korunur, kaydedince yeni sürüm oluşur.
6. Dört dil (tr/en/ru/uz) tüm yeni metinlerde.
7. Her ekran testli: ABAP Unit (iş kuralları), QUnit (biçimlendirici ve modeller), OPA (sahte sunucu ile ekran akışı).

## 3. Kapsam dışı

Prototipte de “Planlandı” olanlar: **OCR ve otomatik indeksleme, mobil tarama, tam metin arama, e-imza sağlayıcı bağlantısı, Outlook eklentisi, rapor tasarımcısı (“Yeni rapor”)**. Bunların ekrandaki yeri (sekme, akış adımı, entegrasyon kartı) prototipteki gibi “Planlandı” rozetiyle görünür; e-imza adımı akışta “atlandı” yazılarak geçilir (prototip kuralı).

Prototipe özgü olanlar yapılmaz: giriş ekranı (oturum SAP/Fiori Launchpad'dedir), “Taleplerim” notları, “Özellik haritası”, “Mimari ve varsayımlar” pencereleri, sarı not kutuları.

## 4. Başarısızlık sayılacak durumlar

- Prototipte olan bir bölüm, sütun ya da eylem sessizce eksik kalırsa. Eksik bırakılan her şey bu belgede “kapsam dışı” ya da §14'te “ertelendi” olarak yazılı olmalı.
- Yetkisi olmayan kişi bir belgeyi, görevi, evrakı, paylaşımı ya da işaretlemeyi görebilirse.
- Parola, kullanıcı parolası, sertifika anahtarı ya da OnlyOffice JWT gizli anahtarı depoya yazılırsa ya da kullanıcıdan istenirse.
- Dış paylaşım bağlantısı süresi dolduktan, iptal edildikten ya da görüntüleme sınırı aşıldıktan sonra açılabilirse.
- Akış motoru bir belgeyi yanlış kişiye atarsa ya da bir görev kimseye atanmadan kalırsa (atanamayan görev yöneticiye düşer ve günlüğe yazılır).

## 5. Kısıtlar

- S/4HANA 2022, ABAP Cloud değil klasik ABAP + RAP; UI5 1.108, OData V4.
- Kod üretimi mevcut düzenle: `tools/rap/gen.py` + `tools/spec/tNN_*.py`; abaplint v757 temiz.
- Gizli bilgiler (parolalar, sertifikalar, JWT anahtarı) yalnız sistemde: SM59, STRUST, güvenli depo. Depoda yalnız bunların **adı** (ör. SM59 hedef adı) durur.
- Content Server adresi ve OAC0 depo kimlikleri henüz kullanıcıdan gelmedi: her şey parametrik kalır (`ZDH_REPO`, `ZDH_CONFIG`).
- Üçüncü taraf JS kütüphaneleri `zdh.lib/thirdparty` altında, sürümleri `VERSIONS.json`'da (mevcut düzen). İnternetten çalışma anında bir şey yüklenmez.

## 6. Yaklaşım kararları

### 6.1 Yeni ekranlar nerede yaşar?

| Seçenek | Artı | Eksi |
| --- | --- | --- |
| A. Her ekran ayrı iç içe UI5 uygulaması (mevcut gezgin/yükle gibi) | Bağımsız dağıtım | 20+ BSP uygulaması, her biri için manifest, dağıtım, FLP kaydı; yönlendirme sorunları (bkz. `kararlar.md`, componentTargetInfo) |
| **B. Ekranlar `zdh.main` içinde ayrı görünüm + denetleyici (Önerilen)** | Tek dağıtım, tek yönlendirici, görünümler rota açılınca yüklenir | `zdh.main` büyür; klasörlerle bölünür |
| C. Fiori Elements ile her şey | Az kod | Prototip düzeni (KPI + grafik + iki sütun + sekmeler) FE V4 1.108'de ancak çok sayıda uzantıyla olur |

**Karar: B.** Yeni ekranlar `zdh.main/webapp/screens/<ekran>/` altında görünüm + denetleyici olarak yazılır; rota hedefi `type: View`. Mevcut iç içe uygulamalar (gezgin, yükle, kabinet, yönetim) kalır; prototip düzeninden çok farklı olanlar (§9.3) özel görünümle değiştirilir, menü hedefi o görünüme döner. Fiori Elements yönetim ekranları, prototipte karşılığı olmayan bakım işleri için (seçim listeleri, metinler) kalır.

### 6.2 Akış motoru

| Seçenek | Not |
| --- | --- |
| **Kendi ABAP akış motoru (Önerilen; prototipte de önerilen)** | Tasarımcıyla birebir; lisans yok; test edilebilir |
| SAP Business Workflow | Tasarımcı modeli SWDD'ye çevrilmeli; vekâlet/SLA ayrı |
| SAP Build Process Automation | BTP lisansı; kapsam dışı |

**Karar: kendi motor.** Akış tanımı sürümlüdür; yayınlanan sürüm değişmez, açık örnekler başladıkları sürümle biter. Motor bir durum makinesidir: her adım tamamlanınca çıkan kenarlar değerlendirilir, sonraki adımlar oluşturulur. Zamanlayıcı ve SLA için bir arka plan işi (`ZDH_WF_JOB`, 15 dakikada bir) çalışır.

### 6.3 Grafikler

ECharts zaten `zdh.lib/EChart.js` ile var; tüm grafikler bu kontrolle çizilir. Veri, analitik olmayan düz CDS görünümlerinden (toplama `group by` ile) gelir; ayrıca analitik sorgu (`@Analytics.query`) kullanılmaz, çünkü OData V4 UI bağlamasında `$apply` desteği sınırlı ve grafik verisi küçüktür.

### 6.4 Gösterge paneli rakamları

Prototip: “Rakamlar SAP'den gece 02:00'de güncellenir; akış ve görev sayıları canlıdır.” **Karar:** `ZDH_KPI_SNAP` tablosu her gece `ZDH_KPI_JOB` ile doldurulur (gün × KPI kodu × değer). Kıvılcım grafikler son 12 ay sonu değerlerini buradan okur. Akış/görev KPI'ları canlı CDS'ten gelir.

### 6.5 Belge işaretleme

| Seçenek | Not |
| --- | --- |
| **PDF.js ile sayfayı çiz, üstüne SVG katmanı; işaretler ayrı tabloda (Önerilen)** | PDF.js ve UTIF zaten var; asıl dosya değişmez; kişi/zaman tutulur |
| PDF'in içine ek açıklama (annotation) yazmak | Asıl dosya değişir, sürüm karmaşası |

**Karar:** işaretler `ZDH_MARKUP` tablosunda (belge, sürüm, sayfa, tür, geometri, renk, metin, kişi, zaman). Koordinatlar sayfa boyutuna göre 0–1 arası oranla saklanır, böylece yakınlaştırmadan bağımsızdır. Türler: vurgu (dikdörtgen, yarı saydam), not (iğne + metin), serbest çizim (çoklu çizgi), damga (hazır metin: ONAYLANDI, REDDEDİLDİ, GÖRÜLDÜ, TASLAK + tarih + kişi). “İşaretli PDF indir”: istemcide `pdf-lib` ile asıl PDF'in kopyasına işaretler çizilir; görseller (TIFF/JPG/PNG) önce PDF sayfasına konur. İndirme erişim günlüğüne yazılır. İşaretlemeyi görme/ekleme yetkisi belgeyi görme yetkisine bağlıdır; başkasının işaretini yalnız sahibi ya da yönetici siler. İşaretler belge detayında ve inceleme ekranında açılır.

### 6.6 Tarayıcıda Office düzenleme (OnlyOffice)

Akış:

1. Kullanıcı belge detayında ya da inceleme ekranında “Tarayıcıda düzenle” der (DOCX/XLSX/PPTX).
2. ABAP, `ZDH_OO_SESS` tablosuna kısa ömürlü bir oturum yazar: belge, sürüm, OnlyOffice belge anahtarı (`key`), kullanıcı, bitiş zamanı, tek kullanımlık indirme jetonu. Belge **teslim alınır** (check-out).
3. Ön uç, OnlyOffice Document Server'ın `api.js`'ini (adresi `ZDH_CONFIG` `OO_URL`) yükler ve editörü yapılandırma ile açar. Yapılandırma ABAP'ta üretilir ve JWT ile imzalanır (HS256).
4. Document Server dosyayı SAP'deki ICF servisinden (`/sap/bc/zdh_oo/file?token=…`) indirir; jeton tek kullanımlıktır ve oturum süresiyle sınırlıdır.
5. Kullanıcı kaydedip kapatınca Document Server, ICF geri çağırma servisine (`/sap/bc/zdh_oo/callback`) JWT imzalı istek gönderir; ABAP imzayı doğrular, yeni dosyayı Document Server'dan indirir, **yeni sürüm** olarak kaydeder, teslimi kaldırır.
6. Değişiklik izleme (track changes) açık başlar; inceleme akışındaki “Değişiklik izleyerek düzenleme / Yalnız öneri / Salt okunur” modu OnlyOffice `mode` ve `permissions` alanlarına eşlenir.

Gizli anahtar: **JWT anahtarı depoya yazılmaz, kullanıcıdan istenmez.** Kurucu anahtarı OnlyOffice sunucusunda (`local.json`) ve SAP'de **SM59 hedefi `ZDH_ONLYOFFICE`** üzerinde tanımlar (bkz. §12, doğrulanacak). Kurulum belgesi (`docs/kurulum.md`) hangi ekranda girileceğini yazar.

### 6.7 Paylaşım bağlantıları (dış alıcı)

Süreli bağlantı `https://<dış adres>/sap/bc/zdh_share/<jeton>` biçimindedir. Jetonun yalnız SHA-256 özeti `ZDH_SHARE`'de saklanır. İsteğe bağlı parola PBKDF2 özetiyle saklanır (parola kullanıcının kendi koyduğu paylaşım parolasıdır, SAP parolası değildir; düz metin tutulmaz). Tek kullanımlık e-posta kodu (OTP) altı hane, 10 dakika, özetle saklanır. Her açılış `ZDH_SHARE_OPEN`'a yazılır; süre, sınır, iptal ve parola hataları “engellenen açılış” sayılır. Filigran sunucuda PDF'e eklenir (alıcı adresi, tarih). SAP sisteminin dışarıya Web Dispatcher ile açılması kurucunun işidir (§12).

### 6.8 Numaralandırma

SNRO numara aralığı nesneleri: `ZDH_DOCNO` (DOC-{YYYY}-{NNNNNN}), `ZDH_GLN` (gelen evrak), `ZDH_GDN` (giden evrak), `ZDH_DDT` (değişiklik talebi DDT-{YYYY}-{NNNN}). Yıl başında aralık yıl alt nesnesiyle ayrılır. Biçim `ZDH_CONFIG`'tedir.

## 7. Veri modeli (yeni ve değişen)

Tümü istemci bağımlı; anahtarlar UUID (RAW16), çekirdekteki gibi. Yeni tablolar:

| Alan | Tablo | İçerik |
| --- | --- | --- |
| Akış | `ZDH_WF`, `ZDH_WFT` | Akış tanımı: kod (WF01…), sürüm, durum (Taslak/Yayında/Eski), belge türleri, sahibi, değiştiren/zaman; metinleri |
| | `ZDH_WF_STEP` | Adım: akış+sürüm, adım kodu, tür (start, end, task, parallel, gateway, review, final, esign, sap, mail, timer, sub), ad, x/y, atama türü (unitmgr, role, sector, user, prev), rol, kullanıcı, tamamlanma kuralı (all/any/maj), SLA saat, SLA aşımı (n/d/a), kararlar, form, ayarlar (JSON: inceleme modu, en çok tur, SAP işlemi ve eşleme, tetikleyici, belge durumu…) |
| | `ZDH_WF_EDGE` | Kenar: kaynak, hedef, etiket, iade mi, koşul (alan, işleç, değer) |
| | `ZDH_WF_INST` | Örnek: akış+sürüm, belge, durum (Devam ediyor/Tamamlandı/İptal), başlatan, başlangıç, bitiş, tur no |
| | `ZDH_WF_TASK` | Görev: örnek, adım, atanan, asıl atanan (vekâlet/devir), durum, öncelik, açılış, son tarih, karar, açıklama, karar zamanı |
| | `ZDH_WF_LOG` | Örnek geçmişi: zaman, adım, olay (başladı, atandı, karar, atlandı, hata, hatırlatma), kişi, ayrıntı |
| | `ZDH_SUBST` | Vekâlet: kişi, vekil, başlangıç, bitiş |
| Belge | `ZDH_DOC` (değişir) | + teslim alan, teslim zamanı, hukuki kilit, belge no (DOC-…), SAP kaynaklı mı |
| | `ZDH_DOC_VER` (değişir) | + sürüm etiketi (v0.x / v1.0), ara sürüm mü, kilitli mi, not |
| | `ZDH_COMMENT` | Yorum: belge, kişi, zaman, metin, bahsedilen kişiler |
| | `ZDH_TAG`, `ZDH_FAV`, `ZDH_FOLLOW` | Etiket (belge × etiket), favori (kişi × belge), takip (kişi × belge/klasör) |
| | `ZDH_DOC_REL` | İlişkili belge: belge, ilgili belge, ilişki türü, kaynak (SAP/Kabinet/Elle) |
| | `ZDH_DOC_GRANT` | Belgeye özel erişim: belge, kişi, izin, bitiş |
| | `ZDH_SAVED_SRCH` | Kayıtlı arama: kişi, ad, ölçüt (JSON), paylaşılan mı |
| | `ZDH_MARKUP` | İşaret: belge, sürüm, sayfa, tür, geometri (JSON), renk, metin, kişi, zaman |
| | `ZDH_OO_SESS` | OnlyOffice oturumu: belge, sürüm, anahtar, kişi, jeton özeti, bitiş, durum |
| Paylaşım | `ZDH_SHARE` | Hedef (belge/klasör/evrak), alıcı, tür (dış e-posta/süreli bağlantı/iç kişi), izin, bitiş, parola özeti, görüntüleme sınırı, filigran, OTP, jeton özeti, durum, oluşturan |
| | `ZDH_SHARE_OPEN` | Açılış günlüğü: paylaşım, zaman, IP, sonuç (açıldı/engellendi + neden) |
| Evrak | `ZDH_REG` | Evrak: no, yön (gelen/giden), tarih, kurum, gönderen sayısı, konu, tür, kanal, havale birimi, sorumlu, cevap son tarihi, durum, gizlilik, ilgi evrak, kabinet klasörü, belge bağlantısı |
| Kalite | `ZDH_QDOC` | Kontrollü doküman: kod, belge, kategori, süreç, sahip birim, revizyon, durum, yürürlük, gözden geçirme aralığı/tarihi, okuma onayı gerekli, açık talep |
| | `ZDH_QREV` | Revizyon geçmişi: doküman, rev, yürürlük başı/sonu, özet, yürürlüğe alan |
| | `ZDH_QDIST` | Dağıtım listesi: doküman, tür (rol/birim/kişi), kim, onay gerekli |
| | `ZDH_QCR` | Değişiklik talebi: no, doküman, gerekçe, öncelik, durum, açan, tarih, açıklama, karar (kişi, tarih, not) |
| | `ZDH_QACK` | Okuma onayı: doküman, rev, kişi, son tarih, durum, onay zamanı |
| Yetki | `ZDH_ROLE_APP` | Rolün uygulama/paylaşım/kabinet/evrak izinleri: rol, alan, kod (ör. `SHARE/EXT`, `APP/AUDIT`, `REG/H`) ve sayısal sınırlar (en uzun bağlantı günü, dışa açılabilen en yüksek gizlilik) |
| | `ZDH_FLD_RULE` | Alan kısıtı: rol, belge türü, alan, kural (gizle/maskele/salt okunur) |
| | `ZDH_USER_ROLE` (değişir) | + geçerlilik başı/sonu, kapsam türü (kendi birimi/kendi sektörü/belirli birimler/tümü) |
| | `ZDH_USER_LOCK` | DocHub kilidi: kişi, kilitleyen, zaman, neden (SAP kullanıcısını kilitlemez) |
| Organizasyon | `ZDH_ORG` (değişir) | + yönetici (UNAME), masraf yeri, şirket kodu |
| Belge türü | `ZDH_DTYPE` (değişir) | + saklama başlangıcı, süre dolunca işlem, yasal dayanak, hukuki kilit konabilir, bağlı akış, başlatma (otomatik/elle), izin verilen biçimler, en büyük dosya, sürüm tutma, bildirim bayrakları |
| | `ZDH_DTFLD` (değişir) | + SAP kaynağı (TABLO-ALAN) |
| Kabinet | `ZDH_CAB_LVL` (değişir) | + üst veri alanları, açılış (elle/SAP/ikisi), veri kaynağı, devralma, dinamik yetki, SAP eşleştirme, otomatik alt klasörler (JSON: ad → izinli türler) |
| Rapor | `ZDH_KPI_SNAP` | Gece KPI görüntüsü: tarih, KPI kodu, değer |
| | `ZDH_RPT_SUB` | Rapor aboneliği: kişi, rapor, süzgeç (JSON), zamanlama |
| | `ZDH_DASH` | Kişinin panel düzeni (JSON) |
| Entegrasyon | `ZDH_INT_CFG` | Entegrasyon: kod, durum (Bağlı/Planlandı), SM59 hedef adı, ayarlar |
| | `ZDH_INT_LOG` | Çağrı günlüğü: zaman, entegrasyon, işlem, süre ms, sonuç, ileti |
| Sunucu | `ZDH_SERVER` | İçerik sunucusu: kimlik, adres, sürüm, sertifika bitişi (STRUST'tan okunur), son test zamanı/ms/sonuç |

## 8. Servisler (RAP)

Ana servis büyümesin diye modül başına servis tanımı (hepsi OData V4 UI bağlaması, `zdh.main` manifestinde ayrı `dataSource`):

| Servis | İş nesneleri | Önemli eylemler |
| --- | --- | --- |
| `ZUI_DH_WF` | `ZR_DH_Flow` (+Step, Edge; draft), `ZC_DH_Task`, `ZC_DH_FlowInstance`, `ZR_DH_Subst`, `ZC_DH_FlowKpi` | Flow: `validate`, `simulate`, `publish`, `copy`. Task: `decide(decision, comment)`, `forward(user)`. Instance: `remind`, `reassign`. Belge: `startFlow` |
| `ZUI_DH_COLLAB` | `ZR_DH_Comment`, `ZR_DH_Tag`, `ZR_DH_Fav`, `ZR_DH_Follow`, `ZR_DH_DocRel`, `ZR_DH_DocGrant`, `ZR_DH_SavedSearch`, `ZR_DH_Markup`, `ZR_DH_Share` (+Open), `ZC_DH_DocAccess`, `ZC_DH_DocTrack` | Document: `checkOut`, `checkIn`, `editOnline` (OnlyOffice yapılandırması döner). Share: `create`, `revoke`, `sendMail` |
| `ZUI_DH_REG` | `ZR_DH_Registry`, `ZC_DH_RegKpi` | `register` (numara verir), `route(unit, user)`, `reply` (giden taslağı, ilgi), `fileToCabinet`, `close`, `printLabel` |
| `ZUI_DH_QM` | `ZR_DH_QDoc` (+Rev, Dist), `ZR_DH_QCr`, `ZR_DH_QAck`, `ZC_DH_QKpi` | QDoc: `startRevision`, `release(effDate, summary)`, `reviewed`, `withdraw(reason)`, `remind`. QCr: `accept(note)`, `reject(note)`. QAck: `acknowledge` |
| `ZUI_DH_RPT` | Panel ve rapor CDS'leri (§9.1), `ZR_DH_ReportSub`, `ZR_DH_Dash` | `subscribe` |
| `ZUI_DH_MAIN` (değişir) | + `ZC_DH_EffectiveAuth` (parametreli), `ZC_DH_Server`, `ZR_DH_IntCfg`, `ZC_DH_IntLog`, `ZR_DH_FieldRule`, `ZR_DH_RoleApp`, `ZR_DH_UserLock` | Server: `test`. Repo: `testAll`. Effective: `explain(user, doc)`. Org: `syncFromOm`. User: `lock`, `unlock`, `syncFromSap` |

Yetki: her tüketim görünümünde DCL; görev görünümü yalnız atanan ya da vekil olduğu kişinin görevlerini verir; evrak görünümü havale birimi kapsamı + `REG/A` iznine göre; paylaşım görünümü kendi oluşturduklarını, `SHARE/REVOKE` iznine sahipse hepsini. `ZCL_DH_AUTH` genişler: `explain( user, doctype, action [, doc] )` prototipteki yedi adımlı değerlendirme sırasını uygular ve her adımın sonucunu döner (yetki analizi ekranı bunu gösterir).

ABAP sınıfları (iş kuralları; hepsi ABAP Unit'li):

| Sınıf | Görev |
| --- | --- |
| `ZCL_DH_WF_ENGINE` | Başlat, adımı tamamla, kenarları değerlendir, paralel tamamlanma kuralı, iade, tur sayısı, bitiş |
| `ZCL_DH_WF_ASSIGN` | Atama çözümü (birim yöneticisi, rol + belge organizasyonu, sektör yöneticisi, kullanıcı, önceki adımın yöneticisi), vekâlet, atanamayan → yönetici |
| `ZCL_DH_WF_COND` | Koşul değerlendirme (indeks alanı, belge türü, sektör, birim, önceki karar; =, ≠, >, <, içerir, arasında) |
| `ZCL_DH_WF_SLA` | SLA durumu (Zamanında/Riskte/Gecikmiş: kalan süre oranıyla), aşım işlemi |
| `ZCL_DH_WF_VALIDATE` | Tasarım doğrulama (tek başlangıç, ulaşılamayan adım, çıkışsız adım, koşulsuz kapı, sağlayıcısız e-imza uyarısı) |
| `ZCL_DH_WF_SAP` | SAP adımı (BAPI çağrısı, alan eşleme, 3 kez yeniden deneme) |
| `ZCL_DH_NUMBER` | Numara aralığı ve biçim |
| `ZCL_DH_SHARE` | Jeton, parola özeti, OTP, kurallar (en uzun süre, gizlilik sınırı, izinli alan adları, onay gereği) |
| `ZCL_DH_SHARE_HTTP`, `ZCL_DH_OO_HTTP` | ICF işleyicileri (dış bağlantı, OnlyOffice dosya ve geri çağırma) |
| `ZCL_DH_JWT` | HS256 imzalama ve doğrulama |
| `ZCL_DH_QDM` | Kalite kuralları: yürürlüğe alma (rev artışı, önceki revizyonu kapatma, okuma onayı görevleri), sonraki gözden geçirme tarihi, talep kabulü/reddi |
| `ZCL_DH_REG` | Evrak kaydı, havale, cevap süresi (iş günü), durum geçişleri |
| `ZCL_DH_KPI` | Gece KPI görüntüsü |
| `ZCL_DH_RETENTION` | Saklama bitişi, hukuki kilit, imha adayı |
| `ZCL_DH_MAIL` | SAPconnect (CL_BCS) ile bildirim: görev atama, SLA aşımı, @bahsetme, paylaşım, okuma onayı, abonelik |

Arka plan işleri (SM36, kurulum belgesinde): `ZDH_WF_JOB` (15 dk: SLA, zamanlayıcı, hatırlatma), `ZDH_KPI_JOB` (02:00), `ZDH_RPT_JOB` (abonelik gönderimi), `ZDH_RET_JOB` (saklama uyarısı 90 gün önce, çöp kutusu 30 gün), `ZDH_ORG_SYNC` (02:00, isteğe bağlı OM eşitleme).

## 9. Arayüz

Ortak parçalar `zdh.lib`'e eklenir: `PageHeader` (kırıntı, başlık, açıklama, sağda eylemler), `KpiTile` (etiket, değer, not, renk, kıvılcım grafik, tıklayınca gezinme), `ChartCard` (başlık, ipucu, ECharts), `StatusPill` (prototipteki renk eşlemesi; sap.m.ObjectStatus durumlarına eşlenir: good→Success, warn→Warning, bad→Error, info→Information, violet→Indication06, neutral→None), `Timeline`, `ShareDialog` (üç sekmeli paylaşım penceresi), `MarkupLayer`, `OfficeEditor`.

### 9.1 Yeni ekranlar (menüde “Yakında” olanlar)

| Ekran | Düzen (prototipteki gibi) | Veri |
| --- | --- | --- |
| Gösterge paneli | 6 KPI + kıvılcım; aylık giriş (yığılmış çubuk), depo doluluğu (halka), sektör × tür (yatay yığılmış), akış durumu, sunucu yanıt süresi (çizgi); “Bekleyen işlerim”, “Son etkinlik”; “Düzeni kaydet” | `ZDH_KPI_SNAP`, `ZC_DH_RptVolume`, `ZC_DH_RptRepo`, `ZC_DH_RptSector`, `ZC_DH_FlowKpi`, `ZDH_INT_LOG` (sunucu süreleri), görevler, denetim |
| Görevlerim | Solda görev listesi; sağda önizleme + indeks alanları + açıklama + Onayla/Reddet/İade et/Devret; akış geçmişi zaman çizelgesi; “Vekâlet ver” | `ZC_DH_Task`, `ZDH_WF_LOG` |
| Raporlar | Solda 8 rapor; süzgeç (dönem, sektör, depo, tür); grafik kartı (Excel, Abone ol); altta rapora özgü tablo | `ZC_DH_Rpt*` (vol, stor, unit, act, sla, qual, ret, sec) |
| Gelen-giden evrak | 4 KPI; Gelen/Giden/Tümü sekmeli tablo; sağda ayrıntı + havale/cevap zaman çizelgesi; yeni gelen evrak formu | `ZUI_DH_REG` |
| Paylaşımlar | 4 KPI; paylaşım tablosu (iptal et); dış paylaşım kuralları kartı; açılış grafiği | `ZR_DH_Share`, `ZDH_SHARE_OPEN` |
| Kalite paneli | 6 KPI; okuma onayı beklediklerim; gözden geçirme takvimi; okuma onayı durumu; kategoriye ve duruma göre halka | `ZUI_DH_QM` |
| Kontrollü dokümanlar | Sekmeli ana liste; sağda ayrıntı, duruma göre eylemler; revizyon geçmişi / dağıtım listesi; “Yeni kayıt”, “Yürürlüğe al” pencereleri | `ZUI_DH_QM` |
| Değişiklik talepleri | 4 KPI; tablo; ayrıntı + karar notu, Kabul et/Reddet; “Oluştur” penceresi | `ZUI_DH_QM` |
| Okuma onayları | 3 grafik; tablo; Excel | `ZUI_DH_QM` |
| Akış tasarımcısı | Akış seçimi + durum; adım paleti; SVG tuval (sürükle-bırak, okla bağla, iade kenarı kırmızı kesikli); sağda adım türüne göre özellik paneli; Doğrula, Simüle et, Kaydet, Yayınla | `ZR_DH_Flow` |
| Belge inceleme | Adım çubuğu; OnlyOffice editörü (değişiklik izleme); sürümler + karşılaştır; nihai sürüm kuralları; Ara sürüm kaydet, Tümünü kabul et, Turu tamamla | `editOnline`, sürümler, akış görevi |
| Akış izleme | 4 KPI; darboğaz (yatay yığılmış); başlatılan/tamamlanan (çizgi); akış tanımları tablosu; açık örnekler tablosu (Devret, Gecikenlere hatırlat) | `ZC_DH_FlowInstance`, `ZC_DH_FlowKpi` |
| Yetki analizi | Kullanıcı seçimi + belge ile test; belge türü × eylem matrisi (✓ – ✕) + kapsam; hücre açıklaması; değerlendirme sırası | `ZC_DH_EffectiveAuth`, `explain` |
| Entegrasyonlar | 9 entegrasyon kartı (Test et / Hazırlık durumu, Yapılandır); son çağrılar tablosu | `ZR_DH_IntCfg`, `ZC_DH_IntLog` |

Rapor CDS'leri (hepsi DCL'li, yalnız görebildiği belgeler): `ZC_DH_RptVolume` (ay × depo × tür), `ZC_DH_RptStorage` (ay × depo GB; tahmin istemcide son 12 aydan bileşik büyüme ile 6 ay), `ZC_DH_RptUnit` (sektör > birim), `ZC_DH_RptActivity` (gün × saat, erişim günlüğünden), `ZC_DH_RptSla` (adım × ortalama süre × SLA × gecikme oranı), `ZC_DH_RptQuality` (tür × eksik zorunlu indeks), `ZC_DH_RptRetention` (yıl × imha/gözden geçirme), `ZC_DH_RptSecurity` (ay × erişim reddi; başarısız giriş SAP güvenlik denetim günlüğünden okunamazsa “—”, §12). Excel: `sap.ui.export.Spreadsheet`.

### 9.2 Belge detayı (gezgin nesne sayfası)

Fiori Elements nesne sayfası korunur; özel bölümlerle prototipteki düzen kurulur: üstte eylemler (İndir, Teslim al/et, E-posta ile gönder, Süreli bağlantı, İmzala [Planlandı], Akış başlat, **Tarayıcıda düzenle**, **İşaretle**), durum çubuğu ve kabinet/etiket/favori satırı, solda önizleme (+ işaret katmanı), sağda 10 sekme: İndeksler (düzenle/kaydet, SAP kaynaklı alan salt okunur, hassas alan maskeli), SAP bağlantısı, Sürümler (karşılaştır → inceleme), Akış geçmişi, Takip, Yorumlar (@bahsetme), İlişkili belgeler, İmzalar (Planlandı), Kimler erişebilir, Erişim günlüğü.

### 9.3 Prototip düzenine göre yeniden yapılacak mevcut ekranlar

| Ekran | Şimdi | Prototipteki hâli |
| --- | --- | --- |
| Belge gezgini | FE liste raporu | + indeks koşulları satırları (alan/işleç/değer), kayıtlı arama çipleri, Toplu indir, Akış başlat, Excel; prototip sütunları |
| Kabinetler | Özel sayfa | Ağaç + arama; ayrıntı kartı (kırıntı, üst veri, otomatik bağlantı kuralı), alt klasör kartları, belgeler tablosu (Kaynak sütunu), klasör yetkileri; Paylaş, Takip et, İndir, Taşı |
| Belge yükle | Özel sayfa | 4 adım göstergesi, barkod kuyruğu kartı, SAP'den doldur, gizlilik, akışı başlat |
| Belge türleri | FE (sekme) | Sol ağaç, 4 KPI, sekmeler: İndeks alanları / Genel / Saklama ve imha / Akış ve bildirim |
| Kabinet şablonları | FE | Şablon listesi, düzey zinciri, düzey düzenleyici, önizleme ağacı |
| Depolar ve sunucular | FE | Sunucu kartları (yanıt, disk, sertifika), depo tablosu, büyüme tahmini ve hata grafikleri |
| Organizasyon | FE | Ağaç + ayrıntı + kullanıcılar + bu düzeye bağlı kurallar |
| Roller ve izinler | FE | Rol listesi, 6 sekme: belge izin matrisi, kabinet ve evrak, paylaşım, alan kısıtları, uygulama izinleri, atanan kullanıcılar |
| Kullanıcılar | FE | Süzgeç, tablo, profil kartı, rol atamaları (kapsam, geçerlilik), vekâlet, Kilitle |
| Denetim günlüğü | FE (2 sekme) | Süzgeç, saat bazında işlem grafiği, tablo (IP, kanal); erişim günlüğü sekmesi kalır |
| Çöp kutusu | Gezgin, Status=T | + Silen, Silinme, Kalan gün sütunları, Geri yükle, Seçilenleri kalıcı sil (onaylı) |
| Ayarlar | FE anahtar–değer | Dört grup kartı: Dil ve bölge, Yükleme, Güvenlik, Numaralandırma ve saklama |

Seçim listeleri ve metin bakımı FE yönetim uygulamasında kalır (Belge türleri ekranından bağlantıyla).

### 9.4 Menü rozetleri

“Görevlerim” rozeti açık görev sayısı, “Kalite paneli” rozeti benim bekleyen okuma onaylarım; üst çubuktaki görev ve bildirim düğmeleri de sayı gösterir (çekirdek belgede ertelenen madde burada yapılır). Bildirimler `ZDH_NOTIF` tablosundan (kişi, tür, metin, bağlantı, okundu) okunur; prototipteki bildirim türleri: görev atama, SLA aşımı, sertifika uyarısı, @bahsetme, paylaşım okundu, takip edilen klasör, talep kararı, okuma onayı.

## 10. Depo düzeni

```
abap/src/wf/       akış motoru (ZDH_WF*, ZCL_DH_WF_*)
abap/src/collab/   yorum, etiket, ilişki, paylaşım, işaretleme, OnlyOffice
abap/src/reg/      gelen-giden evrak
abap/src/qm/       kalite
abap/src/rpt/      panel ve raporlar, KPI işi
tools/spec/t17_wf.py … t24_rpt.py   üretici tanımları
ui/zdh.main/webapp/screens/<ekran>/  görünüm + denetleyici
ui/zdh.lib/src/zdh/lib/              ortak kontroller
```

## 11. Test

- ABAP Unit: §8'deki her sınıf; test çiftleri (veritabanı için `cl_osql_test_environment`, CDS için `cl_cds_test_environment`). Akış motoru için en az: doğrusal akış, kapı Evet/Hayır, paralel tümü/biri/çoğunluk, iade, vekâlet, atanamayan görev, e-imza atlandı, yayın sonrası açık örnek eski sürümde kalır.
- UI5: her ekran için sahte sunucu verisi (`ui/scripts/merge-main-mock.mjs` genişler; prototipin `data.js` değerlerinden), QUnit (biçimlendirici, model yardımcıları: SLA durumu, rozet sayısı, işaret geometri dönüşümü), OPA (ekran açılır, prototipteki başlık/sütunlar görünür, ana eylem çalışır).
- Görsel karşılaştırma: Playwright ile her ekranın ekran görüntüsü, prototipin aynı ekranıyla yan yana (elle gözden geçirme; otomatik piksel karşılaştırması yok, çünkü tema farklı).

## 12. Riskler ve sistemde doğrulanacaklar

| Konu | Risk | Plan |
| --- | --- | --- |
| JWT anahtarının ABAP'ta okunması | SM59 hedefindeki parola ABAP'tan standart API ile okunamayabilir | Sistemde denenecek: (1) SM59 hedefi `ZDH_ONLYOFFICE`, (2) olmazsa SSF ile şifreli kısıtlı tablo (`ZDH_SECRET`, yalnız `ZDH_ADM` yetkisi, SE16 kapalı), değer kurulum programında girilir. Hangisi seçilirse `kurulum.md`'ye yazılır. Anahtar hiçbir durumda depoya girmez |
| OnlyOffice'in SAP'ye erişimi | Document Server SAP ICF'e ağdan ulaşmalı; SAP de Document Server'a | Kurucu ağ kuralı ve Web Dispatcher; adresler `ZDH_CONFIG` |
| Dış paylaşım | SAP'nin internete açılması güvenlik kararı | Yalnız `/sap/bc/zdh_share` yolu Web Dispatcher'da açılır; anonim ICF servisi, kendi jeton denetimi; kurulum belgesinde ayrı uyarı |
| Sertifika bitiş tarihi | STRUST bilgisini okumak için SSF işlevleri sistemde doğrulanmalı | Okunamazsa `ZDH_SERVER`'da elle girilen tarih |
| Başarısız giriş sayısı | SAP güvenlik denetim günlüğü (SM20) erişimi | Okunamazsa rapor yalnız erişim reddini gösterir |
| Sunucu yanıt süresi ve disk | Content Server disk doluluğu HTTP ile her zaman gelmez | `serverInfo` komutu denenir; gelmezse “—” |
| SAP İK OM eşitleme | Müşteri OM kullanmıyor olabilir (prototipte de soru) | Eşitleme isteğe bağlı iş; elle bakım her zaman açık |
| Akış motoru kapsamı | 12 adım türü büyük iş | Yapım sırasında önce start/end/task/parallel/gateway/review/final/mail; sap/timer/sub sonra; esign her zaman “atlandı” |

## 13. Yapım sırası (her kilometre taşı ayrı uygulama planı)

| # | Kilometre taşı | İçerik | Neden bu sırada |
| --- | --- | --- | --- |
| M1 | Ortak parçalar + Gösterge paneli + Raporlar | `zdh.lib` PageHeader/KpiTile/ChartCard/StatusPill; KPI işi; rapor CDS'leri; iki ekran | Görünen değer en hızlı; diğer ekranların kullanacağı parçalar burada çıkar |
| M2 | Akış motoru + Görevlerim + Akış izleme + Akış tasarımcısı | WF tabloları, motor, iş, üç ekran, belge “Akış başlat”, menü rozeti | Evrak, inceleme ve kalite buna dayanır |
| M3 | Belge detayı + Paylaşım | Teslim al/et, yorum, etiket, favori, ilişkili, erişim, takip; paylaşım penceresi, dış bağlantı servisi, Paylaşımlar ekranı, bildirimler | Belge çevresindeki işbirliği |
| M4 | İşaretleme + OnlyOffice + Belge inceleme | `ZDH_MARKUP`, MarkupLayer, pdf-lib; JWT, ICF, OfficeEditor; inceleme ekranı | Kullanıcının ayrıca önemli dediği iki özellik |
| M5 | Gelen-giden evrak | Kayıt, numara, havale, cevap, kabinete dosyalama, WF05/WF06 | M2'ye dayanır |
| M6 | Kalite | Dört ekran, ZCL_DH_QDM, okuma onayı görevleri | M2 ve M3'e dayanır |
| M7 | Yetki analizi + Entegrasyonlar + §9.3 yeniden düzenlemeler | Yetki açıklaması; entegrasyon günlüğü; 12 mevcut ekranın prototip düzeni | Sona kalanlar; her biri bağımsız |

Her kilometre taşı: plan (`docs/superpowers/plans/`), TDD ile yapım, lint + tüm testler, kayıt, gönderim. Menüde ilgili öğenin hedefi “soon” yerine yeni ekrana döner.

## 14. Ertelenen ya da kurucuya bırakılanlar

- Content Server adresi, OAC0 depo kimlikleri (kullanıcıdan bekleniyor).
- OnlyOffice kurulumu ve JWT anahtarı (kurucu, sistemde).
- Web Dispatcher ile dış paylaşım yolunun açılması (kurucu).
- E-imza, OCR, tam metin arama, mobil tarama, Outlook eklentisi, rapor tasarımcısı (§3).

## Ek A. Prototip envanteri özeti

Ekran başına ayrıntılı envanter `docs/prototip-envanteri.md`'dedir; her uygulama planı ilgili bölümüne başvurur. Ana kurallar:

- Durum renkleri: Arşivlendi=bilgi, Akışta=uyarı, İmzalı=iyi, Taslak=nötr, Reddedildi=kötü, Gecikmiş/Gecikti=kötü, Riskte=uyarı, Zamanında=iyi, Planlandı=mor, Yürürlükte=iyi, Revizyonda=uyarı, Yürürlükten kalktı=kötü (tam liste prototip `core.js` `PILL`).
- SLA: kalan süre bitti → Gecikmiş; SLA'nın %75'i geçti → Riskte; değilse Zamanında (prototipte 24 saatlik adım için 18/24 sa eşikleri).
- Görevde Reddet ve İade et için açıklama zorunlu.
- Saklama bitişi = başlangıç tarihi + saklama yılı; hukuki kilitli belge silinmez, imha edilmez.
- Çöp kutusu 30 gün; kalıcı silme Arşiv yöneticisi onayıyla.
- Dış paylaşım: en çok 30 gün; parolasız bağlantı yalnız “Genel”; “Gizli” dışarı paylaşılamaz; izinli alan adları ayarlardan; “Kuruma özel” dış paylaşım birim yöneticisi onayı ister.
- Kalite: sonraki gözden geçirme = yürürlük + aralık (ay); yürürlüğe almada rev +1 (ilk yayında değil), önceki revizyon kapanır, dağıtım listesine okuma onayı görevi ve e-posta; reddetmede not zorunlu.
- Evrak: GLN-/GDN-YYYY-NNNNNN; cevap süresi iş günü (3/10) ya da 30 gün ya da yok.
- Yetki değerlendirme sırası: kullanıcı kilidi → hukuki kilit (silme/imha) → rol izni → organizasyon kapsamı → gizlilik seviyesi → belgeye özel erişim → alan kısıtları.
