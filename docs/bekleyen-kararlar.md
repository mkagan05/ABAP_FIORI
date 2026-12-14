# Karar bekleyen konular (proje geneli)

Tarih: 2026-12-10 · Durum: M1–M6 bitti, M7 sürüyor. Her satırda önerim var; "Önerim"e itirazınız yoksa öyle ilerlerim.
Ayrıntılı gerekçeler `docs/kararlar.md`'de, kurulum adımları `docs/kurulum.md`'de.

## A. Sizden gelmesi gereken bilgi ya da karar (kurulumu engeller)

| # | Konu | Neden önemli | Önerim |
|---|---|---|---|
| A1 | **Content Server adresi ve OAC0 depo kimlikleri** | Dosyalar nereye yazılacak; şimdilik her şey parametrik (`ZDH_REPO`, `ZDH_CONFIG`). | Kurulumda OAC0'daki gerçek kimlikleri `ZDH_REPO`'ya girin; kodda değişiklik gerekmez. Bilgi gelene dek bekleyebiliriz. |
| A2 | **OnlyOffice Document Server** adresi ve ağ erişimi (SAP ↔ OnlyOffice iki yönlü) | Tarayıcıda Office düzenleme bu olmadan çalışmaz. | Kurum içi sunucuya OnlyOffice kurulsun; JWT anahtarı yalnız `ZDH_OO_SECRET` programıyla girilsin (depoda yok, sizden istenmez). |
| A3 | **Dış paylaşım için internete açılma** (`/sap/bc/zdh_share`, Web Dispatcher) | Güvenlik kararı: SAP'nin bir yolu dışarı açılır. | Yalnız bu yolu Web Dispatcher'da açın; açılmazsa dış bağlantılar kapalı kalır, iç paylaşım çalışır. Güvenlik ekibinizin onayı gerekli. |
| A4 | **SAP İK organizasyonu (PA/OM) kullanılıyor mu?** | Organizasyon gece eşitlensin mi, yoksa elle mi yönetilsin. | OM kullanılmıyorsa elle bakım (hazır). Kullanılıyorsa `ZDH_ORG_SYNC` işini M7'den sonra eşleme kurallarıyla bağlarım. |
| A5 | **Giden evrak onayı (WF06) otomatik mi başlasın?** | Şimdi elle başlatılıyor; akış başlatılmazsa giden yazı onaysız gönderilebilir. | Kurumda giden yazı her zaman onaydan geçmeli ise türün başlatmasını "otomatik" yapın (yalnız ayar). Önerim: otomatik. |
| A6 | **E-imza sağlayıcısı** (E-IMZO / Türkiye e-imza / mobil imza) | Ekranlarda "Planlandı" olarak duruyor. | Sağlayıcı seçilene dek planlı kalsın; seçilince ayrı aşama. |
| A7 | **OCR / otomatik indeksleme sağlayıcısı** | "Planlandı". | Aynı: ayrı aşama. |
| A8 | **Barkod etiket yazıcısı** modeli | Etiket tarayıcıdan basılıyor; sürücü kurulumda seçilir. | Mevcut yazıcınızın sürücüsü yeterli; özel bir model gerekmez. |
| A9 | **Dış paylaşım e-postasının dili** | Şimdi paylaşanın dilinde gidiyor. | Paylaşım penceresine "alıcı dili" alanı ekleyelim (küçük iş, M7 sonunda). |

## B. Sistemde doğrulanması gerekenler (geliştirme ortamında denenemedi)

