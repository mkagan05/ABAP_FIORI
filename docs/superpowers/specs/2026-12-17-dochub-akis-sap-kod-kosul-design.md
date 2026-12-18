# DocHub akışları: SAP/BAPI adımı, kod adımı, ifade koşulları — tasarım

Tarih: 2026-12-17 · Durum: onay bekliyor

## 1. Amaç ve neden

Akış tasarımcısında çizilen akışlar bugün yalnız insan adımlarını (görev, paralel, inceleme, nihai sürüm)
gerçekten çalıştırıyor. Kullanıcının istediği:

1. **SAP adımı:** SAP'deki bir fonksiyon modülü ya da BAPI seçilip çağrılabilmeli; parametreleri belgeden,
   indekslerden ya da önceki adımların sonuçlarından verilebilmeli.
2. **Koşul:** if / else if / else gibi, birden çok şartı birleştiren ifadeler yazılabilmeli.
3. **Kod adımı:** Akış içinde küçük ama gerçekten çalışan kod rutinleri olmalı.

Bunlar olmadan DocHub akışı SAP süreçlerine (ör. fatura onayından sonra kayıt atma) bağlanamıyor.

## 2. Bugünkü durum (kod)

- `zcl_dh_wf_engine->enter_step`: `sap`, `timer`, `sub` adımları `WHEN OTHERS` dalında `SKIP` günlüğüyle atlanır.
  Tasarımcı (`Designer.controller.js` `SKIPPED_KINDS`) bunları "atlanır" diye işaretler. `sap` ayarları yalnız
  `{op, onError}` (`FlowGraph.js` `SETTINGS.sap`).
- Koşul kenar başınadır: `ZDH_WF_EDGE` `C_FIELD/C_OP/C_LOW/C_HIGH`, `zcl_dh_wf_cond=>eval` tek karşılaştırma.
  Alanlar: DOCTYPE, SECTOR, UNIT, DECISION, CHANGES ve indeks alanları. `gateway` adımı kenarları sırayla dener.
- Akış örneği (`ZDH_WF_INST`) değişken taşımaz.
- Motor RAP kayıt aşamasında çalışır, COMMIT yapmaz (`zcl_dh_wf_engine` başlık yorumu). `ZDH_WF_JOB` saatlik SLA işidir.

## 3. Kararlar (kullanıcının)

- **Kod rutinlerini ABAP geliştiriciler yazar.** Tarayıcıdan serbest ABAP yazılıp çalıştırılmaz. Kod, taşınan
  ve incelenen bir sınıfta durur; tasarımcı sınıfı seçer ve parametrelerini bağlar.
- **Yaklaşım A (arka plan kuyruğu):** SAP ve kod adımları RAP kayıt aşamasında değil, kuyruktan kendi LUW'unda
  çalışır; COMMIT yapabilir, kayıt atan BAPI'ler çağrılabilir.

## 4. Hedefler, hedef olmayanlar, kaçınılacaklar

Hedefler
- Akış değişkenleri: akış sürümünde tanımlanır, her örnekte değer taşır.
- SAP adımı: izin listesindeki FM/BAPI; arayüz SAP'den okunur; giriş eşleme, çıkış eşleme, RETURN değerlendirmesi.
- Kod adımı: `ZIF_DH_WF_ACTION` uygulayan sınıf; parametreleri sınıf kendisi bildirir.
- İfade dili: koşullar ve atama adımı için güvenli yorumlayıcı (ABAP üretmez).
- Koşul adımı: sıralı kollar (if / else if) ve varsayılan kol (else).
- İzleme: sistem adımının durumu, hata metni, yönetici için "Yeniden dene" ve "Atla".

Hedef olmayanlar (bu iş)
- `timer` ve `sub` adımları (ayrı iş).
- RFC ile başka sisteme çağrı (yalnız yerel sistem; hedef sistem alanı ileride).
- BRF+ entegrasyonu.

