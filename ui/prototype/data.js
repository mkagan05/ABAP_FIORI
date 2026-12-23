/* DocHub prototip – örnek veri. Tüm kişi, firma ve belge değerleri örnektir. */
(function () {
  "use strict";
  var D = window.DHDATA = {};

  // ---------- organizasyon: şirket > sektör > birim > kullanıcı
  D.company = { id: "H", name: "Namuna Holding", code: "1000" };
  D.sectors = [
    { id: "EN", name: "Enerji", code: "2000", head: "U03" },
    { id: "IN", name: "İnşaat", code: "3000", head: "U05" },
    { id: "TX", name: "Tekstil", code: "4000", head: "U08" },
    { id: "LG", name: "Lojistik", code: "5000", head: "U09" },
    { id: "HQ", name: "Merkez", code: "1000", head: "U07" }
  ];
  D.units = [
    { id: "EN-MH", sector: "EN", name: "Muhasebe", cc: "EN1100", mgr: "U03" },
    { id: "EN-SA", sector: "EN", name: "Satınalma", cc: "EN1200", mgr: "U04" },
    { id: "EN-HK", sector: "EN", name: "Hukuk", cc: "EN1300", mgr: "U08" },
    { id: "IN-SL", sector: "IN", name: "Satış", cc: "IN2100", mgr: "U05" },
    { id: "IN-IK", sector: "IN", name: "İnsan kaynakları", cc: "IN2200", mgr: "U06" },
    { id: "IN-PR", sector: "IN", name: "Proje ve teknik", cc: "IN2300", mgr: "U05" },
    { id: "TX-MH", sector: "TX", name: "Muhasebe", cc: "TX3100", mgr: "U11" },
    { id: "TX-HK", sector: "TX", name: "Hukuk", cc: "TX3200", mgr: "U08" },
    { id: "LG-SA", sector: "LG", name: "Satınalma", cc: "LG4100", mgr: "U09" },
    { id: "LG-IK", sector: "LG", name: "İnsan kaynakları", cc: "LG4200", mgr: "U12" },
    { id: "HQ-FN", sector: "HQ", name: "Finans", cc: "HQ0100", mgr: "U07" },
    { id: "HQ-BT", sector: "HQ", name: "Bilgi teknolojileri", cc: "HQ0200", mgr: "U01" },
    { id: "HQ-DN", sector: "HQ", name: "İç denetim", cc: "HQ0300", mgr: "U10" }
  ];
  D.users = [
    { id: "U01", name: "Dilshod Karimov", sap: "DKARIMOV", unit: "HQ-BT", title: "BT müdürü", roles: [["R01", "Tümü"]], status: "Aktif", last: "03.12.2026 08:41", lang: "uz" },
    { id: "U02", name: "Aziza Rakhimova", sap: "ARAKHIMOVA", unit: "EN-MH", title: "Muhasebe uzmanı", roles: [["R04", "Kendi birimi"], ["R05", "Kendi sektörü"]], status: "Aktif", last: "03.12.2026 09:12", lang: "uz" },
    { id: "U03", name: "Murat Aydın", sap: "MAYDIN", unit: "EN-MH", title: "Muhasebe müdürü", roles: [["R03", "Kendi birimi"], ["R05", "Kendi sektörü"]], status: "Aktif", last: "03.12.2026 08:05", lang: "tr" },
    { id: "U04", name: "Elena Petrova", sap: "EPETROVA", unit: "EN-SA", title: "Satınalma şefi", roles: [["R04", "Kendi birimi"]], status: "Aktif", last: "02.12.2026 17:44", lang: "ru" },
    { id: "U05", name: "Bekzod Tursunov", sap: "BTURSUNOV", unit: "IN-SL", title: "Satış müdürü", roles: [["R03", "Kendi birimi"], ["R04", "Kendi birimi"]], status: "Aktif", last: "03.12.2026 07:58", lang: "uz" },
    { id: "U06", name: "Nilufar Saidova", sap: "NSAIDOVA", unit: "IN-IK", title: "İK uzmanı", roles: [["R04", "Kendi birimi"], ["R08", "Kendi sektörü"]], status: "Aktif", last: "02.12.2026 16:20", lang: "uz" },
    { id: "U07", name: "Sergey Ivanov", sap: "SIVANOV", unit: "HQ-FN", title: "Finans direktörü", roles: [["R03", "Tümü"], ["R05", "Tümü"]], status: "Aktif", last: "03.12.2026 09:30", lang: "ru" },
    { id: "U08", name: "Zeynep Koç", sap: "ZKOC", unit: "TX-HK", title: "Hukuk müşaviri", roles: [["R03", "Kendi birimi"], ["R04", "Belirli birimler"]], status: "Aktif", last: "01.12.2026 11:02", lang: "tr" },
    { id: "U09", name: "Jasur Ergashev", sap: "JERGASHEV", unit: "LG-SA", title: "Satınalma uzmanı", roles: [["R06", "Kendi sektörü"]], status: "Aktif", last: "28.11.2026 14:15", lang: "uz" },
    { id: "U10", name: "Olga Smirnova", sap: "OSMIRNOVA", unit: "HQ-DN", title: "İç denetçi", roles: [["R07", "Tümü"]], status: "Aktif", last: "03.12.2026 08:55", lang: "ru" },
    { id: "U11", name: "Sardor Aliyev", sap: "SALIYEV", unit: "TX-MH", title: "Muhasebe uzmanı", roles: [["R04", "Kendi birimi"]], status: "Kilitli", last: "14.11.2026 10:40", lang: "uz" },
    { id: "U12", name: "Malika Yusupova", sap: "MYUSUPOVA", unit: "LG-IK", title: "Süreç analisti", roles: [["R02", "Tümü"], ["R09", "Tümü"]], status: "Aktif", last: "03.12.2026 09:05", lang: "uz" }
  ];

  // ---------- eylemler ve roller
  D.actions = [
    ["V", "Görüntüle"], ["D", "İndir"], ["U", "Yükle"], ["E", "İndeks düzenle"], ["X", "Sil"],
    ["P", "Yazdır"], ["S", "Paylaş"], ["F", "Akış başlat"], ["G", "İmzala"]
  ];
  D.roles = [
    { id: "R01", name: "Sistem yöneticisi", desc: "Tüm yapılandırma, yetki ve depolar", users: 2, perms: { "*": "VDUEXPSFG" }, admin: true },
    { id: "R02", name: "Arşiv yöneticisi", desc: "Depolar, belge türleri, indeks tanımları, saklama kuralları", users: 3, perms: { "*": "VDUEXP" }, admin: true },
    { id: "R03", name: "Birim yöneticisi", desc: "Kendi biriminin belgelerini görür, akışlarda onay verir", users: 14, perms: { ZFI_INV: "VDPSFG", ZFI_PAY: "VDPSFG", ZSD_CTR: "VDPSFG", ZMM_PO: "VDPSF", ZLG_CTR: "VDPSFG", ZDM_DRW: "VDP" } },
    { id: "R04", name: "Belge sorumlusu", desc: "Belge yükler, indeksler, akış başlatır", users: 38, perms: { ZFI_INV: "VDUEPF", ZFI_PAY: "VDUEPF", ZSD_CTR: "VDUEPF", ZMM_PO: "VDUEPF", ZLG_CTR: "VDUEF", ZDM_DRW: "VDUE" } },
    { id: "R05", name: "Finans onaycısı", desc: "Fatura ve ödeme belgelerinde onay ve imza", users: 6, perms: { ZFI_INV: "VDPFG", ZFI_PAY: "VDPFG" } },
    { id: "R06", name: "Okuyucu", desc: "Yalnız görüntüleme", users: 212, perms: { ZFI_INV: "V", ZSD_CTR: "V", ZMM_PO: "V", ZDM_DRW: "V" } },
    { id: "R07", name: "Denetçi", desc: "Tüm belgeleri ve denetim günlüğünü salt okunur görür", users: 4, perms: { "*": "VDP" }, audit: true },
    { id: "R08", name: "İK belge sorumlusu", desc: "Personel özlük belgeleri; hassas alanlar görünür", users: 9, perms: { ZHR_PER: "VDUEPF" }, sensitive: true },
    { id: "R09", name: "Akış tasarımcısı", desc: "BPM akışlarını tasarlar, test eder ve yayınlar", users: 3, perms: {}, designer: true }
  ];

  // ---------- içerik sunucuları ve depolar (OAC0)
  D.servers = [
    { id: "CS-PRD-01", host: "cs01.namuna.local:1090", ver: "Content Server 6.50 · MaxDB", status: "Çevrimiçi", ms: 42, disk: 71, cert: "18.09.2027" },
    { id: "CS-PRD-02", host: "cs02.namuna.local:1090", ver: "Content Server 6.50 · dosya sistemi", status: "Çevrimiçi", ms: 58, disk: 64, cert: "24.12.2026" },
    { id: "CS-DR-01", host: "csdr.namuna.local:1090", ver: "Felaket kurtarma kopyası", status: "Uyarı", ms: 131, disk: 69, cert: "18.09.2027" }
  ];
  D.repos = [
    { id: "Z1", name: "Finans belgeleri", server: "CS-PRD-01", gb: 812, docs: 482300, growth: 3.1, status: "Çevrimiçi", sec: "İmzalı URL", types: ["ZFI_INV", "ZFI_PAY"] },
    { id: "Z2", name: "Satış belgeleri", server: "CS-PRD-01", gb: 214, docs: 126900, growth: 2.2, status: "Çevrimiçi", sec: "İmzalı URL", types: ["ZSD_CTR"] },
    { id: "Z3", name: "Satınalma belgeleri", server: "CS-PRD-01", gb: 298, docs: 211400, growth: 2.6, status: "Çevrimiçi", sec: "İmzalı URL", types: ["ZMM_PO"] },
    { id: "Z4", name: "Personel özlük", server: "CS-PRD-02", gb: 176, docs: 98200, growth: 1.4, status: "Uyarı", sec: "İmzalı URL · şifreli", types: ["ZHR_PER"] },
    { id: "Z5", name: "Hukuk ve sözleşmeler", server: "CS-PRD-02", gb: 64, docs: 18730, growth: 0.9, status: "Çevrimiçi", sec: "İmzalı URL · şifreli", types: ["ZLG_CTR"] },
    { id: "DM", name: "Teknik çizimler (DMS)", server: "CS-PRD-02", gb: 908, docs: 347000, growth: 4.0, status: "Çevrimiçi", sec: "İmzalı URL", types: ["ZDM_DRW"] }
  ];

  // ---------- belge türleri ve indeks alanları
  function F(name, tech, type, len, req, srch, src, list) { return { name: name, tech: tech, type: type, len: len, req: req, srch: srch, src: src || "", list: list || "" }; }
  D.doctypes = [
    { id: "ZFI_INV", name: "Gelen fatura", repo: "Z1", obj: "BKPF", objName: "Muhasebe belgesi", ret: 10, flow: "WF01", count: 402100, missing: 512, fields: [
      F("Şirket kodu", "BUKRS", "CHAR", 4, true, true, "BKPF-BUKRS"),
      F("Satıcı", "LIFNR", "CHAR", 10, true, true, "BSEG-LIFNR"),
      F("Satıcı adı", "NAME1", "CHAR", 40, false, true, "LFA1-NAME1"),
      F("Fatura no", "XBLNR", "CHAR", 16, true, true, "BKPF-XBLNR"),
      F("Fatura tarihi", "BLDAT", "DATS", 8, true, true, "BKPF-BLDAT"),
      F("Tutar", "WRBTR", "CURR", 15, true, true, "BSEG-WRBTR"),
      F("Para birimi", "WAERS", "CUKY", 5, true, false, "BKPF-WAERS"),
      F("Masraf yeri", "KOSTL", "CHAR", 10, false, true, "BSEG-KOSTL"),
      F("Vade tarihi", "ZFBDT", "DATS", 8, false, false, "BSEG-ZFBDT")] },
    { id: "ZFI_PAY", name: "Ödeme belgesi", repo: "Z1", obj: "BKPF", objName: "Muhasebe belgesi", ret: 10, flow: "WF04", count: 80200, missing: 96, fields: [
      F("Şirket kodu", "BUKRS", "CHAR", 4, true, true, "BKPF-BUKRS"),
      F("Ödeme tarihi", "BUDAT", "DATS", 8, true, true, "BKPF-BUDAT"),
      F("Banka hesabı", "HKTID", "CHAR", 5, true, false, "T012K-HKTID"),
      F("Tutar", "WRBTR", "CURR", 15, true, true, "BSEG-WRBTR"),
      F("Para birimi", "WAERS", "CUKY", 5, true, false, "BKPF-WAERS")] },
    { id: "ZSD_CTR", name: "Satış sözleşmesi", repo: "Z2", obj: "VBAK", objName: "Satış belgesi", ret: 10, flow: "WF02", count: 126900, missing: 214, fields: [
      F("Müşteri", "KUNNR", "CHAR", 10, true, true, "VBAK-KUNNR"),
      F("Sözleşme no", "VBELN", "CHAR", 10, true, true, "VBAK-VBELN"),
      F("Başlangıç", "GUEBG", "DATS", 8, true, true, "VBAK-GUEBG"),
      F("Bitiş", "GUEEN", "DATS", 8, true, true, "VBAK-GUEEN"),
      F("Tutar", "NETWR", "CURR", 15, false, true, "VBAK-NETWR"),
      F("Para birimi", "WAERK", "CUKY", 5, false, false, "VBAK-WAERK")] },
    { id: "ZMM_PO", name: "Satınalma siparişi eki", repo: "Z3", obj: "BUS2012", objName: "Satınalma siparişi", ret: 7, flow: "", count: 211400, missing: 288, fields: [
      F("Satınalma siparişi", "EBELN", "CHAR", 10, true, true, "EKKO-EBELN"),
      F("Satıcı", "LIFNR", "CHAR", 10, true, true, "EKKO-LIFNR"),
      F("Malzeme grubu", "MATKL", "CHAR", 9, false, true, "EKPO-MATKL"),
      F("Ek türü", "ZZ_ATT", "CHAR", 2, true, true, "", "Teklif, Teknik şartname, İrsaliye, Kalite belgesi")] },
    { id: "ZHR_PER", name: "Personel özlük belgesi", repo: "Z4", obj: "PREL", objName: "Personel", ret: 50, flow: "WF03", count: 98200, missing: 77, fields: [
      F("Personel no", "PERNR", "NUMC", 8, true, true, "PA0001-PERNR"),
      F("Ad soyad", "ENAME", "CHAR", 40, true, true, "PA0001-ENAME"),
      F("Belge alt türü", "ZZ_SUB", "CHAR", 2, true, true, "", "Kimlik, Diploma, Sağlık raporu, İş sözleşmesi"),
      F("Geçerlilik bitişi", "ZZ_VALID", "DATS", 8, false, true, ""),
      F("Brüt ücret", "ZZ_SAL", "CURR", 15, false, false, "PA0008-BET01")] },
    { id: "ZLG_CTR", name: "Hukuki sözleşme", repo: "Z5", obj: "ZDH_CTR", objName: "Sözleşme kaydı", ret: 15, flow: "WF02", count: 18730, missing: 16, fields: [
      F("Karşı taraf", "ZZ_PARTY", "CHAR", 60, true, true, ""),
      F("Sözleşme türü", "ZZ_CTYPE", "CHAR", 2, true, true, "", "Kira, Hizmet, Gizlilik, Tedarik"),
      F("İmza tarihi", "ZZ_SIGN", "DATS", 8, true, true, ""),
      F("Bitiş", "ZZ_END", "DATS", 8, false, true, ""),
      F("Otomatik yenileme", "ZZ_RENEW", "CHAR", 1, false, false, "")] },
    { id: "ZDM_DRW", name: "Teknik çizim", repo: "DM", obj: "DRAW", objName: "DMS belge bilgi kaydı", ret: 30, flow: "", count: 347000, missing: 0, fields: [
      F("Çizim no", "DOKNR", "CHAR", 25, true, true, "DRAW-DOKNR"),
      F("Revizyon", "DOKVR", "CHAR", 2, true, true, "DRAW-DOKVR"),
      F("Proje", "PSPID", "CHAR", 24, false, true, "PROJ-PSPID"),
      F("Disiplin", "ZZ_DISC", "CHAR", 2, false, true, "", "İnşaat, Elektrik, Mekanik")] }
  ];

  // ---------- belgeler (deterministik üretim)
  var seed = 7;
  function rnd() { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; }
  function pick(a) { return a[Math.floor(rnd() * a.length)]; }
  var vendors = [["100245", "Toshkent Energo Servis"], ["100388", "Samarqand Kabel"], ["100512", "Navoi Metall"], ["100604", "Avrasya Lojistik"], ["100731", "Volga Tech Supply"], ["100815", "Ferg'ona Tekstil Kimyo"]];
  var customers = [["200110", "Chilonzor Qurilish"], ["200245", "Buxoro Invest"], ["200318", "Andijon Avto"], ["200402", "Yunusobod Residence"]];
  var stats = ["Arşivlendi", "Arşivlendi", "Arşivlendi", "Akışta", "İmzalı", "Akışta", "Taslak", "Reddedildi"];
  var unitsByType = { ZFI_INV: ["EN-MH", "TX-MH", "HQ-FN"], ZFI_PAY: ["HQ-FN", "EN-MH"], ZSD_CTR: ["IN-SL"], ZMM_PO: ["EN-SA", "LG-SA"], ZHR_PER: ["IN-IK", "LG-IK"], ZLG_CTR: ["EN-HK", "TX-HK"], ZDM_DRW: ["IN-PR"] };
  var owners = { "EN-MH": "U02", "TX-MH": "U11", "HQ-FN": "U07", "IN-SL": "U05", "EN-SA": "U04", "LG-SA": "U09", "IN-IK": "U06", "LG-IK": "U12", "EN-HK": "U08", "TX-HK": "U08", "IN-PR": "U05" };
  var hrNames = ["Akmal Qodirov", "Shahnoza Ismoilova", "Rustam Nazarov", "Dilnoza Xasanova", "Timur Abdullayev"];
  D.docs = [];
  var typeOrder = ["ZFI_INV", "ZFI_INV", "ZFI_INV", "ZSD_CTR", "ZMM_PO", "ZMM_PO", "ZHR_PER", "ZLG_CTR", "ZDM_DRW", "ZFI_PAY"];
  for (var i = 0; i < 56; i++) {
    var t = typeOrder[i % typeOrder.length];
    var dt = D.doctypes.filter(function (x) { return x.id === t; })[0];
    var unit = pick(unitsByType[t]);
    var day = 28 - Math.floor(i / 2.2); var mon = 11; if (day < 1) { day += 30; mon = 10; }
    var date = (day < 10 ? "0" : "") + day + "." + mon + ".2026";
    var no = 4700 + 56 - i;
    var idx = {}, objKey = "", title = "";
    var v = pick(vendors), c = pick(customers), amt = Math.round((rnd() * 180 + 4) * 1000000);
    if (t === "ZFI_INV") { idx = { "Şirket kodu": D.sectors.filter(function (s) { return s.id === unit.split("-")[0]; })[0].code, "Satıcı": v[0], "Satıcı adı": v[1], "Fatura no": "F-" + (26000 + no), "Fatura tarihi": date, "Tutar": amt, "Para birimi": "UZS", "Masraf yeri": unit.replace("-", "") + "10" }; objKey = idx["Şirket kodu"] + " 51000" + (no + 10000) + " 2026"; title = v[1] + " · F-" + (26000 + no); }
    else if (t === "ZFI_PAY") { idx = { "Şirket kodu": "1000", "Ödeme tarihi": date, "Banka hesabı": "KPT01", "Tutar": amt * 3, "Para birimi": "UZS" }; objKey = "1000 15000" + (no + 20000) + " 2026"; title = "Ödeme talimatı · KPT01"; }
    else if (t === "ZSD_CTR") { idx = { "Müşteri": c[0], "Sözleşme no": "40000" + no, "Başlangıç": "01.01.2027", "Bitiş": "31.12.2027", "Tutar": amt * 12, "Para birimi": "UZS" }; objKey = "40000" + no; title = c[1] + " · 40000" + no; }
    else if (t === "ZMM_PO") { idx = { "Satınalma siparişi": "45000" + no, "Satıcı": v[0], "Malzeme grubu": pick(["ELEK-01", "KABLO-02", "INS-04"]), "Ek türü": pick(["Teklif", "Teknik şartname", "İrsaliye", "Kalite belgesi"]) }; objKey = "45000" + no; title = idx["Ek türü"] + " · 45000" + no; }
    else if (t === "ZHR_PER") { var nm = pick(hrNames); idx = { "Personel no": "0000" + (3100 + no % 500), "Ad soyad": nm, "Belge alt türü": pick(["Kimlik", "Diploma", "Sağlık raporu", "İş sözleşmesi"]), "Geçerlilik bitişi": "31.08.2028", "Brüt ücret": 14500000 }; objKey = idx["Personel no"]; title = nm + " · " + idx["Belge alt türü"]; }
    else if (t === "ZLG_CTR") { idx = { "Karşı taraf": v[1], "Sözleşme türü": pick(["Kira", "Hizmet", "Gizlilik", "Tedarik"]), "İmza tarihi": date, "Bitiş": "30.11.2028", "Otomatik yenileme": "Evet" }; objKey = "CTR-2026-0" + no; title = v[1] + " · " + idx["Sözleşme türü"]; }
    else { idx = { "Çizim no": "DRW-TSH-" + (1200 + no), "Revizyon": "0" + (1 + no % 4), "Proje": "IN-2026-TSH-07", "Disiplin": pick(["İnşaat", "Elektrik", "Mekanik"]) }; objKey = "DRW DRW-TSH-" + (1200 + no) + " 000 0" + (1 + no % 4); title = "Yunusobod blok C · " + idx["Disiplin"]; }
    var st = pick(stats);
    if (t === "ZDM_DRW" || t === "ZMM_PO") st = st === "Akışta" || st === "Reddedildi" ? "Arşivlendi" : st;
    D.docs.push({ no: no, id: "DOC-2026-00" + no, type: t, repo: dt.repo, obj: dt.obj, objKey: objKey, title: title, unit: unit, owner: owners[unit], date: date,
      size: Math.round((rnd() * 4 + 0.2) * 10) / 10, pages: 1 + Math.floor(rnd() * 9), fmt: t === "ZDM_DRW" ? "DWG" : (rnd() > 0.85 ? "TIFF" : "PDF"), status: st, idx: idx,
      arcId: (no * 2654435761 >>> 0).toString(16).toUpperCase().padStart(8, "0") + "6F1E11EF9C3A0050568B" + (no % 9973).toString(16).toUpperCase().padStart(4, "0"), ver: 1 + (no % 3) });
  }
  // detayda gösterilen asıl belge
  D.docs[0].status = "Akışta"; D.docs[0].type = "ZFI_INV";

  // ---------- BPM akış tanımları
  D.flows = [
    { id: "WF01", name: "Gelen fatura onayı", type: "ZFI_INV", ver: "v3", status: "Yayında", running: 84, avgH: 19.6, sla: 92.4, owner: "U12", changed: "21.11.2026" },
    { id: "WF02", name: "Sözleşme onayı", type: "ZSD_CTR, ZLG_CTR", ver: "v2", status: "Yayında", running: 31, avgH: 41.2, sla: 86.1, owner: "U12", changed: "04.10.2026" },
    { id: "WF03", name: "Personel belgesi doğrulama", type: "ZHR_PER", ver: "v1", status: "Yayında", running: 22, avgH: 9.8, sla: 97.3, owner: "U12", changed: "12.09.2026" },
    { id: "WF04", name: "Ödeme talimatı onayı", type: "ZFI_PAY", ver: "v1", status: "Taslak", running: 0, avgH: 0, sla: 0, owner: "U12", changed: "02.12.2026" }
  ];
  // tasarımcıda açık akış: WF01
  D.nodes = [
    { id: "n1", kind: "start", x: 380, y: 44, label: "Belge yüklendi", sub: "ZFI_INV · otomatik" },
    { id: "n2", kind: "task", x: 380, y: 130, label: "İndeks kontrolü", sub: "Belge sorumlusu · belgenin birimi", sla: 8, decisions: "Onayla, İade et", form: "Tüm indeks alanları düzenlenebilir" },
    { id: "n3", kind: "gateway", x: 380, y: 232, label: "Tutar > 50 mn UZS?", sub: "Koşul: Tutar (WRBTR)" },
    { id: "n4", kind: "task", x: 170, y: 336, label: "Birim müdürü onayı", sub: "Birim yöneticisi · belgenin birimi", sla: 16, decisions: "Onayla, Reddet, İade et", form: "Salt okunur" },
    { id: "n5", kind: "parallel", x: 590, y: 336, label: "Müdür + finans direktörü", sub: "Paralel · ikisi de onaylamalı", sla: 24, decisions: "Onayla, Reddet", form: "Salt okunur" },
    { id: "n6", kind: "esign", x: 380, y: 440, label: "E-imza", sub: "Planlandı · sağlayıcı seçilecek", sla: 8 },
    { id: "n7", kind: "sap", x: 380, y: 530, label: "SAP: faturayı kaydet", sub: "BAPI_INCOMINGINVOICE_CREATE" },
    { id: "n8", kind: "end", x: 380, y: 616, label: "Arşivlendi", sub: "Belge durumu: Arşivlendi" }
  ];
  D.edges = [["n1", "n2"], ["n2", "n3"], ["n3", "n4", "Hayır"], ["n3", "n5", "Evet"], ["n4", "n6"], ["n5", "n6"], ["n6", "n7"], ["n7", "n8"], ["n4", "n2", "İade", true]];

  // ---------- akış örnekleri ve görevler
  var stepNames = ["İndeks kontrolü", "Birim müdürü onayı", "Müdür + finans direktörü", "E-imza", "Hukuk incelemesi", "İK doğrulaması"];
  D.instances = [];
  for (var k = 0; k < 18; k++) {
    var dd = D.docs[k * 3 % D.docs.length];
    var fl = D.flows[k % 3];
    var age = Math.round((rnd() * 60 + 1) * 10) / 10;
    D.instances.push({ id: "WI-" + (88120 + k), flow: fl.id, doc: dd.id, step: pick(stepNames), who: pick(D.users).id, start: dd.date, age: age, sla: age > 24 ? "Gecikmiş" : (age > 18 ? "Riskte" : "Zamanında"), status: k % 7 === 6 ? "Tamamlandı" : "Devam ediyor" });
  }
  D.tasks = [
    { id: "T1", doc: D.docs[0].id, flow: "WF01", step: "Birim müdürü onayı", from: "U02", age: "2 sa", due: "Bugün 17:00", pri: "Yüksek" },
    { id: "T2", doc: D.docs[3].id, flow: "WF02", step: "Hukuk incelemesi", from: "U05", age: "5 sa", due: "Yarın", pri: "Normal" },
    { id: "T3", doc: D.docs[10].id, flow: "WF01", step: "Birim müdürü onayı", from: "U11", age: "1 gün", due: "Gecikti", pri: "Yüksek" },
    { id: "T4", doc: D.docs[13].id, flow: "WF01", step: "İndeks kontrolü", from: "U02", age: "3 sa", due: "Bugün 15:00", pri: "Normal" },
    { id: "T5", doc: D.docs[6].id, flow: "WF03", step: "İK doğrulaması", from: "U06", age: "6 sa", due: "Yarın", pri: "Normal" },
    { id: "T6", doc: D.docs[20].id, flow: "WF01", step: "Müdür + finans direktörü", from: "U03", age: "30 dk", due: "05.12.2026", pri: "Normal" },
    { id: "T7", doc: D.docs[27].id, flow: "WF02", step: "Birim müdürü onayı", from: "U08", age: "2 gün", due: "Gecikti", pri: "Yüksek" }
  ];

  // ---------- denetim günlüğü
  var evts = [["Görüntüledi", "V"], ["İndirdi", "D"], ["Yükledi", "U"], ["İndeks değiştirdi", "E"], ["Onayladı", "F"], ["Yazdırdı", "P"], ["Erişim reddedildi", "!"], ["Rol atadı", "R"]];
  D.audit = [];
  for (var a = 0; a < 26; a++) {
    var u = pick(D.users), e = pick(evts), d2 = D.docs[Math.floor(rnd() * D.docs.length)];
    var h = 17 - Math.floor(a / 2.5), m = Math.floor(rnd() * 59);
    D.audit.push({ time: "03.12.2026 " + (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m, user: u.id, ev: e[0], code: e[1], target: e[1] === "R" ? "U09 · Okuyucu" : d2.id, ip: "10.20." + (10 + Math.floor(rnd() * 40)) + "." + Math.floor(rnd() * 250), ch: pick(["Fiori", "Fiori", "Fiori", "SAP GUI (OAOR)", "API"]) });
  }
  D.audit[3].ev = "Erişim reddedildi"; D.audit[3].code = "!"; D.audit[3].user = "U09"; D.audit[3].target = D.docs[6].id;

  D.months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"];
})();