| # | Konu | Risk | Önerim |
|---|---|---|---|
| B1 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** **ABAP Unit testleri** (tüm sınıflar) | Burada SAP sistemi yok; testler abaplint ve kod izlemeyle doğrulandı. | Kurulumdaki her bölümün "ABAP Unit" adımını çalıştırın; kırmızı olanı bana iletin. |
| B2 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** Yalnız eylem içeren isteklerde **ek kaydetme (`save_modified`)** çağrılıyor mu (M5, M6) | Çağrılmazsa eylemler (havale, yürürlüğe alma, onay) etkisiz kalır. | Kurulum 14.7 ve 15.7 kontrol adımları bunu yakalar; olumsuzsa her eyleme `ChangedAt` güncellemesi eklerim (hazır çözüm). |
| B3 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** İlişki koşulunda `$session.user` (M6 `CanEdit`/`CanDecide`) | Etkinleştirmede reddedilebilir. | Reddedilirse yol süzgecine geçerim (kararlar M6). |
| B4 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** `bintohex` ve `UNION` içinde kullanımı (M6 dağıtım adları) | Etkinleştirme hatası. | Hata verirse ABAP tarafında ad çözümüne geçerim. |
| B5 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** Gerçek `$metadata` ile sahte servis karşılaştırması (kontrol noktası C) | Alan adı/tip farkı ekranda boş sütun. | İlk kurulumda servis metadata'sını bana verin, farkları kapatırım. |
| B6 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** Sertifika bitiş tarihi (STRUST), başarısız giriş sayısı (SM20), Content Server disk doluluğu | Okunamazsa "—" gösterilir. | Kabul; okunamazsa elle girilen tarih (`ZDH_SERVER`). |
| B7 | **Doğrulama paketi hazır (ZDH_VERIFY, kurulum §16).** **M7a yeni yetki modeli**: "Tümü" kapsamı `ZI_DH_OrgAll` eşitlik birleşimi, geçerlilik `$session.system_date` | Etkinleştirmede CDS kısıtı. | Kurulumdaki yetki kontrol adımıyla doğrulanır. |

## C. Benim verdiğim ve sizin onayınızı bekleyen iş kuralı kararları