Kaçınılacaklar
- Çalışma anında ABAP kodu üretmek (`GENERATE SUBROUTINE POOL`, `INSERT REPORT`) — kesinlikle yok.
- İzin listesinde olmayan bir FM'in herhangi bir yoldan çağrılabilmesi.
- RAP kayıt aşamasında COMMIT ya da güncelleme görevi tetiklemek.
- Mevcut akışların (basit kenar koşulu) davranışının değişmesi.

## 5. Yaklaşımlar (değerlendirilen)

| | Yaklaşım | Artı | Eksi | Karar |
|---|---|---|---|---|
| A | Arka plan kuyruğu (ayrı LUW) | Her BAPI; COMMIT; yeniden deneme | Birkaç sn–1 dk gecikme; sistem kullanıcısı yetkisi | **Seçildi** |
| B | Anında, yalnız okuma | Basit, anlık | Kayıt atan BAPI yok | Elendi |
| C | Dış akış aracı (SAP Build PA) | Hazır araç | DocHub tasarımcısını gereksiz kılar | Elendi |

İfade dili için: kendi yorumlayıcımız (seçildi) / BRF+ (iş kullanıcısı için ağır arayüz, ayrı araç; elendi).

## 6. Tasarım

### 6.1 Akış değişkenleri
- Tanım: akış sürümüne bağlı yeni tablo `ZDH_WF_VARDEF` (FLOW_ID, VER, NAME, TYPE: `S` metin / `N` sayı /
  `D` tarih / `B` evet-hayır, INIT değer, açıklama). Yayınla birlikte sürümlenir (adımlar/kenarlar gibi).
- Değer: `ZDH_WF_VAR` (INST_ID, NAME, VALUE string). Örnek başlarken INIT ile doldurulur.
- Ad kuralı: `^[A-Z][A-Z0-9_]{0,29}$`; ayrılmış adlar (DOC, IDX, TRUE, FALSE, NULL, AND, OR, NOT) yasak.
- Tasarımcı: "Değişkenler" sekmesi (ekle/sil/tip/başlangıç değeri).

### 6.2 İfade dili (`zcl_dh_wf_expr`)
- Değerler: sayı (`1000`, `12.5`), metin (`'7350'`), `TRUE/FALSE`, değişken adı (`TUTAR`),
  belge alanı (`DOC.DOCTYPE`, `DOC.SECTOR`, `DOC.UNIT`, `DOC.DECISION`, `DOC.TITLE`, `DOC.BOTYPE`, `DOC.BOKEY`),
  indeks alanı (`IDX.BUKRS`).
- İşleçler: `+ - * /`, `&` (metin birleştirme), `= <> < <= > >=`, `AND OR NOT`, parantez.
- Fonksiyonlar (ilk set): `UPPER LOWER TRIM LEN SUBSTR(s,start,len) CONTAINS(s,t) STARTS(s,t) TODAY() NOW()
  ADDDAYS(d,n) NUM(s) STR(x) ISEMPTY(x) IF(c,a,b) ROUND(x,n)`.
- Karşılaştırma kuralı mevcutla aynı: iki taraf sayıya dönüşürse sayısal, değilse büyük/küçük harf duyarsız metin.
- Hata: sözdizimi hatası tasarımda (doğrulama) yakalanır; çalışma anındaki hata (sıfıra bölme, bilinmeyen değişken)
  adımı hataya düşürür.
- Sınırlar: ifade ≤ 1000 karakter, iç içe derinlik ≤ 20. Döngü yok.
- Uygulama: elle yazılmış ayrıştırıcı (token → AST → değerlendirme); AST tasarım kaydında önbelleğe alınmaz
  (her değerlendirmede ayrıştırılır; ifadeler kısa).

