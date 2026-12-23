# DocHub — Toplu kurulum kontrol listesi (tek seferlik)

Bu liste, DocHub'ı sisteme **bir kez, baştan sona** kurmak içindir. Daha önce hiçbir parça kurulmadığı varsayılır.

`docs/kurulum.md` aşama aşama yazılmıştır (Aşama 1, M1…M8). Orada her bölüm "etkinleştir, yeniden bağla, yeniden dağıt" adımlarını tekrarlar. Burada sistemin tamamı bağımlılık sırasıyla bir kez geçilir. Ayrıntı için her satırda kurulum.md bölümü verilir (ör. "kurulum §12.4").

Kurallar:
- Satırları sırayla izleyin. Bir bölümün "Tamam" satırı sağlanmadan sonrakine geçmeyin.
- kurulum.md'deki "yeniden etkinleştirin", "yeniden yayınlayın", "UI dağıtımını yeniden yapın" adımları ilk kurulumda **bir kez** yapılır; tekrar gerekmez.
- Tablolar ilk kez oluştuğu için SE14 "Activate and adjust database" adımları (kurulum §12.1, §13.1) ilk kurulumda gerekmez.
- Eski `zdh.cabinet` (`ZDH_CABINET`) uygulaması kurulmaz; Kabinetler ekranı ana uygulamanın içindedir.
- Parola, anahtar, belirteç ve sunucu adresi bu belgeye yazılmaz (bkz. bölüm 12).

Sistemler: **arka uç** S/4HANA 2022 (SAP_BASIS 7.57): ABAP, CDS, RAP, servis bağlamaları. **Ön uç** Fiori/Gateway hub (SAP_UI 7.57): UI5 uygulamaları, Launchpad, OData V4 servis grubu yayını. Ayrıntı: `docs/sistem-bilgileri.md`.

---

## 0. Ön koşullar ve kimden ne beklenir

### 0.1 Basis

- [ ] Ön uçta SM59: arka uca giden RFC hedefi var (sistem takma adı bunu kullanır). Kimlik bilgileri yalnız SM59'da. (kurulum §4.2)
- [ ] Arka uçta STRUST: **SSL client (Standard)** PSE hazır; dış sunucu sertifikaları buraya eklenecek. (kurulum §13.4)
- [ ] Arka uçta SCOT: SMTP düğümü (giden posta) tanımlı; SOST gönderim işi planlı. (kurulum §10.5)
- [ ] Arka uçta SCOT: SMTP **girişi** (gelen posta) açık; SMTP portu açık, DNS/posta sunucusunda DocHub adresleri SAP'ye yönlendirilmiş. (kurulum §22.5)
- [ ] SICF'te yeni düğüm açma ve Web Dispatcher/ters vekilde yol açma yetkisi olan kişi belli. (kurulum §12.5, §13.7)
- [ ] Launchpad teması **SAP Horizon** (Morning ya da Evening): `zdh.lib` yalnız Horizon tema dosyalarıyla gelir; Quartz, Belize ya da özel temada kitaplık denetimleri (KPI kutuları, zaman çizgisi, önizleme, yükleyici) biçimsiz görünür.
- [ ] abapGit arka uçta kurulu. Kurulu değilse kurulum §1'e ve `docs/sistem-bilgileri.md` "Açık sorular"a bakın.

### 0.2 Henüz beklenen bilgiler (kod parametriktir)

- [x] Content Server bilgileri geldi (15.12.2026, `docs/sistem-bilgileri.md`): depo `ZTEST`, geliştirme `http://10.34.23.33:1090/sapcs`, üretim `http://10.34.23.32:1090/sapcs`. Yalnız tablolar dolar: `ZDH_REPO` (Depolar), `ZDH_SERVER` (Sunucular), `ZDH_CONFIG` (`REG_REPO`), `ZDH_INT_CFG` (Entegrasyonlar). Kod değişmez. (kurulum §8, §14.4, §19.3)
- [ ] Bilgiler gelmeden kurulum sürer: geliştirme/test istemcisinde `ZD` (DB) deposu kullanılır. Üretim istemcisinde `ZD` açılmaz. (kurulum §3)

### 0.3 OnlyOffice (kurumun BT ekibi)

- [ ] Document Server (7.x ve üstü) ayrı sunucuya kurulu, HTTPS sertifikalı. (kurulum §13.3)
- [ ] JWT açık; anahtar en az 32 karakter, `local.json` içinde. Anahtar yalnız iki yere girilir: `local.json` ve SAP'de `ZDH_OO_SECRET` raporu (SSF zarfıyla `ZDH_SECRET` tablosuna). Depoya, bu belgeye, sohbete yazılmaz. (kurulum §13.3, §13.5)
- [ ] Document Server'dan SAP'nin `/sap/bc/zdh_oo` yoluna HTTPS çıkışı açık. (kurulum §13.3)

### 0.4 Roller ve kişiler

| Kim | Ne yapar |
| --- | --- |
| Geliştirici | abapGit, etkinleştirme, ABAP Unit, servis bağlaması, UI dağıtımı |
| Basis | SM59, STRUST, SSFA, SCOT, SO50, SICF, OAC0, SM36, servis grubu yayını |
| Yetki yöneticisi | PFCG rolleri, hizmet kullanıcıları, `S_TABU_NAM` |
| BT ekibi | OnlyOffice Document Server |
| DocHub yöneticisi | Ayarlar, organizasyon, roller, belge türleri, kabinetler, kurallar |

---

## 1. Arka uç: paket, kod, etkinleştirme, birim testleri

### 1.1 Paket ve abapGit

- [ ] SE80/SE21: paket `ZDOCHUB` yoksa oluşturun (yazılım bileşeni `HOME`, Z taşıma katmanı). (kurulum §1)
- [ ] SAP GUI'ye **EN** diliyle girin: deponun ana dili İngilizcedir, abapGit başka oturum dilinde Pull'u reddeder (ya da abapGit → Advanced → Open in Main Language).
- [ ] abapGit → **New Online**: depo ve dal kurulum §1'deki gibi; paket `ZDOCHUB`; Folder logic `PREFIX`. (kurulum §1)
- [ ] **Pull**: sekiz alt paket gelir: `ZDOCHUB_CORE`, `ZDOCHUB_DOC`, `ZDOCHUB_ADMIN`, `ZDOCHUB_RPT`, `ZDOCHUB_WF`, `ZDOCHUB_COLLAB`, `ZDOCHUB_REG`, `ZDOCHUB_QM` (klasörler `abap/src/core`, `doc`, `admin`, `rpt`, `wf`, `collab`, `reg`, `qm`).
- [ ] Depo özel ise GitHub erişim belirtecini yalnız abapGit penceresine girin, kaydetmeyin. (kurulum §1)
- [ ] Tamam: abapGit listesinde kırmızı (eksik) nesne yok.
- [ ] SAP sistemi github.com'a ulaşamıyorsa (`NIECONN_REFUSED`): **New Offline** depo açın, kökünde `.abapgit.xml` olan ZIP'i **Import ZIP** ile yükleyip **Pull** yapın. Güncellemelerde aynı depoda yeni ZIP → Import ZIP → Pull.
- [ ] 15.12.2026 öncesi bir çekimden kalan **veri öğesi `ZDH_VLIST`** varsa silin (SE11 → Veri türü → `ZDH_VLIST` → Sil): aynı adlı tabloyla çakışır; yerine `ZDH_VLIST_ID` geldi. abapGit Pull silme önerirse onaylayın.

