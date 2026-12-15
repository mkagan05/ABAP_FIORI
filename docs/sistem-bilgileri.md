# DocHub — Sistem Bilgileri

Kaynak: kullanıcının paylaştığı bileşen listesi, 2026-12-08.
Rapor: https://claude.ai/artifact/9Jg5ucM1ndenoaYJ8xio8D

## Fiori ön uç sunucusu (Gateway hub)

| Bileşen | Sürüm | SP | Destek paketi |
| --- | --- | --- | --- |
| SAP_BASIS | 752 | 0012 | SAPK-75212INSAPBASIS |
| SAP_ABA | 752 | 0012 | SAPK-75212INSAPABA |
| SAP_GWFND | 752 | 0012 | SAPK-75212INSAPGWFND |
| SAP_UI | 757 | 0003 | SAPK-75703INSAPUI |
| ST-PI | 740 | 0032 | SAPK-74032INSTPI |
| SAP_BW | 752 | 0012 | SAPK-75212INSAPBW |
| UIBAS001 | 757 | 0002 | SAPK-75702INUIBAS001 |
| UIAPFI70 | 901 | 0002 | SAPK-90102INUIAPFI70 |
| UIS4HOP1 | 800 | 0002 | SAPK-80002INUIS4HOP1 |
| ST-A/PI | 01W_731 | 0002 | SAPKITABC9 |

## Arka uç sistem (S/4HANA 2022)

| Bileşen | Sürüm | SP | Destek paketi |
| --- | --- | --- | --- |
| SAP_BASIS | 757 | 0001 | SAPK-75701INSAPBASIS |
| SAP_ABA | 75H | 0001 | SAPK-75H01INSAPABA |
| SAP_GWFND | 757 | 0001 | SAPK-75701INSAPGWFND |
| SAP_UI | 757 | 0002 | SAPK-75702INSAPUI |
| UIBAS001 | 757 | 0001 | SAPK-75701INUIBAS001 |
| S4FND / S4CORE | 107 | 0001 | SAPK-10701INS4CORE |
| S4HCM | 100 | 0001 | SAPK-10001INS4HCM |
| MDG_FND / MDG_APPL | 807 | 0001 | SAPK-80701INMDGFND |
| GRCFND_A | V8100 | 0031 | SAPK-V8131INGRCFNDA |
| OTEXBAS (OpenText) | 2240_700 | 0000 | — |

Tam liste kullanıcıdan 15.12.2026'da alındı (S4CORE 107 = S/4HANA 2022 FPS00). Geliştirme bu sürüme göre yapılır: abaplint `v757`; etkinleştirmede bulunan 7.57 kısıtları `docs/kararlar.md` "SAP etkinleştirmesi" bölümlerinde ve `scripts/check-reserved-names.mjs` denetiminde.

## Geliştirmeye etkisi

- Mimari: ayrı Fiori ön uç (hub). UI uygulamaları ön uçta, servis kodu arka uçta.
- Arka uç ABAP Platform 2022 (7.57): RAP kullanılır — CDS, BDEF, managed senaryo, draft.
- Yetki: CDS erişim kontrolü (DCL).
- OData: V4 (kullanıcı teyit etti: Fiori sunucusunda V4 çalışıyor).
- Ön uç SAP_UI 7.57: kesin UI5 sürümü `/sap/public/bc/ui5_ui5/1/resources/sap-ui-version.json` ile doğrulanacak.
- Kod denetimi (abaplint) hedefi: v757 söz dizimi.
- Arka uç SP 0001: bazı RAP özelliklerinde SAP notu gerekebilir.

## Kullanıcı tarafından teyit edilenler (2026-12-08)

- SAP oturum dilleri: EN, TR, RU. Özbekçe kurulu değil (DocHub kendi dil tercihiyle çözer).
- Namespace: `Z`, paket `ZDOCHUB`.
- Fiori uygulamaları Fiori (Gateway) sunucusundaki Launchpad'de; OData V4 çalışıyor.

## Content Server (Basis'ten, 15.12.2026)

| | Geliştirme | Üretim |
|---|---|---|
| S/4 sistemi | OHD | OHP |
| Content Server SID | OCD | OCP |
| Adres | `http://10.34.23.33:1090/sapcs` | `http://10.34.23.32:1090/sapcs` |
| OAC0 depo kimliği | `ZTEST` | `ZTEST` |
| Depo sertifikası | kendinden imzalı, CN=OHD, 10.04.2026–01.01.2038 | kendinden imzalı, CN=OHP, 10.04.2026–01.01.2038 |

- SAP Content Server 7.53 (yama 1515), MaxDB 7.9.11.11 (SAPDBStorage), HTTP arayüzü 0047.
- Güvenlik = 1 (imzalı URL). HTTPS yok.
- OAC0 tamam; OAC2/OAC3 uygulama ekibine bırakıldı (DocHub ArchiveLink kullanmaz, KPro ile yazar).
- `ZTEST` geçici ad; kalıcı ad uygulama ekibiyle kararlaştırılabilir. Değişirse yalnız tablolar güncellenir.
- Disk: E: ~49 GB boş, %90'da otomatik genişleme. L: (log) diski %90 dolu: Basis izlemeli.

## Açık sorular

- abapGit arka uçta kurulu mu (kurulu değilse kod elle veya abapGit tek program sürümüyle aktarılır).

Not: Şifre, parola ve sertifika anahtarları bu depoya yazılmaz; SAP'de SM59 ve STRUST'ta tutulur.
