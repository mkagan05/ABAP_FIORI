# DocHub — Sistem Bilgileri

Kaynak: kullanıcının paylaştığı bileşen listesi, 2026-12-08.
Rapor: https://claude.ai/artifact/9Jg5ucM1ndenoaYJ8xio8D

## Yazılım bileşenleri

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

## Geliştirmeye etkisi

- ABAP platformu 7.52: RAP (davranış tanımı, BDEF) kullanılamaz; RAP 7.54 ile geldi.
- İşlem yapan servisler: CDS + BOPF tabanlı ABAP programlama modeli, OData V2.
- Okuma ağırlıklı listeler: yalnız CDS + Fiori Elements (OData V2).
- Yetki: CDS erişim kontrolü (DCL) kullanılabilir.
- Özel sayfalar: SAPUI5. Kesin UI5 sürümü `/sap/public/bc/ui5_ui5/1/resources/sap-ui-version.json` ile doğrulanacak.
- Kod denetimi (abaplint) hedefi: v752 söz dizimi.

## Açık sorular

- Listede S4CORE / SAP_APPL yok. Bu sistem Fiori ön uç (Gateway) sunucusu mu, yoksa liste kısmi mi?
- GOS, ArchiveLink ve işlem ekranları (ME23N, FB03 vb.) arka uç sistemde çalışır; ön uçsa arka uç bileşen listesi de gerekli.
- Content Server: MaxDB sürümü, sunucu adresi ve portu, HTTP/HTTPS.
- OAC0 depo kimlikleri.
- Fiori yayını: gömülü mü, ayrı Gateway mi; Launchpad mi, BTP mi.
- Paket adı, namespace (Z veya /XYZ/), abapGit kullanımı.

Not: Şifre, parola ve sertifika anahtarları bu depoya yazılmaz; SAP'de SM59 ve STRUST'ta tutulur.