### 1.2 Toplu etkinleştirme (tüm paketler, tek sıra)

abapGit çekerken toplu etkinleştirir. Kalanlar için SE80 → `ZDOCHUB` → **Etkin olmayan nesneler** (`Ctrl+F3`). Takılırsa şu sırayı izleyin:

- [ ] 1. Tüm paketlerde alan adları ve veri öğeleri (`ZDH_*` DOMA/DTEL). (kurulum §2)
- [ ] 2. Tüm tablolar, taslak tabloları (`…_D`) ile birlikte. `ZDH_ROLE_APP` erken etkin olmalı (`ZI_DH_UserRegApp` onu okur). (kurulum §2, §17.1, §18.1)
- [ ] 3. İleti sınıfı `ZDH` ve yetki nesnesi `ZDH_APP`. (kurulum §2)
- [ ] 4. Arayüzler ve CDS'e bağlı olmayan sınıflar: `ZDOCHUB_CORE` önce (`ZCL_DH_AUTH`, `ZCL_DH_CONFIG`, `ZCL_DH_SETUP` …), sonra `ZDOCHUB_REG` (`ZIF_DH_CALENDAR`, `ZCL_DH_CALENDAR`, `ZCL_DH_NUMBER`), `ZDOCHUB_QM` (`ZCL_DH_QDM`). (kurulum §14.1, §15.1, §18.1, §19.1)
- [ ] 5. CDS: `ZI_` → `ZR_` → `ZC_`, sonra DCL, sonra DDLX. Paket sırası: CORE → ADMIN → DOC → RPT → WF → COLLAB → REG → QM. (kurulum §2 ve her bölümün ".1" alt bölümü)
- [ ] 6. Soyut ve özel varlıklar (`ZA_DH_*`, özel `ZC_DH_*`) ve sorgu sınıfları (`ZCL_DH_Q_*`).
- [ ] 7. Davranış tanımları `ZR_` → `ZC_`, sonra davranış havuzları (`ZBP_R_DH_*`).
- [ ] 8. Raporlar: `ZDH_SETUP`, `ZDH_VERIFY`, `ZDH_PERM_SEED`, `ZDH_OO_SECRET`, `ZDH_KPI_JOB`, `ZDH_RPT_JOB`, `ZDH_WF_JOB`, `ZDH_WF_RUN`, `ZDH_FINAL_JOB`, `ZDH_TRASH_JOB`, `ZDH_INDEX_JOB`.
- [ ] Kilit nesnesi `EZDH_WF_QUEUE` etkin (SE11; `ENQUEUE_EZDH_WF_QUEUE` üretilir). Etkin değilse `ZDH_WF_RUN` döker. (kurulum §11.5.1)
- [ ] 9. En son altı servis tanımı: `ZUI_DH_MAIN`, `ZUI_DH_RPT`, `ZUI_DH_WF`, `ZUI_DH_COLLAB`, `ZUI_DH_REG`, `ZUI_DH_QM`.
- [ ] SE54 → `ZDH_SECRET` → Authorization Group `ZDHS` (yoksa oluşturun). abapGit bunu taşımaz. (kurulum §13.1 madde 5)
- [ ] Etkinleştirme hatası "draft" ya da "total etag" ise metni not edin; SAP notu gerekebilir. (kurulum §2)
- [ ] İlk kez doğrulanacak yapılar hata verirse metni bildirin: kurulum §15.1, §17.1, §18.1, §19.1, §20.1, §21.1 ve §22.1'deki notlar (ör. `ZCL_DH_MAIL_INBOUND`, `IF_INBOUND_EXIT_BCS`).
- [ ] Tamam: `ZDOCHUB` ve alt paketlerinde etkin olmayan nesne yok.

### 1.3 ABAP Unit (tüm paket, tek seferde)

- [ ] ADT: `ZDOCHUB` → **Run As → ABAP Unit Test** (alt paketler dahil). Ya da SE38 `RS_AUCV_RUNNER`, paket `ZDOCHUB`, alt paketler işaretli. (kurulum §16.2)
- [ ] Testler geliştirme ortamında hiç çalıştırılmadı (yalnız abaplint). Kırmızı testin adını ve iletisini bildirin.

Test sınıfı olan nesneler (`*.clas.testclasses.abap`):

