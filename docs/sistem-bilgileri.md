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
| SAP_ABA | 75H | 0001 | (kısmi paylaşıldı) |

## Geliştirmeye etkisi

- Mimari: ayrı Fiori ön uç (hub). UI uygulamaları ön uçta, servis kodu arka uçta.
- Arka uç ABAP Platform 2022 (7.57): RAP kullanılır — CDS, BDEF, managed senaryo, draft.
- Yetki: CDS erişim kontrolü (DCL).
- OData: V4 hedef; hub üzerinden V4 yönlendirmesi doğrulanacak, gerekirse aynı servis V2 olarak yayınlanır.
- Ön uç SAP_UI 7.57: kesin UI5 sürümü `/sap/public/bc/ui5_ui5/1/resources/sap-ui-version.json` ile doğrulanacak.
- Kod denetimi (abaplint) hedefi: v757 söz dizimi.
- Arka uç SP 0001: bazı RAP özelliklerinde SAP notu gerekebilir.

## Açık sorular

- Content Server: MaxDB sürümü, sunucu adresi ve portu, HTTP/HTTPS.
- OAC0 depo kimlikleri.
- Fiori yayını: gömülü mü, ayrı Gateway mi; Launchpad mi, BTP mi.
- Paket adı, namespace (Z veya /XYZ/), abapGit kullanımı.

Not: Şifre, parola ve sertifika anahtarları bu depoya yazılmaz; SAP'de SM59 ve STRUST'ta tutulur.