### 6.3 Koşul (if / else if / else)
- Kenar tablosuna `C_EXPR` (string) eklenir. Doluysa ifade değerlendirilir; boşsa mevcut `C_FIELD/...` kuralı.
- Çıkan kenarlar `SEQ` sırasıyla denenir, ilk doğru olan seçilir (bugünkü gateway davranışı). Koşulsuz kenar
  "else"dir; tasarımcı onu "Değilse" olarak gösterir ve en sona koyar. Doğrulama: en fazla bir koşulsuz kenar.
- Tasarımcı: kenar özelliklerinde "Basit koşul / İfade" seçimi; ifade alanında değişken/alan/fonksiyon listesi
  ve "Dene" (simülasyondaki örnek değerlerle değerlendirir).

### 6.4 Atama adımı (`assign`, yeni tür)
- İş kullanıcısının tarayıcıda yazdığı hesaplar: satır başına `DEGISKEN = ifade`.
- Motor içinde, aynı LUW'da, hemen çalışır (veritabanına yalnız `ZDH_WF_VAR` yazar; COMMIT gerekmez).

### 6.5 SAP adımı (`sap`)
- **İzin listesi** `ZDH_WF_FUNC` (FUNCNAME, AKTİF, açıklama, değiştiren/tarih). Yönetim ekranı: "Akış fonksiyonları"
  (Sistem menüsü). Yalnız `ZDH_ADMIN` bakar. Yalnız bu listedekiler tasarımcıda seçilebilir ve çalıştırılabilir;
  motor çalışma anında da listeyi yeniden denetler.
- **Arayüz okuma:** `RPY_FUNCTIONMODULE_READ_NEW` (ya da `FUNCTION_IMPORT_INTERFACE`) ile IMPORTING/EXPORTING/
  CHANGING/TABLES parametreleri; yapı bileşenleri DDIC'ten (`DDIF_FIELDINFO_GET`).
- **Giriş eşleme** (adım ayarı JSON): `in: [{param, field?, row?, expr}]`
  - basit parametre: `{param:'COMPANYCODE', expr:'IDX.BUKRS'}`
  - yapı bileşeni: `{param:'DOCUMENTHEADER', field:'COMP_CODE', expr:'IDX.BUKRS'}`
  - tablo satırı: `{param:'ACCOUNTGL', row:1, field:'GL_ACCOUNT', expr:"'0000400000'"}` (satır numarası sabit)
- **Çıkış eşleme:** `out: [{param, field?, row?, var}]` — basit/yapı/tablo satırı → değişken. Ek: `{param, count:true, var}`
  tablo satır sayısı.
- **RETURN değerlendirme:** `RETURN` (BAPIRET2 tekil ya da tablo) varsa TYPE `E`/`A` satırı adımı hataya düşürür;
  mesajlar günlüğe yazılır. İsteğe bağlı `returnVar`: ilk hata/uyarı metni değişkene.
- **COMMIT:** adım ayarı `commit: auto|none`. `auto`: başarıda `BAPI_TRANSACTION_COMMIT` (WAIT='X'), hatada
  `BAPI_TRANSACTION_ROLLBACK`.
- Dinamik çağrı: `CALL FUNCTION lv_name PARAMETER-TABLE lt_ptab EXCEPTION-TABLE lt_etab`; tipler arayüzden
  `CREATE DATA ... TYPE (typename)` ile. Klasik istisna → adım hatası (istisna adı günlükte).
- Yetki: çağrıdan önce `AUTHORITY-CHECK OBJECT 'S_DEVELOP'` değil; FM'in kendi yetki denetimleri arka plan
  kullanıcısıyla çalışır. Ek olarak, tasarımda SAP adımı ekleyebilmek DocHub'da akış tasarım yetkisi ister (mevcut).