| Paket | Sınıflar |
| --- | --- |
| `ZDOCHUB_CORE` | `ZCL_DH_AUDIT`, `ZCL_DH_AUTH`, `ZCL_DH_CONFIG`, `ZCL_DH_FILE_RULES`, `ZCL_DH_INT_LOG`, `ZCL_DH_INT_TEST`, `ZCL_DH_LANGUAGE`, `ZCL_DH_ORG_FLATTEN`, `ZCL_DH_SERVER`, `ZCL_DH_SETUP`, `ZCL_DH_STORAGE_DB`, `ZCL_DH_STORAGE_FACTORY`, `ZCL_DH_SYS_STAT` |
| `ZDOCHUB_DOC` | `ZBP_R_DH_DOCUMENT`, `ZBP_R_DH_FOLDER`, `ZCL_DH_CAB_AUTH`, `ZCL_DH_CAB_OPEN`, `ZCL_DH_DUPLICATE`, `ZCL_DH_FOLDER_ACL_CALC`, `ZCL_DH_HOLD`, `ZCL_DH_INDEX_REBUILD`, `ZCL_DH_INDEX_VALIDATOR`, `ZCL_DH_MAIL_STORE`, `ZCL_DH_Q_CONTENT`, `ZCL_DH_RETENTION`, `ZCL_DH_SAP_FILL`, `ZCL_DH_SEARCH`, `ZCL_DH_TEXT_CDS_TEST`, `ZCL_DH_TRASH`, `ZCL_DH_VERSION` |
| `ZDOCHUB_ADMIN` | `ZBP_R_DH_CABINETTPL`, `ZBP_R_DH_DOCTYPE`, `ZBP_R_DH_ORG`, `ZBP_R_DH_REPO`, `ZBP_R_DH_USERPREF`, `ZCL_DH_CAB_TPL`, `ZCL_DH_DTYPE_SUGGEST`, `ZCL_DH_Q_AUTH` |
| `ZDOCHUB_RPT` | `ZBP_R_DH_REPORTSUB`, `ZCL_DH_KPI`, `ZCL_DH_MAIL`, `ZCL_DH_REPORT` |
| `ZDOCHUB_WF` | `ZBP_R_DH_FLOW`, `ZBP_R_DH_FLOWINSTANCE`, `ZBP_R_DH_TASK`, `ZBP_R_DH_WFACTION`, `ZBP_R_DH_WFFUNC`, `ZCL_DH_WF_ACT_SAMPLE`, `ZCL_DH_WF_ASSIGN`, `ZCL_DH_WF_COND`, `ZCL_DH_WF_CTX`, `ZCL_DH_WF_DESIGN`, `ZCL_DH_WF_ENGINE`, `ZCL_DH_WF_EXPR`, `ZCL_DH_WF_FCALL`, `ZCL_DH_WF_FUNC_Q`, `ZCL_DH_WF_GRAPH`, `ZCL_DH_WF_IFACE`, `ZCL_DH_WF_NOTIFY`, `ZCL_DH_WF_RUNNER`, `ZCL_DH_WF_SLA`, `ZCL_DH_WF_STAT`, `ZCL_DH_WF_VALIDATE`, `ZCL_DH_WF_VARS` |
| `ZDOCHUB_COLLAB` | `ZBP_R_DH_COMMENT`, `ZBP_R_DH_DOCRELATION`, `ZBP_R_DH_FAVORITE`, `ZBP_R_DH_FOLLOW`, `ZBP_R_DH_MARKUP`, `ZBP_R_DH_NOTIFICATION`, `ZBP_R_DH_SAVEDSEARCH`, `ZBP_R_DH_SHARE`, `ZBP_R_DH_TAG`, `ZCL_DH_CHECKOUT`, `ZCL_DH_DOC_ACCESS`, `ZCL_DH_DOC_TRACK`, `ZCL_DH_DOCX`, `ZCL_DH_FINAL`, `ZCL_DH_JWT`, `ZCL_DH_MARKUP`, `ZCL_DH_NOTIF`, `ZCL_DH_OO`, `ZCL_DH_OO_HTTP`, `ZCL_DH_PBKDF2`, `ZCL_DH_PDF_STAMP`, `ZCL_DH_SHARE`, `ZCL_DH_SHARE_HTTP` |
| `ZDOCHUB_REG` | `ZCL_DH_LETTER`, `ZCL_DH_NUMBER`, `ZCL_DH_REG` |
| `ZDOCHUB_QM` | `ZCL_DH_QDM` |

- [ ] `ZCL_DH_STORAGE_CS` birim testi içermez; Content Server bağlanınca denenir (bölüm 7.3). (kurulum §2)
- [ ] Tamam: tüm testler yeşil.

---

## 2. İlk değerler: `ZDH_SETUP` ve `ZDH_CONFIG`

- [ ] İlk kurulumda `REG_REPO` boştur (bu adımda Ayarlar ekranı henüz yok): evrak türleri `ZEV_IN`/`ZEV_OUT` `ZD` deposuyla açılır. **Üretim istemcisinde `ZD` oluşturulmaz**; bölüm 7.3'te bu iki türün deposu gerçek depoyla değiştirilene kadar evrak yüklemesi `ZDH/020` verir. (kurulum §14.3)
- [ ] SE38 → `ZDH_SETUP` → **Test run** işaretli çalıştırın, listeyi okuyun. İşareti kaldırıp yeniden çalıştırın. `ZDH_APP` ACTVT `02` gerekir. (kurulum §3)
- [ ] Rapor bir kerede yazar: temel `ZDH_CONFIG` değerleri, geliştirme deposu `ZD` (üretim dışı istemcide), 9 `ZDH_INT_CFG` satırı, sistem varsayılanları, belge türleri `ZEV_IN`/`ZEV_OUT`, taslak akışlar `WF05`/`WF06`, "Gelen-giden evrak" klasörü ve `REG_FOLDER`. (kurulum §3, §14.3, §19.3)
- [ ] Tamam: SE16 `ZDH_CONFIG`, `ZDH_INT_CFG` dolu; geliştirme istemcisinde `ZDH_REPO`'da `ZD` var.

Aşağıdaki anahtarlar UI kurulduktan sonra **DocHub Yapılandırma → Ayarlar** ekranından girilir (Düzenle → Kaydet; bölüm 10, adım 1). "Tohum" = `ZDH_SETUP` yazar.

