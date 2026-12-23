# M8 — E-posta kutusundan içe aktarma, CSV ile toplu içe aktarma, giden yazı şablonları, hukuki kilit — Tasarım

Tarih: 14.12.2026.

Kaynak:
- Kullanıcı kararı 13.12.2026 "Her şey içinde olsun" (`docs/kararlar.md` "Kapsam kararı").
- Prototip özellik haritası (`docs/prototip-envanteri.md` "Feature map"). Dört özellik orada "Birinci aşama" ya da "Prototipte" yazar, ama hiçbirinin ekranı yoktur.

Prototipte bu özelliklere ait bulunanlar:
- Hukuki kilit:
  - belge türü "Hukuki saklama kilidi konabilir (dava, denetim): kilitli belge silinemez ve imha edilmez";
  - rol uygulama izni "Saklama kilidi koyma" (`HOLD`, M7a'da saklanıyor);
  - yetki analizi adım 2 "Belgede hukuki saklama kilidi var mı? (silme ve imha engellenir)";
  - çöp kutusu metni "Saklama süresi dolmamış veya hukuki kilitli belgeler silinemez".
- Giden yazı: evrak ekranındaki "Giden evrak" düğmesinin iletisi "Giden evrak: şablondan yazı oluştur, onaya gönder, numara al". Belge türü `ZEV_OUT` alanları: Evrak no, Alıcı, Konu, İlgi evrak.
- E-posta ve CSV: yalnız özellik haritasındaki adları.

Ekranı olmayan özellikler mevcut ekranlara yerleşir. Yeni menü öğesi açılmaz.

Parola, anahtar ya da sunucu adresi istenmez. E-posta alımı SAP'nin kendi SMTP girişiyle yapılır (SO50); POP/IMAP hesabı ve parolası yoktur.

## 1. Hukuki kilit

**Veri:** `ZDH_DOC` yeni alanlar:

| Alan | Tür | Anlamı |
|---|---|---|
| `HOLD` | bool | kilitli mi |
| `HOLD_REASON` | CHAR 120 | gerekçe |
| `HOLD_BY` | kullanıcı | kilidi koyan |
| `HOLD_AT` | zaman damgası | kilit zamanı |

**Eylemler:** belge üzerinde `placeHold( Reason )` ve `releaseHold( Reason )`. Kural sınıfı `ZCL_DH_HOLD`.

Koşullar:
- Kişinin yönetici olması (`ZDH_APP 02`) ya da rol uygulama izni `APP/HOLD`.
- Belge türünde `HOLD_ALLOWED = 'X'`, yoksa yeni ileti 173.
- Gerekçe zorunlu (ileti 168).
- Kilitli belgeye ikinci kilit ve kilitsiz belgede kaldırma: ileti 174.
- Denetim kaydı `HOLD` / `UNHOLD`, gerekçeyle.

**Uygulama:** kilitli belge
- çöpe atılamaz (`moveToTrash`);
- kalıcı silinemez (`purge`, `requestPurge`; çöp kutusu işinin kendiliğinden silmesi dahil);
- saklama süresi dolunca imha adayına düşmez.

Hepsinde yeni ileti 172 verilir. Yetki analizi adım 2: belgeyle testte eylem `DL` ise ve belge kilitliyse `F` (`HOLD`), değilse `P`. Belgesiz testte `N` kalır.

**Arayüz** (belge detayı):
- Başlık eylemleri **Hukuki kilit koy** (kilitsizken) ve **Kilidi kaldır** (kilitliyken). İkisi de gerekçe penceresi açar. İzin sunucuda denetlenir.
- Başlık çipi **Hukuki kilit**; ipucunda gerekçe, kişi ve tarih.
- Gezgin ve çöp kutusu satırında kilitli belgeye çip `Hukuki kilit`.

## 2. Giden yazı şablonları

**Veri:** `ZDH_LTR_TPL`:

| Alan | Tür |
|---|---|
| `TPL_ID` | RAW16 |
| `NAME` | CHAR 80 |
| `DESCR` | CHAR 255 |
| `FILE_NAME` | CHAR 255 |
| `CONTENT` | RAWSTRING |
| `ACTIVE` | bool |
| `CHANGED_BY`, `CHANGED_AT` | |

İş nesnesi `LetterTemplate` (`ZUI_DH_REG`, yönetilen):
- Okuma herkese açık (şablon gizli bilgi değildir).
- Oluşturma, değiştirme ve silme yalnız yöneticide.

Doğrulama:
- Dosya `.docx` olmalı (ileti 002).
- En çok 2 MB (ileti 003).
- Ad boşsa ileti 168.

**Yer tutucular:** Word belgesinde `{{Ad}}` biçimi:

| Yer tutucu | Değer |
|---|---|
| `{{EvrakNo}}` | kayıtta verilen giden evrak numarası (GDN-…) |
| `{{Tarih}}` | kayıt tarihi, GG.AA.YYYY |
| `{{Alici}}` | alıcı |
| `{{Konu}}` | konu |
| `{{Ilgi}}` | ilgi evrak numarası |
| `{{Birim}}` | birim adı |
| `{{Hazirlayan}}` | kaydeden kişinin adı |

Bilinmeyen yer tutucu olduğu gibi kalır.

**Doldurma istemcide yapılır** (`zdh.lib/LetterFill.js`, `sap/ui/thirdparty/jszip`):
- `word/document.xml`, `word/header*.xml` ve `word/footer*.xml` içinde paragraf paragraf çalışır.
- Word bir yer tutucuyu birden çok parçaya (`w:t`) bölebilir. Yer tutucu içeren paragrafta metin birleştirilir, değiştirilmiş metin ilk parçaya yazılır, öbür parçalar boşalır. Bu paragrafta yalnız ilk parçanın biçimi kalır.
- Değerler XML'e kaçışlanır.

**Akış** (Gelen-giden evrak ekranı, giden formu):
- Formda yeni **Yazı şablonu** seçimi: "Şablonsuz" ya da etkin şablonlar.
- **Kaydet** sırası: taslak → `register` (numara kesinleşir) → şablon doldurulur → `<EvrakNo> <Konu>.docx` evrakın dosyası olarak yüklenir (mevcut ek yükleme yolu).
- İleti: "GDN-… kaydedildi; yazı şablondan oluşturuldu".
- Yazı belge olarak `ZEV_OUT` türünde açılır. Türün akışı (WF06 Giden evrak onayı) otomatikse onaya gider. Belge tarayıcıda düzenlenebilir (OnlyOffice).

Başlıkta yöneticiye **Yazı şablonları** düğmesi bir pencere açar:
- liste (ad, dosya, etkin);
- **Ekle** (ad, açıklama, .docx seç);
- etkin/pasif;
- **Sil**;
- **İndir** (şablon dosyası).

## 3. CSV ile toplu içe aktarma

Belge yükle ekranında **Toplu içe aktar** kartı (barkod kartının altında). Pencere iki dosya alanı sunar: bir CSV ve belge dosyaları (çoklu).

**CSV biçimi:**
- UTF-8, BOM olabilir.
- Ayırıcı `;` ya da `,`; ilk satırdan sezilir.
- Tırnaklı alan ve `""` kaçışı desteklenir.
- İlk satır başlıktır. Başlıklar büyük/küçük harf duyarsızdır:

| Sütun | Anlamı | Zorunlu |
|---|---|---|
| `Dosya` | belge dosyasının adı (seçilen dosyalarla eşleşir) | evet |
| `Tur` | belge türü kodu | evet |
| `Baslik` | başlık; boşsa dosya adı | |
| `Birim` | birim kodu (`ZDH_ORG.CODE`) | |
| `Gizlilik` | 1–4; boşsa türün varsayılanı | |
| diğerleri | indeks alanının teknik adı (`LIFNR`, `WRBTR`, …) | türün tanımına göre |

- Değerler kullanıcı biçimindedir: sayı `1.234,56`, tarih `GG.AA.YYYY`. Gezgindeki çeviri kullanılır.
- Liste değerli alan listede olmalıdır.

**Denetim** (yüklemeden önce, satır başına), hata türleri:
- dosya yok;
- tür bilinmiyor;
- birim bilinmiyor;
- zorunlu alan boş;
- sayı/tarih geçersiz;
- listede olmayan değer;
- türde olmayan sütun.

Türde olmayan sütun uyarıdır; satırı engellemez, değeri yazılmaz.

**Önizleme:** her satır için dosya, tür, başlık ve durum (Hazır / hata metni). Üstte "n satır hazır, m hatalı". En çok 500 satır; fazlası reddedilir.

**İçe aktar:** hazır satırlar sırayla mevcut yükleme akışıyla oluşturulur. Mükerrer belge isabeti satırı atlar, soru sormaz. Bitince "n belge oluşturuldu, m atlandı, k hata" ve satır durumları güncellenir.

İsteğe bağlı **Taslak olarak aktar**: belgeler `D` durumunda açılır, akış başlamaz.

Hedef klasör ekrandaki seçili klasördür (varsa); U izni sunucuda denetlenir.

## 4. E-posta kutusundan içe aktarma

SAP gelen e-postayı SMTP ile alır. SO50'de bir adres kuralı, adrese gelen postayı çıkış sınıfı `ZCL_DH_MAIL_INBOUND`'a (`IF_INBOUND_EXIT_BCS`) verir.

Sınıf postayı belgeye çevirmez, **kuyruğa** yazar. Belgeyi yetkili kullanıcı oluşturur. Gerekçe: çıkış SAPconnect sistem kullanıcısıyla çalışır, belge yetkisi kişiye göredir.

**Veri:**
- `ZDH_MAIL_RULE`:
  - `RULE_ID`;
  - `ADDRESS` CHAR 241, küçük harf;
  - `DOCTYPE`, `ORG_ID`, `FOLDER_ID` (isteğe bağlı);
  - `ACTIVE`.
- `ZDH_MAIL_IN`:
  - `MAIL_ID`, `RULE_ID`, `FROM_ADDR`, `SUBJECT`, `RECEIVED_AT`;
  - `STATUS`: `N` yeni, `I` içe aktarıldı, `X` yok sayıldı;
  - `DONE_BY`, `DONE_AT`, `DOC_IDS` (STRING, virgüllü).
- `ZDH_MAIL_ATT`: `MAIL_ID`, `ATT_NO`, `FILE_NAME`, `MIME`, `FILE_SIZE`, `CONTENT` RAWSTRING.

**Alım kuralları** (`ZCL_DH_MAIL_STORE=>store`, birim testli):
- Alıcı adreslerinden ilk etkin kuralla eşleşen kullanılır. Eşleşme yoksa posta yok sayılır ve entegrasyon günlüğüne yazılır (`MAILIN`, sonuç `W`).
- Her ek bir `ZDH_MAIL_ATT` satırı olur.
- Ek yoksa gövde `<konu>.html` ya da `.txt` olarak tek ek olur.
- Ek, genel dosya kurallarına (`ZCL_DH_FILE_RULES`: biçim ve boyut) uymuyorsa atlanır ve günlüğe yazılır.
- Her alım günlüğe `MAILIN`, sonuç `S`.

**Görünürlük:** kuyruk satırını, kuralın belge türünde ve biriminde `UP` izni olan kişi görür (`ZI_DH_UserScope`). Yönetici hepsini görür.

**Servis:** `ZUI_DH_MAIN`:
- `MailInbox` (salt okunur, DCL'li) ve `MailAttachment` (içerik `Edm.Binary`, yalnız tek satır okumada dolu);
- eylemler `markImported( DocIds )` ve `discard`;
- kural bakımı `MailRule` (yönetici; `zdh.admin` Fiori Elements sayfasında "E-posta kuralları").

**Arayüz** (Belge yükle):
- **E-posta kutusu** kartı: yeni postalar (gönderen, konu, tarih, ek sayısı).
- **Al**:
  - ekleri yükleyiciye dosya olarak ekler;
  - belge türünü, birimi ve klasörü kuraldan seçer;
  - başlığı konu yapar.
- Yükleme bitince posta `markImported` ile kapanır (oluşan belge kimlikleriyle).
- **Yok say** `discard`.

## 5. Kapsam dışı

- Postayı otomatik belgeye çevirme (yetki nedeniyle). Yanlışsa: her posta bir kişinin onayını bekler.
- Şablonun sunucuda doldurulması ve PDF üretimi. Yazı DOCX olarak oluşur, PDF'e çevirmek OnlyOffice ile yapılır.
- CSV'de klasör sütunu. Hedef klasör ekrandan seçilir.
- E-imza (planlı).

## 6. İleti numaraları

| No | Metin |
|---|---|
| 172 | Belge hukuki kilit altında: silinemez ve imha edilemez |
| 173 | &1 belge türünde hukuki kilit konamaz |
| 174 | Belgenin kilit durumu zaten bu |
| 175 | Yalnız yeni e-posta işlenebilir |