### 6.6 Kod adımı (`code`, yeni tür)
- Arayüz `ZIF_DH_WF_ACTION`:
  - `params( ) RETURNING tt_param` — ad, yön (I/O), tip (S/N/D/B), zorunlu, açıklama. Tasarımcı bununla eşleme listesi gösterir.
  - `execute( io_ctx TYPE REF TO zif_dh_wf_ctx ) RAISING zcx_dh` — `io_ctx->get( 'TUTAR' )`, `io_ctx->set( 'SONUC', ... )`,
    `io_ctx->doc( )` (belge başlığı), `io_ctx->index( )`, `io_ctx->log( metin )`.
- Kayıt: `ZDH_WF_ACTION` izin listesi (CLASSNAME, aktif, açıklama); yalnız arayüzü uygulayan sınıflar eklenebilir
  (`cl_abap_classdescr` ile denetlenir). Yönetim ekranı SAP adımı ile aynı sayfada iki sekme.
- Ayar JSON: `{class, in:[{param, expr}], out:[{param, var}], commit:auto|none}`.
- Örnek sınıf teslim edilir: `ZCL_DH_WF_ACT_SAMPLE` (iki sayıyı toplar, sonucu yazar) — geliştiriciye kalıp.

### 6.7 Kuyruk ve çalıştırma (Yaklaşım A)
- `ZDH_WF_QUEUE` (QUEUE_ID, INST_ID, STEP_ID, KIND, STATUS `W` bekliyor / `R` çalışıyor / `D` bitti / `E` hata,
  ATTEMPTS, NEXT_AT, LAST_ERROR, CREATED_AT, FINISHED_AT).
- Motor `sap`/`code` adımına girince: kuyruğa `W` satırı yazar, adımı "sistem çalışıyor" olarak günlüğe yazar,
  ilerlemez (örnek `R` durumunda kalır, açık görev yoktur).
- İşleyici `ZCL_DH_WF_RUNNER` + rapor `ZDH_WF_RUN` (SM36, her dakika). Bir çalıştırmada ≤ 50 satır; her satır
  `ENQUEUE` ile kilitlenir (aynı örnek iki kez işlenmez), kendi LUW'u: çağrı → çıkışlar `ZDH_WF_VAR` → motor
  `resume_system_step( inst, step, ok )` → COMMIT. Hata: ROLLBACK, sonra ayrı küçük LUW'da kuyruk satırı `E`
  ya da yeniden deneme.
- Yeniden deneme: adım ayarı `retry` (0–5, varsayılan 0) ve bekleme (dakika, varsayılan 5). Tükenince `onError`:
  `stop` → örnek `X` (hata) ile biter; `branch` → "Hata" etiketli kenara gider (kenar `ERR` işareti; yoksa doğrulama
  hatası); `wait` → yönetici kararını bekler (izlemede "Yeniden dene / Atla").