| Anahtar | Anlamı | Örnek / varsayılan | kurulum |
| --- | --- | --- | --- |
| `MAX_FILE_MB` | En büyük dosya (MB) | `100` (tohum) | §3 |
| `ALLOWED_EXTENSIONS` | İzinli uzantılar | `pdf,tif,…,dwg` (tohum) | §3 |
| `TRASH_DAYS` | Çöp kutusu süresi (gün) | `30` (tohum) | §3, §19.3 |
| `APP_URL` | E-posta bağlantılarının ön eki; `&/` ile biter. **Mutlaka girin.** | `https://<ön-uç>/sap/bc/ui2/flp#DocHub-manage&/` | §10.3 |
| `STORAGE_CAP_GB` | Depolama raporunda kapasite çizgisi | `3000` | §10.3 |
| `MAIL_SENDER` | E-posta göndereni; boşsa e-posta testi hata verir | (kurum adresi) | §19.3 |
| `SHARE_BASE_URL` | Dış bağlantı adresi; boşsa bağlantı/e-posta paylaşımı kapalı | `https://<dış-adres>/sap/bc/zdh_share` | §12.4, §12.5 |
| `SHARE_MAX_DAYS` | Dış paylaşımın en uzun süresi | `30` | §12.4 |
| `SHARE_DOMAINS` | E-postayla paylaşılabilen alan adları | boş = hepsi | §12.4 |
| `SHARE_EXT_MAX_CONF` | Dışarı çıkabilen en yüksek gizlilik | `1` | §12.4 |
| `SHARE_NOPW_MAX_CONF` | Parolasız bağlantının en yüksek gizliliği | `0` | §12.4 |
| `SHARE_WM_STRICT` | `X`: damgalanamayan PDF dışarı verilmez | boş | §12.4 |
| `SHARE_APPROVE_CONF` | Bu ve üstü dış paylaşım yönetici onayı ister; `5` = kapalı | `1` | §12.4 |
| `SHARE_DEFAULT_DAYS` | Paylaşım penceresinin varsayılan süresi | `7` (tohum) | §19.4 |
| `OO_URL` | Document Server'ın tarayıcı adresi; boşsa Office düzenleme kapalı | `https://<oo-sunucu>/` | §13.8 |
| `OO_SAP_URL` | Document Server'ın SAP'ye ulaştığı adres | `https://<sap>/sap/bc/zdh_oo` | §13.8 |
| `OO_SESSION_HOURS` | Düzenleme oturumu süresi (saat) | `8` | §13.8 |
| `REG_REPO` | Evrak dosyalarının deposu (OAC0 kimliği) | CS bilgisi gelince | §14.4 |
| `REG_FOLDER` | Evrakın kök klasörü | (tohum) | §14.4 |
| `REG_IN_FMT` | Gelen evrak numarası | `GLN-{YYYY}-{NNNNNN}` | §14.4 |
| `REG_OUT_FMT` | Giden evrak numarası | `GDN-{YYYY}-{NNNNNN}` | §14.4 |
| `REG_CALENDAR` | Cevap süresi için fabrika takvimi (SCAL) | `TR` | §14.4 |
| `QACK_DAYS` | Okuma onayı süresi (gün) | `7` (boşsa varsayılan) | §15.3 |
| `QCR_FMT` | Değişiklik talebi numarası | `DDT-{YYYY}-{NNNN}` (boşsa varsayılan) | §15.3 |
| `COMPANY_NAME` | Organizasyon ağacının kök adı | şirketin tam adı | §18.3 |
| `COMPANY_CODE` | SAP şirket kodu | — | §18.3 |
| `DEFAULT_LANG` | Tercihi olmayan herkesin dili; bilerek tohumlanmaz. Kurum kararıyla. | boş / `tr`/`en`/`ru`/`uz` | §19.3, §19.4 |

- [ ] Kaydedilen ama henüz uygulanmayan anahtarlar (`TIMEZONE`, `DATE_FORMAT`, `CURRENCY`, `VIRUS_SCAN`, `PDFA`, `SESSION_MIN`, `WATERMARK`, `BULK_APPROVAL`, `DOC_NO_FORMAT`, `RETENTION_YEARS`, `DESTROY_APPROVAL`) için işlem gerekmez. (kurulum §19.4)

---

## 3. Servis bağlamaları ve ön uç yayını

Altı bağlama abapGit ile gelir (`*.srvb.xml`, her biri servis tanımıyla aynı pakette, yayınlanmamış). Pull'dan sonra etkin değilse ADT'de toplu etkinleştirin; abapGit oluşturamazsa elle: servis tanımında sağ tık → **New Service Binding** → tür **OData V4 - UI** (kurulum §4.1). Ön uçta `/IWFND/V4_ADMIN` → **Publish Service Groups** ile aynı sistem takma adıyla yayınlayın (kurulum §4.2).

- [ ] Ön uç: `/IWFND/V4_ADMIN` → **Routing Configuration** → arka uca sistem takma adı (ör. `S4_DOCHUB`; varsa onu kullanın). (kurulum §4.2)

| Servis tanımı | Bağlama | Paket | Uygulamanın beklediği adres | kurulum |
| --- | --- | --- | --- | --- |
| `ZUI_DH_MAIN` | `ZUI_DH_MAIN_O4` | `ZDOCHUB_DOC` | `/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/` | §4 |
| `ZUI_DH_RPT` | `ZUI_DH_RPT_O4` | `ZDOCHUB_RPT` | `/sap/opu/odata4/sap/zui_dh_rpt_o4/srvd/sap/zui_dh_rpt/0001/` | §10.2 |
| `ZUI_DH_WF` | `ZUI_DH_WF_O4` | `ZDOCHUB_WF` | `/sap/opu/odata4/sap/zui_dh_wf_o4/srvd/sap/zui_dh_wf/0001/` | §11.2 |
| `ZUI_DH_COLLAB` | `ZUI_DH_COLLAB_O4` | `ZDOCHUB_COLLAB` | `/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/` | §12.2 |
| `ZUI_DH_REG` | `ZUI_DH_REG_O4` | `ZDOCHUB_REG` | `/sap/opu/odata4/sap/zui_dh_reg_o4/srvd/sap/zui_dh_reg/0001/` | §14.2 |
| `ZUI_DH_QM` | `ZUI_DH_QM_O4` | `ZDOCHUB_QM` | `/sap/opu/odata4/sap/zui_dh_qm_o4/srvd/sap/zui_dh_qm/0001/` | §15.2 |

- [ ] Altı bağlamayı, altı servis tanımı etkinleştikten **sonra** oluşturun; böylece tüm varlıklar ilk seferde girer.
- [ ] Arka uçta bağlamada **Publish**: zararsızdır, yerel denemeyi açar; kullanıcıların kullandığı yayın ön uçtakidir (sonraki satır). (kurulum §4.1)
- [ ] Ön uçta altı grubu yayınlayın (taşıma isteği ve `ZDOCHUB` ya da ön uç Z paketi). (kurulum §4.2)
- [ ] Yayın sonrası değişiklik olursa grubun önbelleğini temizleyin (`/IWFND/V4_ADMIN` ya da `/IWFND/CACHE_CLEANUP`). (kurulum §13.2)
- [ ] Tamam: her adresin sonuna `$metadata` ekleyip ön uçta açın; beklenen varlık kümeleri kurulum §4.2, §10.2, §11.2, §12.2, §13.2, §14.2, §15.2'deki "Tamam" satırlarında.

---

## 4. Yetki: PFCG rolleri, `ZDH_APP`, DocHub izinleri

### 4.1 Yetki nesnesi `ZDH_APP` (tek alan `ACTVT`)

| ACTVT | Anlamı |
| --- | --- |
| `16` | DocHub'ı kullan |
| `02` | Yönet: yönetim ekranları, günlükler, `ZDH_SETUP`, `ZDH_VERIFY`, `ZDH_OO_SECRET`, `ZDH_PERM_SEED`, `ZDH_FINAL_JOB`; tüm kabinet harfleri ve hukuki kilit |

(kurulum §5, §13.5, §16.1, §21.2, §22.2)

