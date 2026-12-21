# Akış: SAP/kod adımını deneme ve simülasyonda gerçek sonuç

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Tasarımcıda SAP ve kod adımının gerçek sonucunu (çıktı parametreleri, RETURN iletileri, değişkenler) görmek: SAP adımı panelinde "Dene" ve simülasyonda "SAP ve kod adımlarını gerçekten çağır" seçeneği. Çağrı her zaman geri alınır.

**Architecture:** Salt okunur özel varlık `ZC_DH_WfTry` (sorgu `ZCL_DH_WF_TRY_Q`). Sorgu, yayın öncesi kaydedilmiş taslaktaki (Flow + Ver + Step) adımın ayarını okur, uzaktan çağrılabilen `Z_DH_WF_TRY` fonksiyonunu `DESTINATION 'NONE'` ile ayrı oturumda çağırır. O fonksiyon adımı mevcut `zcl_dh_wf_fcall` / kod adımı yolu ile çalıştırır, sonucu toplar ve her durumda `ROLLBACK WORK` yapar. UI sonucu bir pencerede ve simülasyon adımlarında gösterir.

**Spec:** Kullanıcı isteği 2026-12-21: "ekranda simüle ederken sonucu görelim"; onaylanan tasarım (sohbet): yalnız ZDH_ADMIN, yalnız izin listesi, ayrı oturum, her zaman ROLLBACK, kendi içinde COMMIT eden fonksiyonlar için uyarı.

## Global Constraints

- Önekler `ZDH_`/`ZCL_DH_`/`Z_DH_`/`ZC_DH_`. Üretilen nesneler `tools/spec/t18_wf.py` + `python3 tools/abapgit_gen.py`; elle yazılanlar `abap/src/wf/`. Fonksiyon grubu abapGit FUGR biçiminde elle yazılır (grup `ZDH_WF_TRY`, fonksiyon `Z_DH_WF_TRY`, uzaktan çağrılabilir), paket ZDOCHUB/wf klasörü.
- Çalışma zamanında ABAP üretilmez. Yalnız izin listesinde etkin fonksiyon/sınıf çalışır (mevcut 184/185 denetimleri).
- Yalnız ZDH_ADMIN (`zcl_dh_auth=>get( )->is_admin( )`); değilse boş sonuç + tek satır hata (Kind `E`, ileti 188 metni ya da yeni ileti).
- COMMIT yasağı genişletmesi (karar): `ROLLBACK WORK` ayrıca yalnız `Z_DH_WF_TRY` içinde (ayrı RFC oturumu). `Z_DH_WF_TRY` hiç COMMIT etmez; `BAPI_TRANSACTION_COMMIT` çağrılmaz (commit ayarı yok sayılır).
- Değişkenler veritabanına yazılmaz (mevcut: `zcl_dh_wf_vars` örnek kimliği boşsa DB'ye yazmaz). Log yazılmaz (ZDH_WF_LOG'a deneme kaydı yok).
- Parametre değerleri yalnız istek yapan yöneticiye döner; hiçbir yere kaydedilmez.
- Sonuç satırları: `Kind` (`O` çıktı parametresi, `V` değişkenin sonraki değeri, `R` RETURN iletisi, `E` hata, `S` özet), `Name`, `Value`, `MsgType`, `Seq`.
- Filtre: `Flow`, `Ver`, `Step` (tek EQ), isteğe bağlı `Vars` (JSON `{"AD":"değer",...}`, en çok 1333 karakter): değişkenlerin başlangıç değerleri (verilmeyenler VARDEF başlangıcı).
- Dil: dört dil tr/en/ru/uz; zdh.main için `ui/scripts/main-i18n-keys.mjs` + `node ui/scripts/main-i18n.mjs`. Mock (`ui/scripts/wf-mock.mjs` üreteci + `localService`) WfTry için örnek sonuç döner.
- Doğrulama: kökte `npm run -s lint:abap` 0 bulgu ve tüm denetimler tamam; `cd ui/zdh.main && npm test` ve `npx ui5lint` temiz. ABAP Unit SAP'de koşar.
- Commit eki: `Co-Authored-By` + `Claude-Session` (oturum kuralı).