- Çalışma kullanıcısı: işi çalıştıran sistem kullanıcısı (ör. `ZDH_WF_BATCH`, BAPI yetkileri Basis'ten). Günlükte
  "kim adına" alanı örneği başlatan kişi olarak tutulur.
- Hızlandırma (bu işte isteğe bağlı): bgPF (`cl_bgmc_process_factory`) sistemde varsa motor kuyruk satırından
  sonra işleyiciyi hemen tetikler; yoksa dakikalık iş yeter.

### 6.8 Tasarımcı arayüzü
- Palet: `SAP fonksiyonu`, `Kod (ABAP sınıfı)`, `Atama`, `Koşul` (gateway) — "atlanır" uyarısı sap için kalkar.
- SAP adımı paneli: FM seçimi (izin listesi, arama) → parametre ağacı (giriş/çıkış; yapı ve tablo bileşenleri),
  her satırda ifade ya da değişken; COMMIT, yeniden deneme, hata davranışı.
- Kod adımı paneli: sınıf seçimi → `params()` listesi → eşleme.
- Doğrulama (`zcl_dh_wf_validate` genişler): ifade sözdizimi, bilinmeyen değişken/alan, zorunlu parametre eşlenmemiş,
  izin listesinde olmayan FM/sınıf, `branch` için hata kenarı yok, birden çok koşulsuz kenar.
- Simülasyon: sistem adımları çağrılmaz; çıkış değişkenleri simülasyon panelinde elle girilir.

### 6.9 İzleme
- Akış izleme / akış geçmişi: sistem adımı satırı (Bekliyor / Çalışıyor / Bitti / Hata + hata metni, deneme sayısı),
  değişkenlerin son değerleri (yönetici görünümü).
- Eylemler (yönetici ya da akış sahibi): `retrySystemStep`, `skipSystemStep` (RAP eylemleri, örnek üzerinde).

## 7. Kısıtlar
- S/4HANA 2022 FPS00, SAP_BASIS 7.57; UI5 1.108; mevcut kod kuralları (abaplint, ayrılmış adlar, i18n 4 dil,
  check-* betikleri).
- Yeni tablolar DocHub adlandırmasıyla, `ZDOCHUB` paketi; yetki DCL'leri mevcut kalıpla.
- Gizli bilgi (şifre, anahtar) ne değişkende ne günlükte tutulmaz; BAPI parametreleri günlüğe yazılmaz,
  yalnız RETURN mesajları ve hata metni.

## 8. Builder'a bırakılanlar
- İfade ayrıştırıcısının iç yapısı, hata mesajlarının metinleri (i18n), fonksiyon setinin uygulanması.
- Arayüz okuma için kullanılacak standart FM (RPY_… / FUNCTION_IMPORT_INTERFACE).
- Tasarımcı panellerinin yerleşimi (mevcut özellik paneli kalıbıyla).
- bgPF tetiklemesinin bu işte yapılıp yapılmayacağı (yoksa dakikalık iş).

## 9. Gözden geçirme sonrası kararlar (yazarın kararı, kullanıcı itiraz edebilir)
- **Eski `sap` adımları:** ayarında `func` olmayan `sap` adımı bugünkü gibi atlanır (SKIP günlüğü); yayındaki akışların
  davranışı değişmez. Eski `op` (inv/fi/st/z) ön ayarları arayüzden kalkar; eski `onError` `r` → `retry:3, onError:wait`,
  `s` → `onError:stop` olarak okunur (veri göçü yok, okurken eşlenir).
- **İade ile yeniden girilen sistem adımı:** varsayılan olarak bu örnekte daha önce `D` ile bitmiş adım yeniden
  çalıştırılmaz, atlanır (günlükte "önceki turda çalıştı"); adım ayarı `rerun: true` ise her turda yeniden çalışır.
  Kuyruk satırı ROUND taşır. Değişkenler turlar arasında değerini korur (INIT'e dönmez).
- **Atla:** normal (hata olmayan) kenardan devam eder; çıkış değişkenleri değişmez; açıklama zorunlu, günlüğe yazılır.
  **Yeniden dene:** ATTEMPTS sıfırlanır, satır hemen `W` olur.
- **İfade kenarları:** `C_EXPR` koşul değerlendirilen her yerde geçerlidir (karar dalları, iade kenarları, genel dallanma,
  koşul adımı); `zcl_dh_wf_cond=>eval` ifadeyi önceler.

## 10. Yayın yetkisi (kullanıcının kararı)
- `sap` ya da `code` adımı içeren bir akış sürümünü **yalnız ZDH_ADMIN** yayına alabilir. Tasarımcılar bu adımları
  ekleyip taslak olarak kaydedebilir ve simüle edebilir; `publish` eylemi bu adımlardan biri varsa ZDH_ADMIN
  denetler, değilse mesajla reddeder. Tasarımcıda "Yayınla" düğmesi bu durumda yönetici olmayana pasif ve açıklamalı.
- İzin listeleri (`ZDH_WF_FUNC`, `ZDH_WF_ACTION`) yalnız ZDH_ADMIN tarafından bakılır (6.5/6.6 ile aynı).
- Atama ve ifadeli koşul içeren akışlar bu kısıtın dışındadır (SAP'ye yazmazlar).