### 4.2 PFCG rolleri (her iki sistemde aynı ad)

- [ ] Arka uç `ZDH_USER`: menü **G4BA** → altı servis grubu; `ZDH_APP` ACTVT `16`. (kurulum §5.1)
- [ ] Arka uç `ZDH_ADMIN`: aynı menü; `ZDH_APP` ACTVT `02`, `16`. (kurulum §5.1)
- [ ] G4BA grupları: `ZUI_DH_MAIN_O4`, `ZUI_DH_RPT_O4`, `ZUI_DH_WF_O4`, `ZUI_DH_COLLAB_O4`, `ZUI_DH_REG_O4`, `ZUI_DH_QM_O4`. (kurulum §5.1)
- [ ] Ön uç `ZDH_USER`: katalog `ZDH_CATALOG_USER`, grup `ZDH_GROUP_USER`; yetkilerde elle `S_START` = `R3TR` / `G4BA` / `ZUI_DH_*` (IWSG yalnız V2 listeler). (kurulum §5.2)
- [ ] Ön uç `ZDH_ADMIN`: ek olarak `ZDH_CATALOG_ADMIN`, `ZDH_GROUP_ADMIN`. (kurulum §5.2)
- [ ] Ön uç: `S_START` iki rolde de; 403 alınırsa SU53 çıktısını iletin. (kurulum §5.2)
- [ ] Profil üretin, **User Comparison** yeşil. (kurulum §5)
- [ ] Belge yükleyen kullanıcılara `S_TABU_NAM` (ACTVT `03`, TABLE = okunacak SAP tablosu) verin; "SAP'den doldur" için. Yetki yoksa alan boş kalır. (kurulum §21.4)
- [ ] Arka plan işi kullanıcısı (sistem kullanıcısı): `ZDH_FINAL_JOB` için `ZDH_APP` `02`. (kurulum §13.9)
- [ ] Akış kuyruğu kullanıcısı `ZDH_WF_BATCH`: SU01 tip **B (Sistem)**, parolayı siz verirsiniz (hiçbir yere yazılmaz). `ZDH_ADMIN` **değil**; yalnız DocHub akış yetkisi (`ZDH_APP` `16`, `ZDH_USER` yeter) ve izin listesindeki (`ZDH_WF_FUNC`) fonksiyonların istediği yetkiler. (kurulum §11.5.1)
- [ ] Test kullanıcıları: `DH_TEST_A` her iki sistemde `ZDH_ADMIN`; `DH_TEST_B` her iki sistemde `ZDH_USER`. (kurulum §5.2)

### 4.3 DocHub içi izinler (PFCG'den gelmez; UI kurulunca bölüm 10'da verilir)

Belge erişimini DocHub'ın kendi tabloları belirler (rol atamaları, belge türü izinleri, klasör kuralları). Yetkilendirme → **Roller ve izinler** ekranında:

| İzin | Nerede | Ne açar | kurulum |
| --- | --- | --- | --- |
| Belge türü izinleri (görüntüle `RD`, yükle, sürüm, sil, değiştir `CH`) | Matris | Belge görme ve işlemler; kalite dokümanında `CH` | §9, §15.4, §18.3 |
| `SH` Paylaş | Matris, **Paylaş** sütunu | Belge paylaşma (yoksa ileti 100) | §12.3 |
| `DW` İndir, `WF` Akış başlat | Matris; `ZDH_PERM_SEED` ile tohumlanır | İndirme ve **Akış başlat** | §18.3 |
| Paylaşım izinleri | **Paylaşım** sekmesi | Kurum içi/dış paylaşım, en uzun süre | §18.4 madde 5 |
| Evrak izinleri (`REG`: ör. `I`, `G` gizli, `A` tüm birimler; giden kaydet, havale et) | **Kabinet ve evrak** sekmesi | Gelen-giden evrak | §14.5, §17.2, §18.4 madde 6 |
| Kabinet harfleri `V`, `C`, `U`, `A`, `X` | Kabinet başına | Görüntüle, alt klasör, belge ekle, yetki ver, boş klasör sil | §21.2 |
| Uygulama izinleri (`APP`): `DTYPE`, `REPO`, `FLOW`, `ROLE`, `ORG`, `AUDIT`, `RPT`, `BULK`, `HOLD` | **Uygulama izinleri** | `DTYPE`: Belge türleri ve kabinet şablonları; `HOLD`: hukuki kilit; öbürleri ilgili menü ekranları (ör. `ORG` Organizasyon yönetimi) | §18.4 madde 7, §20, §22.2 |
| Alan kısıtları (gizle, maskele, salt okunur) | Alan kuralları | Dizin alanı gösterimi | §18.4 madde 8 |


---

## 5. Arka plan işleri (SM36, arka uç)

İş kullanıcısı bir sistem kullanıcısıdır; parolası bu belgeye yazılmaz.

| İş / program | Zaman | Not | kurulum |
| --- | --- | --- | --- |
| `ZDH_KPI_JOB` | Her gün 02:00 | İlk kurulumda **bir kez elle** çalıştırın; yoksa panel boş | §10.4, §11.5 |
| `ZDH_RPT_JOB` | Her saat başı | Rapor abonelikleri; `P_TEST` yalnız listeler | §10.4 |
| `ZDH_WF_JOB` | Her saat başı | SLA aşımı işlemleri; `P_TEST` geri alır | §11.5 |
| `ZDH_WF_RUN` | Her dakika | Kullanıcı `ZDH_WF_BATCH`; `P_MAX` 50, `P_TEST` boş; SAP/kod adımı kuyruğu | §11.5.1 |
| `ZDH_FINAL_JOB` | Her 5 dakika | Varyantsız (`P_TEST` boş); `ZDH_APP` 02 yetkili kullanıcı | §13.9 |
| `ZDH_TRASH_JOB` | Her gün 03:00 | Değişkensiz; çöp ve saklama (`NOTIF_RET90`) bildirimleri; silmez | §19.3, §20.2 |
| `ZDH_INDEX_JOB` | Her gün 01:00 | `P_TYPE` boş = tüm türler | §20.2 |

- [ ] Yedi işi planlayın (`ZDH_WF_RUN` kullanıcı `ZDH_WF_BATCH` ile).
- [ ] `ZDH_KPI_JOB`'ı bir kez hemen çalıştırın.
- [ ] SOST gönderim işi (Basis) planlı. (kurulum §10.5)
- [ ] Tamam: SM37'de işler "Released"; ilk çalışmalar "Finished".

---

## 6. E-posta: SAPconnect ve SO50