## Review Focus

1. Yönetici olmayan kullanıcı OData'dan doğrudan `WfTry` okur: sonuç yalnız hata satırı, fonksiyon çağrılmaz.
2. Fonksiyon RETURN'de E döner ya da klasik istisna atar: pencere hatayı gösterir, ROLLBACK yapılır, istek 500 vermez.
3. RFC çağrısı `SYSTEM_FAILURE`/`COMMUNICATION_FAILURE` (kısa döküm dahil): sorgu düşmez, `E` satırı mesajla döner.
4. Kaydedilmemiş taslak: UI "önce kaydedin" der ya da kaydedip dener; eski ayarla deneme yapılmaz.
5. Simülasyonda gerçek çağrı: sonraki koşullar dönen değişken değerleriyle değerlendirilir; çağrı hata verirse simülasyon adımın hata davranışına (stop/branch/wait) göre ilerler ve bunu gösterir.

---

### Task 1: Arka uç deneme yolu ve UI

**Files:**
- Create: `abap/src/wf/zdh_wf_try.fugr.*` (abapGit FUGR: grup XML, TOP include, `Z_DH_WF_TRY` kaynağı ve arayüz XML'i; RFC etkin). Arayüz: IMPORTING `IV_FLOW`, `IV_VER`, `IV_STEP` (tipler mevcut alan tipleri), `IV_VARS TYPE STRING`; EXPORTING `EV_RESULT TYPE STRING` (JSON: satırlar dizisi). Gövde: grafiği oku → adımı bul (sap ya da code) → değişken ortamı (`zcl_dh_wf_vars` örneksiz) + `IV_VARS` → sap: `zcl_dh_wf_fcall=>call` (commit yok sayılır) ve çıktı parametre değerlerini topla; code: runner'daki kod adımı yolunu paylaşılan bir yöntemden çağır (yinelenen mantık yazma; gerekirse runner'ın `lcl_exec` mantığını genel bir yardımcıya taşı) → `ROLLBACK WORK` → JSON.
- Create: `ZC_DH_WfTry` özel varlık + `ZCL_DH_WF_TRY_Q` (spec'te `t18_wf.py`, WF_EXPOSE'a ekle), testli.
- Modify: `zcl_dh_wf_fcall` çıktı parametre değerlerini sonuçta döndürecek şekilde (ör. `ty_result-outputs` param/değer) — mevcut davranış değişmez.
- UI `ui/zdh.main`: SAP/kod adımı paneline **Dene** düğmesi (yalnız yönetici; taslak kirliyse önce kaydetme önerisi) → pencere: değişken başlangıç değerleri girişi, Çalıştır, sonuç tablosu (Çıktılar / RETURN / Değişkenler / Hata), "Çağrı geri alındı; kendi içinde COMMIT eden fonksiyonların değişiklikleri kalır" uyarısı. Simülasyon penceresine yönetici için "SAP ve kod adımlarını gerçekten çağır (geri alınır)" onay kutusu; işaretliyse `FlowGraph.simulate` sistem adımında WfTry sonucunu bekler (simülasyonu async yap, mevcut testleri koru), dönen değişkenleri sonraki koşullarda kullanır, sonuç tablosunda adım başına özet gösterir.
- Docs: `docs/kurulum.md` §11.5.1'e "Dene" notu (RFC hedefi NONE yerleşiktir, SM59 gerekmez; yöneticinin fonksiyonun kendi yetkileri gerekir).
- Tests: `ltcl` sorgu (yönetici değil → E; filtre ayrıştırma; JSON dönüşümü), fcall çıktı toplama testi; UI QUnit (simulate async + gerçek çağrı yolu mock'la), OPA: Dene penceresi sonuç gösterir.

- [ ] Testleri yaz, kırmızıyı gör (UI), uygula, `lint:abap`, `npm test`, `ui5lint` temiz.
- [ ] Commit (açık yollar, pycache yok).
