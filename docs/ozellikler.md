# DocHub — Özellik listesi ve durumu

Güncelleme: 14.12.2026 (M7d). Kaynak: prototipteki "Özellik haritası" (`ui/prototype/screens3.js`), tasarım belgeleri (`docs/superpowers/specs/`), kararlar (`docs/kararlar.md`).

**Durum işaretleri**

| İşaret | Anlamı |
|---|---|
| ✅ | Yapıldı (hangi aşamada). Kod ve testler depoda; sisteme kurulum en sonda yapılacak. |
| 🔜 | Sırada: M8 (13.12.2026 kararıyla kapsama alınan dört özellik) |
| ⏳ | Kod hazır, sistemden bilgi ya da kurulum bekliyor |
| ⚠️ | Yapılmadı, kapsamda da yok: karar gerekli |
| ❌ | Kapsam dışı (prototipte de "Planlandı") |

## Belge yakalama

| Özellik | Durum | Not |
|---|---|---|
| Sürükle-bırak ve çoklu yükleme | ✅ Aşama 1 · M7d | Prototip düzeni: 4 adım, SAP'den doldur, gizlilik, taslak kaydet, akışı başlat |
| SAP nesnesine bağlama (belge ↔ SAP nesnesi) | ✅ Aşama 1 | |
| SAP ArchiveLink ile otomatik gelen belgeler | ⏳ | Entegrasyon kartı ve bağlantı testi var (M7b); gerçek bağlantı Content Server bilgileri gelince |
| Barkodlu toplu tarama, geç arşivleme | ✅ M5 (kısmen) | Evrak barkod etiketi yapıldı; tarama istasyonu bağlantısı yalnız kart olarak var |
| E-posta kutusundan içe aktarma | ✅ M8 | SO50 çıkışı → kuyruk; Belge yükle ekranında E-posta kutusu; kurallar Entegrasyonlar → E-posta kuralları |
| Toplu içe aktarma (CSV + dosyalar) | ✅ M8 | Belge yükle → Toplu içe aktar; en çok 500 satır |
| OCR ve otomatik indeks önerisi | ❌ | Ekranda "Planlandı" rozeti |
| Mobil tarama | ❌ | |

## Düzenleme ve sınıflandırma

| Özellik | Durum | Not |
|---|---|---|
| Kabinet ve klasör yapısı | ✅ Aşama 1 · M7d | Kabinetler ekranı: şablondan klasör, üst veri, otomatik alt klasör, takip, toplu indirme |
| Kabinet şablonları | ✅ M7c | Düzey zinciri, doğrulama, yayın, kopya, önizleme; kalıba göre klasör açma M7d |
| Belge türü ve indeks alanı tanımları | ✅ M7c | SAP'den alan önerisi, türe özel biçim/boyut, bildirim bayrakları, 90 gün saklama uyarısı, gece indeks işi |
| Aynı belgenin birden çok klasörde görünmesi | ✅ Aşama 1 | |
| Etiketler ve favoriler | ✅ M3 | |
| İlişkili belgeler | ✅ M3 | |
| Kayıtlı aramalar (sanal klasör) | ✅ M7d | Kişisel ya da herkesle paylaşılan |

## Arama

| Özellik | Durum | Not |
|---|---|---|
| İndeks alanıyla koşullu arama | ✅ Aşama 1 · M7d | Belge gezgini: koşul satırları (=, ≠, >, <, içerir, arasında), toplu indirme, akış başlatma, Excel |
| Genel arama çubuğu | ✅ | Üst çubuk |
| Filtre özetleri (faset) | ✅ Aşama 1 | |
| Tam metin arama | ❌ | |

## Sürüm ve iş birliği

| Özellik | Durum | Not |
|---|---|---|
| Sürüm geçmişi | ✅ Aşama 1 | |
| Sürüm karşılaştırma, online inceleme, değişiklik izleme | ✅ M4 | Belge inceleme ekranı |
| Ara sürüm (v0.x) ve nihai sürüm (v1.0) | ✅ M4 | |
| Belge takibi: şu an kimde, ne kadar süredir | ✅ M3 | |
| Teslim al / teslim et (kilitleme) | ✅ M3 | |
| Yorumlar ve @bahsetme | ✅ M3 | |
| Belge üzerinde işaretleme (PDF, görsel) | ✅ M4 | |
| Office belgelerini tarayıcıda düzenleme | ✅ M4 · ⏳ | OnlyOffice sunucusu ve gizli anahtar kurulumda girilir |

## Süreç