- [ ] Giden: SCOT SMTP düğümü, SOST gönderim işi (bölüm 0.1). Bildirim, abonelik, paylaşım, tek kullanımlık kod ve okuma onayı e-postaları `CL_BCS` ile gider. (kurulum §10.5, §11.3, §12.6, §15.3)
- [ ] Alıcıların e-posta adresi SU01'de dolu; adressiz kullanıcıya gönderilmez (`ZDH/069`). (kurulum §10.5)
- [ ] `ZDH_CONFIG` `MAIL_SENDER` ve `APP_URL` dolu (bölüm 2). `MAIL_SENDER` bütün DocHub e-postalarının gönderen adresidir; boşsa gönderen, işi çalıştıran kullanıcıdır ve o kullanıcının (SM36 iş kullanıcısı, `ZDH_SHARE_SRV`) SU01 e-posta adresi yoksa gönderim SOST'ta hata verir. (kurulum §19.3, §10.3)
- [ ] Gelen: SCOT SMTP girişi açık (bölüm 0.1). (kurulum §22.5)
- [ ] SO50: her DocHub adresi için kural: İletişim türü **İnternet posta**, Alıcı adresi = kural adresi, Çıkış sınıfı **`ZCL_DH_MAIL_INBOUND`**. (kurulum §22.5)
- [ ] Aynı adresleri DocHub'da **Entegrasyonlar → E-posta kuralları** ile tanımlayın (bölüm 10). (kurulum §22.5)
- [ ] POP/IMAP hesabı tanımlanmaz. (kurulum §22)

---

## 7. SICF, OnlyOffice, Content Server (arka uç)

### 7.1 Dış paylaşım düğümü `/sap/bc/zdh_share`

- [ ] SU01: hizmet kullanıcısı (ör. `ZDH_SHARE_SRV`, tür *System*); yalnız kurulum §12.5 madde 3'teki tablo ve depo okuma yetkileri; DocHub rolü **verilmez**.
- [ ] SICF → `default_host/sap/bc` → alt düğüm `zdh_share` → Handler `ZCL_DH_SHARE_HTTP`. (kurulum §12.5)
- [ ] Logon Data: bu kullanıcı; parolası **yalnız SICF ekranında** girilir. Security Requirement: SSL. Düğümü etkinleştirin.
- [ ] Web Dispatcher/ters vekil: dışarı **yalnız** `/sap/bc/zdh_share/` açılır; `/sap/opu/`, `/sap/bc/ui2/`, `/sap/bc/ui5_ui5/` iç ağda kalır. (kurulum §12.5)
- [ ] `ZDH_CONFIG` `SHARE_BASE_URL` = dışarıdan görünen tam adres (bölüm 2).
- [ ] Kontrol: `https://<dış-adres>/sap/bc/zdh_share/deneme` → 404 "Link not found", `Cache-Control: no-store`, `X-Frame-Options: DENY`.

### 7.2 OnlyOffice

- [ ] STRUST → **SSL client (Standard)**: Document Server kök/ara sertifikaları. (kurulum §13.4)
- [ ] SSFA → uygulama **`ZDHOO`** (gerekirse önce SM30 `V_SSFAPPLIC`); PKCS#7, sistem PSE'si, AES256-CBC. (kurulum §13.4)
- [ ] SE38 → `ZDH_OO_SECRET` → Key `OO_JWT` → Value: Document Server'daki anahtarın aynısı → "OO_JWT: saved (SSF enveloped)." `ZDHOO` bundan önce hazır olmalı. (kurulum §13.5)
- [ ] SM59 → tür G → hedef **`ZDH_ONLYOFFICE`**: Document Server adı, port 443, No Logon, SSL Active, sertifika DEFAULT → Connection Test 200. (kurulum §13.6)
- [ ] SU01: hizmet kullanıcısı (ör. `ZDH_OO_SRV`, tür *System*); yetkiler kurulum §13.7 madde 2'deki gibi (`S_RFC`/`SSFG` dahil); DocHub rolü **verilmez**.
- [ ] SICF → `default_host/sap/bc` → alt düğüm `zdh_oo` → Handler `ZCL_DH_OO_HTTP`; parola yalnız SICF'te; SSL; etkinleştirin. (kurulum §13.7)
- [ ] Güvenlik duvarı: `/sap/bc/zdh_oo/` **yalnız Document Server ağından** açık; internete kapalı. (kurulum §13.7)
- [ ] `ZDH_CONFIG`: `OO_URL`, `OO_SAP_URL`, `OO_SESSION_HOURS` (bölüm 2). (kurulum §13.8)
- [ ] Launchpad CSP kullanılıyorsa `OO_URL` sunucusunu `script-src` ve `frame-src`'e ekleyin. (kurulum §13.8)
- [ ] Kontrol: `/sap/bc/zdh_oo/deneme` → 404; `/sap/bc/zdh_oo/file?token=x` → 403. (kurulum §13.7)

### 7.3 Content Server

- [x] Basis: OAC0'da `ZTEST` deposu tanımlı (OHD ve OHP). CSADMIN ile bağlantıyı bir kez sınayın. Depo sertifikası kendinden imzalı; Güvenlik = 1 olduğu için OAC0'da sertifika gönderilip etkinleştirilmiş olmalı (Basis). (kurulum §8)
- [ ] DocHub **Depolar ve sunucular → Sunucu ekle** (her sistemde kendi sunucusu): geliştirmede kimlik `OCD`, adres `http://10.34.23.33:1090/sapcs`; üretimde kimlik `OCP`, adres `http://10.34.23.32:1090/sapcs`; sertifika bitişi `01.01.2038`. (kurulum §19.3 madde 2)
- [ ] **Depolar**: yeni depo `ZTEST` (OAC0 ile **aynı**), saklama `CS`, etkin; **Sunucu** `OCD`/`OCP`, **Güvenlik** `İmzalı URL` (S). HTTPS olmadığından "şifreli" seçilmez. (kurulum §8, §19.3 madde 3)
- [ ] `ZDH_CONFIG` `REG_REPO` = `ZTEST`; Belge türlerinde (`ZEV_IN`, `ZEV_OUT` dahil) **Depo** alanını değiştirin. (kurulum §8, §14.3)
- [ ] **Entegrasyonlar → Yapılandır**: gerekiyorsa SM59 hedef adları. (kurulum §19.3 madde 4)
- [ ] Üretim istemcisinde `DB` depo kaydedilemez (ileti `022`). (kurulum §8)

---

## 8. UI dağıtımı (ön uç)

Beş proje, bu sırayla. Kütüphane önce gelir.