| # | Karar | Yanlışsa | Önerim |
|---|---|---|---|
| C1 | **Onaylandı (2026-12-10).** Prototipin 9 eylemi için 4 yeni yetki kodu: **İndir, Yazdır, Akış başlat, İmzala**. İndirme ve akış başlatma artık ayrı izin ister; kurulum tohumu her "Görüntüle" iznine İndir ve Yazdır'ı da ekler. | Tohum çalıştırılmazsa eski roller indiremez. | Onaylayın (prototiple birebir). |
| C2 | **Onaylandı (2026-12-10).** Rolün paylaşım / evrak / uygulama izni **hiç tanımlı değilse eski davranış** sürer (geriye uyum). | Rol tanımlanmadıkça kısıtlama işlemez. | Onaylayın; kurulum tohumu prototipteki varsayılanları yazar. |
| C3 | Rol izinlerindeki **"Gizli evrakı görür" ve "Tüm birimlerin evrakını görür"** yalnız gösteriliyor, zorlanmıyor (M5 görünürlük kuralı kalıyor). | Bu iki işaret beklenen etkiyi yapmaz. | **Yapıldı** (`ZI_DH_UserRegApp`; REG satırı olan kişide gizli 2+ için G, A kapsam dışı birimleri açar; satırı yoksa M5 kuralı; eylemde de G — kararlar "C3 zorlaması"). |
| C4 | **M7d'de uygulandı (2026-12-14).** **Kabinet izinleri (V/C/U/A/X)** rol ekranında saklanıyor ve uygulanıyor: V ağaç görünürlüğü, C alt klasör, U belge ekleme (166), A klasör yetkisi, X boş klasör silme. | Kurulumdan önce izin verilmemiş kabinetler yönetici dışındakilere görünmez (kurulum §21.2). | — |
| C5 | Geri çekilen kontrollü dokümanın açık talepleri **bildirimsiz reddediliyor**. | Talep sahibi reddi yalnız ekranda görür. | **Yapıldı** (talep sahibine `cr_reject` ile aynı bildirim ve e-posta). |
| C6 | Eski revizyonun bekleyen okuma onayları **siliniyor** (ayrı "geçersiz" durumu yok). | Kimin eski revizyonu hiç okumadığı geçmişte görünmez. | Denetim (ISO) için gerekiyorsa "geçersiz" durumu ekleyelim; yoksa böyle kalsın. |
| C7 | **Onaylandı (2026-12-10).** Okuma onayı rozeti **Kalite paneli** menüsünde (prototip öyle). | — | Onaylayın. |
| C8 | **Onaylandı (2026-12-10).** Parolasız e-posta paylaşımı belli gizlilik üstünde **tek kullanımlık kod** ister. | Alıcıya bir adım fazla. | Onaylayın (güvenlik). |
| C9 | Filigran / "yalnız görüntüle" dış paylaşımda dosyayı tam korumuyor (sunucu tarafı PDF filigranı yok). | Alıcı görüntülenen PDF'i kaydedebilir. | **Yapıldı** (klasik xref'li PDF sunucuda damgalanır, `ZCL_DH_PDF_STAMP`; xref akışlı/şifreli PDF damgalanmaz, günlüğe yazılır, `SHARE_WM_STRICT = X` ile hiç verilmez; damga artımlı güncelleme olduğundan araçla kaldırılabilir — `kararlar.md` “C9 sunucu filigranı”). |
| C10 | **ETag yok** (evrak taslakları, kalite dokümanları): eşzamanlı düzenlemede son yazan kazanır. | Nadir veri ezilmesi. | **Yapıldı** (evrak ve kalite dokümanı `etag master ChangedAt`; ekran okunan ETag'i If-Match ile gönderir. Kalan: belge projeksiyonunda `use etag`). |
| C11 | **Onaylandı (2026-12-10).** Kayıt aşamasında beklenmeyen veri tutarsızlığında **kısa döküm** (RAP kaydı başarısız olamaz). | Kullanıcı anlaşılır ileti yerine genel hata görür. | Kabul (kurallar etkileşimde denetleniyor, nadir). |

## D. Ertelenen küçük konular (toplu öneri)

Önerim: M7 bittikten sonra hepsini tek bir "temizlik" aşamasında, önem sırasıyla kapatmak (yaklaşık 1 aşama). Liste:

- **Çekirdek (ilk final inceleme):** okuma görünürlüğü olmayan örnek yetkisi; yineleme denetiminin varlık sızdırması; ACTVT 16 denetlenmiyor; aramada sıralama parametresi; zorunlu indeks değeri sonradan silinebiliyor; eylemlerde `If-Match: *`; bekleyen depolama için yeniden işleme işi yok; üreticinin değiştirdiği `__pycache__` dosyaları depoda.
- **M1 raporlar:** ay sonu KPI görüntüsü son ~22 saati kaçırır; yönetici raporları bazı süzgeçleri yok sayar; abonelik e-postası biçimi ve denetimleri; geçersiz ay girişi tüm geçmişi okur; Excel iptali.
- **M4:** inceleme ekranında yazar renk lejantı, sürüm çipi ve tur bilgisi yok.
- **M5 evrak:** numara ve belge kimliğinde veritabanı benzersiz dizini yok; aynı anda ay klasörü yinelenebilir; silinen taslağın belgeleri yetim kalır; "Kabinete dosyala" klasör yetkisi denetlemiyor; "Cevap yaz" yinelenebilir; ASCII dışı numarada barkod hatası; açılır pencere engelleyicisi; gece yarısı tarih kayması.
- **M6 kalite:** "Hatırlatma gönder" yetkisiz kişiye de görünür; dağıtım satırı onay sorulmadan silinir; eylem sonucu kayıt öncesi değer; eylem yetkisinde gizlilik seviyesi bakılmıyor; yürürlük tarihi sınırsız; taslak silinince talepler yetim; `qcr?new=1` yenilemede pencere açar; çubuk grafikte sıralama.
- **M3 raporu:** M3 kararlarının ayrı raporu size iletilmedi — bu belge ve `kararlar.md` M3 bölümü onun yerine geçer.