| Özellik | Durum | Not |
|---|---|---|
| Akış tasarımcısı | ✅ M2 | |
| Akış simülasyonu | ✅ M2 | |
| Görevlerim, vekâlet, SLA | ✅ M2 | |
| Akış izleme | ✅ M2 | |
| Gelen-giden evrak, numara, havale, cevap | ✅ M5 | |
| Giden yazı şablonları | ✅ M8 | Word şablonu, {{EvrakNo}} vb. yer tutucular; giden evrakta seçilir |

## Paylaşım

| Özellik | Durum | Not |
|---|---|---|
| E-posta ile gönderme | ✅ M3 | SAPconnect ayarı kurulumda |
| Süreli, parolalı bağlantı | ✅ M3 · ⏳ | Dış adres (Web Dispatcher) kurulumda |
| Kişiye (kurum içi) paylaşım | ✅ M3 | |
| Yalnız tarayıcıda görüntüleme | ✅ M3 | |
| Filigran (PDF sunucuda damgalanır) | ✅ M3 | |
| Açılış günlüğü ve iptal | ✅ M3 | |
| Varsayılan paylaşım süresi ayardan | ✅ M7b | |

## Güvenlik ve uyum

| Özellik | Durum | Not |
|---|---|---|
| Rol + kapsam (kendi birimi, sektör, belirli birim, tüm şirket) | ✅ M7a | |
| Organizasyon, roller ve izinler, kullanıcılar | ✅ M7a | |
| Yetki analizi ("neden görebilir / göremez") | ✅ M7a | |
| Klasör yetkisi ve devralma | ✅ Aşama 1 · M7d | Kabinet izinleri V/C/U/A/X uygulanıyor; klasör kuralları kapsam türüne uyuyor; devralma kapatılabiliyor |
| Alan düzeyinde kısıt (gizle, maskele, salt okunur) | ✅ M7a | |
| Gizlilik seviyesi | ✅ Aşama 1 | |
| Denetim günlüğü (+ kişisel veri erişim günlüğü) | ✅ M7b | |
| Saklama süresi ve süresi dolanlar raporu | ✅ Aşama 1 / M1 | |
| Hukuki kilit | ✅ M8 | Koy/kaldır gerekçeli; silme, çöp ve imha engellenir |
| Çöp kutusu, geri yükleme, onaylı kalıcı silme | ✅ M7b | |
| E-imza | ❌ | Akışta adım "atlandı" diye geçer |

## Bildirim ve rapor

| Özellik | Durum | Not |
|---|---|---|
| Bildirimler (görev, paylaşım, bahsetme, takip, çöp) | ✅ M3 / M7b | |
| Klasör / belge takibi | ✅ M3 | |
| Süresi dolacak belge uyarıları | ✅ M1 / M3 | Saklama raporu, paylaşım süresi |
| Gösterge paneli (kartlar, düzen kaydetme) | ✅ M1 | |
| Raporlar ve abonelik | ✅ M1 | |
| Rapor tasarımcısı ("Yeni rapor") | ❌ | |
| Outlook eklentisi | ❌ | |

## Kalite (ISO 9001 §7.5)

| Özellik | Durum |
|---|---|
| Kalite paneli | ✅ M6 |
| Kontrollü dokümanlar (revizyon, dağıtım, geri çekme) | ✅ M6 |
| Değişiklik talepleri | ✅ M6 |
| Okuma onayları | ✅ M6 |

## Sistem

| Özellik | Durum | Not |
|---|---|---|
| Entegrasyonlar (9 kart, bağlantı testi, çağrı günlüğü) | ✅ M7b | |
| Depolar ve sunucular (durum, disk, sertifika, grafikler) | ✅ M7b · ⏳ | Content Server bilgileri bekleniyor |
| Ayarlar | ✅ M7b | Bazı anahtarlar kaydediliyor ama henüz uygulanmıyor (kurulum §19.4) |
| Dört dil (tr, en, ru, uz) ve kişisel dil tercihi | ✅ | Özbekçe SAP'de kurulu değil, DocHub kendi çözer |

## Prototipe özgü (yapılmaz)

Giriş ekranı (oturum Fiori Launchpad'de açılır), "Taleplerim" notları, "Özellik haritası" ve "Mimari ve varsayımlar" pencereleri, sarı değişiklik talebi kutuları.

## Karar bekleyen dört madde (kapandı)

13.12.2026 kararıyla dört madde M8'de yapıldı: e-posta kutusundan içe aktarma, CSV ile toplu içe aktarma, giden yazı şablonları ve hukuki kilit. Kurulum: `docs/kurulum.md` §22.