| Sıra | Proje | BSP (UI5 deposu) | Uygulama kimliği |
| --- | --- | --- | --- |
| 1 | `ui/zdh.lib` | `ZDH_LIB` | `zdh.lib` |
| 2 | `ui/zdh.explorer` | `ZDH_EXPLORER` | `zdh.explorer` |
| 3 | `ui/zdh.upload` | `ZDH_UPLOAD` | `zdh.upload` |
| 4 | `ui/zdh.admin` | `ZDH_ADMIN` | `zdh.admin` |
| 5 | `ui/zdh.main` | `ZDH_MAIN` | `zdh.main` (ana uygulama) |

- [ ] Arka uç servisleri ön uçta yayınlanmış olmalı (bölüm 3).
- [ ] **Yol A** (`npm run deploy`): `ui` klasöründe `npm ci`, sonra bir kez `npm i -D @sap/ux-ui5-tooling --workspaces`; ortam değişkenleri `DOCHUB_ABAP_URL`, `DOCHUB_ABAP_CLIENT`, `DOCHUB_TRANSPORT`; beş projeyi sırayla dağıtın. Kullanıcı adı ve parolayı araç sorar. (kurulum §6 Yol A)
- [ ] **Yol B** (`/UI5/UI5_REPOSITORY_LOAD`): her projede `npx ui5 build --clean-dest` → `dist` klasörü (**`zdh.lib` için `dist/resources/zdh/lib`**) → rapor: ad = BSP adı, paket `ZDOCHUB`, taşıma isteği. (kurulum §6 Yol B)
- [ ] Her yüklemeden sonra `/UI5/APP_INDEX_CALCULATE`. BSP adlarını değiştirmeyin. (kurulum §6)
- [ ] `ZDH_CABINET` daha önce dağıtıldıysa `/UI5/UI5_REPOSITORY_LOAD` → **Delete** ile silinebilir; `DocHubCabinet-display` eşlemesi ve `DocHubCabinet` anlamsal nesnesi artık gerekmez.
- [ ] Tamam: SICF'te `/sap/bc/ui5_ui5/sap/zdh_lib`, `zdh_explorer`, `zdh_upload`, `zdh_admin`, `zdh_main` etkin; `https://<ön-uç>/sap/bc/ui5_ui5/sap/zdh_lib/library.js` açılıyor. (kurulum §6)

---

## 9. Launchpad içeriği (ön uç)

- [ ] `/UI2/SEMOBJ`: anlamsal nesneler `DocHub`, `DocHubDocument`, `DocHubAdmin`, `DocHubUserPref`. (kurulum §7.1)
- [ ] `/UI2/FLPD_CUST` → katalog **`ZDH_CATALOG_USER`**: önce Target Mapping (SAPUI5 Fiori App, URL `/sap/bc/ui5_ui5/sap/<bsp küçük harf>`, ID = uygulama kimliği, tüm cihazlar), sonra Tile. (kurulum §7.2)

| Anlamsal nesne - eylem | Uygulama / BSP | Döşeme |
| --- | --- | --- |
| `DocHub-manage` | `zdh.main` / `ZDH_MAIN` | **DocHub** (alt başlık: İçerik yönetimi) |
| `DocHubDocument-search` | `zdh.explorer` / `ZDH_EXPLORER` | Belge Gezgini |
| `DocHubDocument-display` | `zdh.explorer` / `ZDH_EXPLORER` | Yok; parametre `DocId`, **Allow additional parameters** |
| `DocHubDocument-upload` | `zdh.upload` / `ZDH_UPLOAD` | Belge Yükle; `Folder` isteğe bağlı |
| `DocHubUserPref-manage` | `zdh.admin` / `ZDH_ADMIN` | Dilim; `page=UserPref` |

- [ ] Katalog **`ZDH_CATALOG_ADMIN`**: `DocHubAdmin-manage` → `zdh.admin` / `ZDH_ADMIN`, döşeme "DocHub Yapılandırma". (kurulum §7.2)
- [ ] Gruplar: `ZDH_GROUP_USER` (kullanıcı döşemeleri), `ZDH_GROUP_ADMIN` (yönetim döşemesi). Kurum standardına göre alanlar ve sayfalar da olur. (kurulum §7.3)
- [ ] Kullanıcı grubunda tek gerekli döşeme **DocHub** (`DocHub-manage`); öbürleri isteğe bağlı. (kurulum §7.2, §7.3)
- [ ] PFCG ön uç rollerine katalog ve grubu ekleyin (bölüm 4.2). (kurulum §7.4)
- [ ] Tamam: `DH_TEST_A` **DocHub** ve **DocHub Yapılandırma**'yı görür; `DH_TEST_B` yalnız **DocHub**'ı. (kurulum §7.4)

---

## 10. Veri hazırlığı (canlıya geçiş, DocHub ekranlarında)

Yönetici (`ZDH_APP` 02) ile **DocHub** döşemesinden yapılır. Yönetim ekranları taslaklıdır: her kayıt **Düzenle → Kaydet**.

- [ ] 1. **Ayarlar**: bölüm 2 tablosundaki anahtarlar (en az `APP_URL`, `MAIL_SENDER`, `COMPANY_NAME`, `COMPANY_CODE`; kullanılacaksa `SHARE_*`, `OO_*`, `REG_*`). `DEFAULT_LANG` kurum kararıyla. (kurulum §10.3, §12.4, §13.8, §14.4, §18.3, §19.3)
- [ ] 2. **Organizasyon**: birimler; isteğe bağlı **SAP OM'den eşitle** (`ZCL_DH_ORG_SYNC` yoksa ileti 155). (kurulum §18.3 madde 4)
- [ ] 3. Her birimin **Yönetici** alanı (akış, SLA, evrak havalesi, paylaşım onayı, değişiklik talebi buna bakar). (kurulum §11.3, §14.5, §15.4)
- [ ] 4. **Kullanıcılar → SAP'den eşitle**; her kişinin ana birimini kontrol edin. (kurulum §18.3 madde 3, 5)
- [ ] 5. **Depolar ve sunucular**, **Entegrasyonlar**: bölüm 7.3 (CS bilgileri geldiyse).
- [ ] 6. **Belge türleri ve indeksler**: türler, depo, indeks alanları, mükerrer anahtarı, TR/EN/RU/UZ metinleri; akış bağlantısı sonra (adım 10). (kurulum §9, §20)
  - [ ] Hukuki kilit konacak türlerde **Hukuki kilit** (`HOLD_ALLOWED`) işaretli. (kurulum §22.2)
  - [ ] E-postadan belge alınacak türlerin biçimlerine (`FORMATS`) `html` ve `txt` ekleyin. (kurulum §22.5 madde 5)
  - [ ] `ZEV_IN`/`ZEV_OUT`: depo, saklama 120 ay, gizlilik varsayılanı gözden geçirin. (kurulum §14.3)
- [ ] 7. **Roller ve izinler**: bölüm 4.3 tablosu — belge türü izinleri, `SH`, paylaşım, evrak (`ZEV_IN`/`ZEV_OUT` dahil), kabinet harfleri, `APP` izinleri (`DTYPE`, `HOLD` …), kalite rolüne `CH`, alan kısıtları. Kabinet izinleri verilmeden kabinetler yönetici dışındakilere görünmez. (kurulum §12.3, §14.5, §15.4, §18.4, §21.2, §22.2)
- [ ] 8. **Rol atamaları**: kullanıcı × rol × kapsam (kendi birimi, sektör, belirli birim, tüm şirket) × geçerlilik. (kurulum §5, §18)
- [ ] 9. SE38 → `ZDH_PERM_SEED`: önce **P_TEST**, sonra gerçek çalışma; indirmemesi gereken rollerde **İndir**'i kaldırın. (kurulum §18.3 madde 1)
- [ ] 10. **Akış tasarımcısı**: `WF05`, `WF06`'yı **Doğrula → Yayınla**; kendi akışlarınızı yayınlayın; Belge türlerinde **Akış** ve **Başlatma** (`A`/`M`). (kurulum §11.4, §14.5)
- [ ] 11. **Kabinet şablonları → Yayınla**; **Kabinetler → Yeni kabinet**; **Alt klasör**. (kurulum §21.3)
- [ ] 12. **Entegrasyonlar → E-posta kuralları**: adres (SO50 ile aynı), belge türü, birim, klasör, etkin. (kurulum §22.5)
- [ ] 13. **Evrak kayıt → Yazı şablonları**: `.docx` (en çok 2 MB) ve ad; yer tutucular kurulum §22.3'te.
- [ ] 14. Eski sistemden süren evrak numarası varsa SE16 `ZDH_NUM`'da o yılın son numarası. (kurulum §14.4)
- [ ] 15. Kalite dokümanları ve dağıtım listeleri gerektikçe. (kurulum §15.4)

---

## 11. Kabul testi (sırayla)

- [ ] 1. SE38 → `ZDH_VERIFY` (yönetici ile, sonra DocHub rolü de atanmış bir yöneticiyle; rapor `ZDH_APP` ACTVT `02` ister, yalnız `ZDH_USER` rolündeki kullanıcı `ZDH/040` alır): FAIL yok ya da yedek uygulandı. OnlyOffice kurulmadıysa `OO_JWT` satırındaki FAIL yok sayılır. (kurulum §16.1, §16.3)
- [ ] 2. Her servisin `$metadata`'sını kaydedip `node scripts/compare-metadata.mjs <dosya>` (`ui/` klasöründe): her servis için `Toplam 0 fark.` (kurulum §16.4)
- [ ] 3. Temel kabul: `DH_TEST_A` A1–A10, `DH_TEST_B` B1–B6. (kurulum §9)
- [ ] 4. Panel ve raporlar. (kurulum §10.7)
- [ ] 5. Onay akışları. (kurulum §11.7)
- [ ] 6. Paylaşım ve iş birliği; dış bağlantı ve filigran. (kurulum §12.5, §12.8)
- [ ] 7. İşaretleme, OnlyOffice, nihai sürüm. (kurulum §13.11)
- [ ] 8. Gelen-giden evrak; madde 8'i özellikle izleyin. (kurulum §14.7)
- [ ] 9. Kalite doküman yönetimi; madde 10'u özellikle izleyin. (kurulum §15.7)
- [ ] 10. Gizli evrak izni, geri çekme bildirimi, ETag. (kurulum §17.2)
- [ ] 11. Yetkilendirme ekranları. (kurulum §18.4)
- [ ] 12. Sistem ekranları, çöp kutusu kalıcı silme. (kurulum §19.5)
- [ ] 13. Belge türleri, kabinet şablonları, indeks işi. (kurulum §20.4)
- [ ] 14. Belge gezgini, kabinetler, belge yükle. (kurulum §21.6)
- [ ] 15. Hukuki kilit, yazı şablonu, CSV, e-posta kutusu. (kurulum §22.7)
- [ ] ✘ satırlar için ekran görüntüsü ve `/IWFND/ERROR_LOG` (ön uç) ya da `/IWBEP/ERROR_LOG` (arka uç) kaydını iletin. (kurulum §9)

---

## 12. Güvenlik hatırlatması

Parola, anahtar, belirteç ve sertifika **depoya, bu belgeye, kurulum.md'ye ve sohbete yazılmaz.** Her gizli bilgi yalnız şu yerde durur:

| Gizli bilgi | Yeri |
| --- | --- |
| Arka uç RFC kimlik bilgileri (ön uç → arka uç) | Ön uçta SM59 |
| OnlyOffice ve Content Server bağlantıları | Arka uçta SM59 (`ZDH_ONLYOFFICE`, CS hedefi) |
| Sertifikalar | STRUST |
| OnlyOffice JWT anahtarı | Document Server `local.json` ve `ZDH_OO_SECRET` → SSF `ZDHOO` zarfıyla `ZDH_SECRET` (SE54 grup `ZDHS`) |
| `zdh_share` ve `zdh_oo` hizmet kullanıcılarının parolası | Yalnız SICF ekranı |
| `ZDH_WF_BATCH` parolası | Yalnız SU01 (kullanıcı verir) |
| Arka plan işi kullanıcısının parolası | SU01 (belgeye yazılmaz) |
| UI dağıtım kullanıcısının parolası | Dağıtım anında araç sorar |
| GitHub erişim belirteci | Yalnız abapGit penceresi, kaydedilmez |

- [ ] `ZDH_OO_SECRET` ekranında varyant kaydetmeyin (kapalıdır). Anahtar değişirse raporu yeniden çalıştırın. (kurulum §13.5)
- [ ] Hizmet kullanıcıları *System* türünde; parolaları düzenli değiştirilir. (kurulum §12.5)
- [ ] Yalnız `/sap/bc/zdh_share/` internete açıktır; `/sap/bc/zdh_oo/` yalnız Document Server ağına. (kurulum §12.5, §13.7)
- [ ] Sertifika bitişleri `ZDH_VERIFY` (B6) ve Depolar ve sunucular kartıyla izlenir. (kurulum §16.1, §19.3)
