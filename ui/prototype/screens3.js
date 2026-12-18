/* DocHub prototip – ekranlar 3: kabinetler, kabinet şablonları, gelen-giden evrak, paylaşım (e-posta, süreli bağlantı), çöp kutusu, özellik haritası */
(function () {
  "use strict";
  var DH = window.DH, D = window.DHDATA, S = DH.screens, esc = DH.esc, I = DH.ICON, svgI = DH.svgI, T = DH.T, sel = DH.sel, opt = DH.opt;
  I.folder = "M3 6a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z";
  I.cabinet = "M4 3h16v18H4zM4 9h16M4 15h16M10 6h4M10 12h4M10 18h4";
  I.share = "M18 8a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM6 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM18 22a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM8.6 13.5l6.8 4M15.4 6.5l-6.8 4";
  I.trash = "M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13";
  I.inbox2 = "M3 13l3-8h12l3 8v6H3zM3 13h5l1 3h6l1-3h5";
  I.send = "M3 11l18-8-8 18-2-8z";
  I.star = "M12 3l2.8 5.7 6.2.9-4.5 4.4 1 6.2L12 17.3 6.5 20.2l1-6.2L3 9.6l6.2-.9z";
  I.grid = "M3 3h18v18H3zM3 12h18M12 3v18";

  // ---------------------------------------------------------------- ek veri
  D.repos.push({ id: "ZE", name: "Evrak ve DocHub klasörleri", server: "CS-PRD-02", gb: 48, docs: 41200, growth: 3.4, status: "Çevrimiçi", sec: "İmzalı URL · şifreli", types: ["ZEV_IN", "ZEV_OUT"] });
  D.doctypes.push(
    { id: "ZEV_IN", name: "Gelen evrak", repo: "ZE", obj: "ZDH_REG", objName: "Evrak kaydı (DocHub)", ret: 10, flow: "WF05", count: 27400, missing: 0, fields: [
      { name: "Evrak no", tech: "REGNO", type: "CHAR", len: 16, req: true, srch: true, src: "", list: "" }, { name: "Gönderen", tech: "SENDER", type: "CHAR", len: 80, req: true, srch: true, src: "", list: "" },
      { name: "Gönderen sayısı", tech: "EXTNO", type: "CHAR", len: 30, req: false, srch: true, src: "", list: "" }, { name: "Konu", tech: "SUBJ", type: "CHAR", len: 120, req: true, srch: true, src: "", list: "" },
      { name: "Evrak türü", tech: "RTYPE", type: "CHAR", len: 2, req: true, srch: true, src: "", list: "Resmî yazı, Dilekçe, Tebligat, Teklif, Fatura" }, { name: "Cevap son tarihi", tech: "DUE", type: "DATS", len: 8, req: false, srch: true, src: "", list: "" }] },
    { id: "ZEV_OUT", name: "Giden evrak", repo: "ZE", obj: "ZDH_REG", objName: "Evrak kaydı (DocHub)", ret: 10, flow: "WF06", count: 13800, missing: 0, fields: [
      { name: "Evrak no", tech: "REGNO", type: "CHAR", len: 16, req: true, srch: true, src: "", list: "" }, { name: "Alıcı", tech: "RCPT", type: "CHAR", len: 80, req: true, srch: true, src: "", list: "" },
      { name: "Konu", tech: "SUBJ", type: "CHAR", len: 120, req: true, srch: true, src: "", list: "" }, { name: "İlgi evrak", tech: "REFNO", type: "CHAR", len: 16, req: false, srch: true, src: "", list: "" }] });
  D.flows.push({ id: "WF05", name: "Gelen evrak havale", type: "ZEV_IN", ver: "v2", status: "Yayında", running: 42, avgH: 6.4, sla: 94.0, owner: "U12", changed: "18.11.2026" },
    { id: "WF06", name: "Giden evrak onayı", type: "ZEV_OUT", ver: "v1", status: "Yayında", running: 9, avgH: 4.1, sla: 98.2, owner: "U12", changed: "18.11.2026" });
  D.roles.push({ id: "R10", name: "Evrak kayıt memuru", desc: "Gelen ve giden evrakı kaydeder, havale eder, kabinete dosyalar", users: 7, perms: { ZEV_IN: "VDUEPF", ZEV_OUT: "VDUEPF" } });
  D.users[8].roles.push(["R10", "Kendi sektörü"]);
  D.roles.forEach(function (r) { if (r.id === "R03") { r.perms.ZEV_IN = "VDPSF"; r.perms.ZEV_OUT = "VDPSFG"; } if (r.id === "R06") r.perms.ZEV_IN = "V"; });

  // ---------------------------------------------------------------- kabinet şablonları
  D.cabTemplates = [
    { id: "K1", name: "Sözleşme dosyası", desc: "Şirket › İl › Sözleşme; her sözleşmenin altında sabit alt klasörler", cabinets: 1, folders: 1284,
      levels: [
        { name: "Şirket", pattern: "{Şirket adı} ({Şirket kodu})", meta: ["Şirket kodu", "Şirket adı"], src: "SAP T001 · otomatik", types: [], inherit: true },
        { name: "İl", pattern: "{İl}", meta: ["İl", "Bölge"], src: "Elle", types: [], inherit: true },
        { name: "Sözleşme", pattern: "{Sözleşme no} · {Karşı taraf}", meta: ["Sözleşme no", "Karşı taraf", "Başlangıç", "Bitiş", "Tutar", "Sorumlu birim"], src: "SAP VBAK/EKKO veya elle", types: [], inherit: false, auto: ["Ana sözleşme", "Ekler ve protokoller", "Yazışmalar", "Faturalar", "Teminatlar"] }],
      subTypes: { "Ana sözleşme": ["ZLG_CTR", "ZSD_CTR"], "Ekler ve protokoller": ["ZLG_CTR"], "Yazışmalar": ["ZEV_IN", "ZEV_OUT"], "Faturalar": ["ZFI_INV"], "Teminatlar": ["ZLG_CTR"] } },
    { id: "K2", name: "Personel dosyası", desc: "Sektör › Birim › Personel; bordro klasörü gizli", cabinets: 1, folders: 3412,
      levels: [{ name: "Sektör", pattern: "{Sektör}", meta: ["Sektör"], src: "Organizasyon", types: [], inherit: true }, { name: "Birim", pattern: "{Birim}", meta: ["Birim", "Masraf yeri"], src: "Organizasyon", types: [], inherit: true },
        { name: "Personel", pattern: "{Personel no} · {Ad soyad}", meta: ["Personel no", "Ad soyad", "İşe giriş"], src: "SAP PA0001 · otomatik", types: [], inherit: false, auto: ["Kimlik ve özlük", "Eğitim ve sertifika", "Sağlık", "İzinler", "Bordro (gizli)"] }],
      subTypes: {} },
    { id: "K3", name: "Proje dosyası", desc: "Proje › Faz; çizim, hakediş ve tutanaklar", cabinets: 1, folders: 216,
      levels: [{ name: "Proje", pattern: "{Proje kodu} · {Proje adı}", meta: ["Proje kodu", "Proje adı", "Proje müdürü"], src: "SAP PS · otomatik", types: [], inherit: true },
        { name: "Faz", pattern: "{Faz}", meta: ["Faz", "Planlanan bitiş"], src: "Elle", types: [], inherit: true, auto: ["Çizimler", "Hakedişler", "Tutanaklar", "Yazışmalar"] }], subTypes: {} },
    { id: "K4", name: "Müşteri dosyası", desc: "Müşteri › yıl; teklif, sözleşme, yazışma", cabinets: 1, folders: 540,
      levels: [{ name: "Müşteri", pattern: "{Müşteri no} · {Müşteri adı}", meta: ["Müşteri no", "Müşteri adı", "Vergi no"], src: "SAP KNA1 · otomatik", types: [], inherit: true },
        { name: "Yıl", pattern: "{Yıl}", meta: ["Yıl"], src: "Otomatik", types: [], inherit: true, auto: ["Teklifler", "Sözleşmeler", "Yazışmalar"] }], subTypes: {} }
  ];

  // ---------------------------------------------------------------- kabinet örnekleri (ağaç)
  var nid = 0;
  function N(name, level, meta, kids, docs) { nid++; return { id: "f" + nid, name: name, level: level, meta: meta || {}, kids: kids || [], docs: docs || [] }; }
  function docsOf(type, n, off) { return D.docs.filter(function (d) { return d.type === type; }).slice(off || 0, (off || 0) + n).map(function (d) { return d.id; }); }
  function contract(no, party, start, end, amt, unit) {
    return N(no + " · " + party, "Sözleşme", { "Sözleşme no": no, "Karşı taraf": party, "Başlangıç": start, "Bitiş": end, "Tutar": DH.fmt(amt) + " UZS", "Sorumlu birim": DH.orgPath(unit) }, [
      N("Ana sözleşme", "Alt klasör", {}, [], docsOf("ZLG_CTR", 1, nid % 3)), N("Ekler ve protokoller", "Alt klasör", {}, [], docsOf("ZLG_CTR", 2, 2)), N("Yazışmalar", "Alt klasör", {}, [], []),
      N("Faturalar", "Alt klasör", {}, [], docsOf("ZFI_INV", 4, nid % 9)), N("Teminatlar", "Alt klasör", {}, [], [])]);
  }
  D.cabinets = [
    N("Sözleşmeler", "Kabinet", { "Şablon": "Sözleşme dosyası", "Sahibi": "Hukuk" }, [
      N("Namuna Enerji (2000)", "Şirket", { "Şirket kodu": "2000", "Şirket adı": "Namuna Enerji" }, [
        N("Toshkent", "İl", { "İl": "Toshkent", "Bölge": "Merkez" }, [contract("SZL-2026-0141", "Toshkent Energo Servis", "01.02.2026", "31.01.2028", 2840000000, "EN-SA"), contract("SZL-2026-0158", "Samarqand Kabel", "15.03.2026", "14.03.2027", 960000000, "EN-SA")]),
        N("Samarqand", "İl", { "İl": "Samarqand", "Bölge": "Güney" }, [contract("SZL-2025-0932", "Navoi Metall", "01.09.2025", "31.08.2027", 4120000000, "EN-SA")])]),
      N("Namuna İnşaat (3000)", "Şirket", { "Şirket kodu": "3000", "Şirket adı": "Namuna İnşaat" }, [
        N("Toshkent", "İl", { "İl": "Toshkent", "Bölge": "Merkez" }, [contract("SZL-2026-0203", "Chilonzor Qurilish", "10.04.2026", "09.04.2029", 12600000000, "IN-SL")]),
        N("Buxoro", "İl", { "İl": "Buxoro", "Bölge": "Batı" }, [contract("SZL-2026-0219", "Buxoro Invest", "01.06.2026", "31.05.2027", 1730000000, "IN-SL")])])]),
    N("Personel dosyaları", "Kabinet", { "Şablon": "Personel dosyası", "Sahibi": "İnsan kaynakları" }, [N("İnşaat", "Sektör", {}, [N("İnsan kaynakları", "Birim", {}, [N("00003156 · Akmal Qodirov", "Personel", { "Personel no": "00003156", "Ad soyad": "Akmal Qodirov", "İşe giriş": "03.02.2021" }, [N("Kimlik ve özlük", "Alt klasör", {}, [], docsOf("ZHR_PER", 3)), N("Bordro (gizli)", "Alt klasör", {}, [], [])])])])]),
    N("Projeler", "Kabinet", { "Şablon": "Proje dosyası", "Sahibi": "Proje ve teknik" }, [N("IN-2026-TSH-07 · Yunusobod Residence", "Proje", { "Proje kodu": "IN-2026-TSH-07", "Proje adı": "Yunusobod Residence" }, [N("Faz 2 · Kaba inşaat", "Faz", {}, [N("Çizimler", "Alt klasör", {}, [], docsOf("ZDM_DRW", 5)), N("Hakedişler", "Alt klasör", {}, [], [])])])]),
    N("Gelen-giden evrak", "Kabinet", { "Şablon": "Sistem · yıl › ay", "Sahibi": "Evrak birimi" }, [N("2026", "Yıl", {}, [N("Aralık", "Ay", {}, []), N("Kasım", "Ay", {}, [])])])
  ];
  function walk(n, path, fn) { fn(n, path); n.kids.forEach(function (k) { walk(k, path.concat([n]), fn); }); }
  function findNode(id) { var r = null; D.cabinets.forEach(function (c) { walk(c, [], function (n, p) { if (n.id === id) r = { node: n, path: p }; }); }); return r; }
  function countDocs(n) { var c = n.docs.length; n.kids.forEach(function (k) { c += countDocs(k); }); return c; }
  function allDocs(n) { var a = n.docs.slice(); n.kids.forEach(function (k) { a = a.concat(allDocs(k)); }); return a; }
  DH.cabPathOf = function (docId) { var out = null; D.cabinets.forEach(function (c) { walk(c, [], function (n, p) { if (!out && n.docs.indexOf(docId) >= 0) out = p.concat([n]).map(function (x) { return x.name; }).join(" / "); }); }); return out; };

  // ================================================================ KABİNETLER
  var cabSel = null, open = {};
  (function () { var r = D.cabinets[0]; open[r.id] = 1; open[r.kids[0].id] = 1; open[r.kids[0].kids[0].id] = 1; cabSel = r.kids[0].kids[0].kids[0].id; open[cabSel] = 1; })();
  function treeHtml(n, depth) {
    var has = n.kids.length > 0, isOpen = open[n.id];
    var h = '<button data-cab="' + n.id + '"' + (n.id === cabSel ? ' aria-current="true"' : "") + ' style="padding-left:' + (8 + depth * 16) + 'px">' +
      '<span data-tog="' + n.id + '" style="width:14px;display:inline-block;color:var(--muted)">' + (has ? (isOpen ? "▾" : "▸") : "") + "</span>" + svgI(depth === 0 ? I.cabinet : I.folder, 15) + '<span translate="' + (n.level === "Alt klasör" || n.level === "Kabinet" || n.level === "Sektör" || n.level === "Birim" || n.level === "Ay" ? "yes" : "no") + '">' + esc(n.name) + '</span><span class="c">' + DH.fmt(countDocs(n)) + "</span></button>";
    if (has && isOpen) h += n.kids.map(function (k) { return treeHtml(k, depth + 1); }).join("");
    return h;
  }
  S.cabinets = {
    render: function () {
      var f = findNode(cabSel), n = f.node, path = f.path, tplName = (path[0] || n).meta["Şablon"];
      var crumbs = path.concat([n]).map(function (x) { return '<button data-cab="' + x.id + '" translate="no">' + esc(x.name) + "</button>"; }).join("<span>/</span>");
      var meta = Object.keys(n.meta).map(function (k) { return "<dt>" + esc(k) + '</dt><dd translate="no">' + esc(n.meta[k]) + "</dd>"; }).join("");
      var subs = n.kids.map(function (k) { return '<button class="card" data-cab="' + k.id + '" style="display:flex;gap:10px;align-items:center;cursor:pointer;border:0;text-align:left;color:var(--ink)"><div class="ico">' + svgI(I.folder, 17) + '</div><div style="flex:1;min-width:0"><b>' + esc(k.name) + '</b><div class="hint" style="margin:0">' + esc(k.level) + " · " + DH.fmt(countDocs(k)) + " belge</div></div></button>"; }).join("");
      var docs = allDocs(n).map(function (id) { return DH.doc(id); }).filter(Boolean);
      var isContract = n.level === "Sözleşme";
      var acl = [["Hukuk (EN-HK, TX-HK)", "Birim", "Görüntüle, Klasör oluştur, Belge ekle, Yetki yönet", "Kabinetten devralındı"], ["Birim yöneticisi", "Rol", "Görüntüle, Belge ekle", "Kabinetten devralındı"], ["Sözleşmenin sorumlu birimi", "Dinamik", "Görüntüle, Belge ekle", isContract ? "Bu klasörde tanımlı" : "Şablondan"], ["Denetçi", "Rol", "Görüntüle", "Kabinetten devralındı"]];
      return DH.head({ title: "Kabinetler", lead: "Belgeleri şablonla kurulan klasör yapısında yönetin. SAP'den gelen belgeler, indeks kuralına göre ilgili klasörde otomatik görünür; DocHub'a doğrudan da belge eklenebilir.", tech: "Özel sayfa · ZDH_FOLDER + ZDH_FOLDER_DOC",
        acts: '<button class="btn" data-go="cabtpl">' + svgI(I.grid, 16) + 'Şablonlar</button><button class="btn pri" data-toast="Yeni kabinet: şablon seçin">' + svgI(I.plus, 16) + "Yeni kabinet</button>" }) +
        '<div class="gside" style="grid-template-columns:320px minmax(0,1fr)"><div class="card" style="padding:10px"><div class="field" style="margin-bottom:8px"><input id="cabQ" placeholder="Klasörde ara" aria-label="Klasörde ara"></div><div class="tree">' + D.cabinets.map(function (c) { return treeHtml(c, 0); }).join("") + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="crumb" style="margin-bottom:8px">' + crumbs + '</div><div class="ch"><h2 style="font-size:19px;font-family:var(--font-display)" translate="no">' + esc(n.name) + '</h2><span class="chip acc">' + esc(n.level) + '</span><span class="chip">Şablon: ' + esc(tplName) + "</span></div>" +
        '<div class="toolbar" style="margin-top:6px"><button class="btn sm pri" data-go="upload">' + svgI(I.upload, 15) + 'Buraya yükle</button><button class="btn sm" data-toast="Yeni alt klasör (şablon düzeyine göre)">' + svgI(I.plus, 15) + 'Alt klasör</button><button class="btn sm" id="cabShare">' + svgI(I.share, 15) + 'Paylaş</button><button class="btn sm" data-toast="Bu klasörü takip ediyorsunuz: yeni belge ve değişiklikler e-posta ile gelir">' + svgI(I.star, 15) + 'Takip et</button><button class="btn sm" data-toast="Klasör ZIP olarak hazırlanıyor">' + svgI(I.download, 15) + 'İndir</button><button class="btn sm ghost" data-toast="Klasör taşındı">Taşı</button></div>' +
        (meta ? '<dl class="kv" style="margin-top:14px">' + meta + "</dl>" : "") +
        (isContract ? '<div class="assume" style="margin-top:12px;background:var(--accent-soft);border-color:#B8D8FF;color:var(--accent-ink)">' + svgI(I.link, 18) + "<div><b>Otomatik bağlantı kuralı</b> · <span>İndeksinde bu sözleşme numarası olan SAP belgeleri (fatura, sipariş eki) bu klasörde de listelenir. Belge tek kopyadır, iki yerde görünür.</span></div></div>" : "") + "</div>" +
        (subs ? '<div class="grid3">' + subs + "</div>" : "") +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Belgeler (' + docs.length + ')</h2><span class="hint" style="margin:0">Alt klasörler dahil</span></div><div class="tw"><table class="t"><thead><tr><th>Belge</th><th>Tür</th><th>Klasör</th><th>Kaynak</th><th>Tarih</th><th>Durum</th></tr></thead><tbody>' +
        (docs.map(function (d) { return '<tr class="click" data-go="doc-' + d.no + '"><td><b translate="no">' + esc(d.title) + '</b><div class="sub mono" translate="no">' + esc(d.id) + "</div></td><td>" + esc(DH.dtype(d.type).name) + '</td><td translate="no">' + esc((DH.cabPathOf(d.id) || "").split(" / ").pop()) + "</td><td>" + (d.type === "ZFI_INV" ? '<span class="chip">SAP · ' + d.obj + "</span>" : '<span class="chip acc">DocHub</span>') + "</td><td>" + esc(d.date) + "</td><td>" + DH.pill(d.status) + "</td></tr>"; }).join("") || '<tr><td colspan="6" style="padding:24px;text-align:center;color:var(--muted)">Bu klasörde belge yok. “Buraya yükle” ile ekleyin ya da dosyaları sürükleyin.</td></tr>') + "</tbody></table></div></div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Klasör yetkileri</h2><label style="display:flex;gap:6px;align-items:center;font-size:13px"><input type="checkbox" checked id="cabInh"> <span>Üst klasörden devral</span></label><button class="btn sm" data-toast="Yetki ekleme penceresi">' + svgI(I.plus, 15) + "Ekle</button></div>" +
        '<div class="tw"><table class="t"><thead><tr><th>Kim</th><th>Tür</th><th>İzinler</th><th>Kaynak</th></tr></thead><tbody>' + acl.map(function (a) { return "<tr><td><b>" + esc(a[0]) + "</b></td><td>" + esc(a[1]) + '</td><td><div class="chips">' + a[2].split(", ").map(function (x) { return '<span class="chip">' + esc(x) + "</span>"; }).join("") + '</div></td><td class="sub">' + esc(a[3]) + "</td></tr>"; }).join("") + "</tbody></table></div></div></div></div>" +
        DH.noteBox("cabinets", "Kabinetler");
    },
    after: function () {
      document.querySelectorAll("[data-cab]").forEach(function (b) { b.addEventListener("click", function (e) {
        var id = b.getAttribute("data-cab"); if (e.target.closest("[data-tog]")) { open[id] = !open[id]; } else { cabSel = id; open[id] = 1; var f = findNode(id); f.path.forEach(function (p) { open[p.id] = 1; }); }
        DH.render(); }); });
      document.getElementById("cabShare").addEventListener("click", function () { var f = findNode(cabSel); DH.shareModal({ title: f.node.name, id: "", folder: true }); });
      document.getElementById("cabQ").addEventListener("keydown", function (e) { if (e.key === "Enter") { DH.searchQ = e.target.value; DH.go("explorer"); } });
    }
  };

  // ================================================================ KABİNET ŞABLONLARI
  var tplSel = "K1", lvlSel = 2;
  S.cabtpl = {
    render: function () {
      var t = D.cabTemplates.filter(function (x) { return x.id === tplSel; })[0]; if (lvlSel >= t.levels.length) lvlSel = t.levels.length - 1;
      var L = t.levels[lvlSel];
      var left = D.cabTemplates.map(function (x) { return '<button data-tpl="' + x.id + '"' + (x.id === tplSel ? ' aria-current="true"' : "") + ">" + svgI(I.grid, 15) + "<span>" + esc(x.name) + '</span><span class="c">' + DH.fmt(x.folders) + "</span></button>"; }).join("");
      var chain = t.levels.map(function (l, i) { return (i ? '<span style="color:var(--muted);font-size:18px" aria-hidden="true">›</span>' : "") + '<button data-lvl="' + i + '" class="card" style="cursor:pointer;border:0;padding:12px 14px;text-align:left;color:var(--ink);min-width:150px;' + (i === lvlSel ? "box-shadow:0 0 0 2px var(--accent)" : "") + '"><div class="hint" style="margin:0">Düzey ' + (i + 1) + "</div><b>" + esc(l.name) + '</b><div class="hint mono" style="margin:4px 0 0" translate="no">' + esc(l.pattern) + "</div></button>"; }).join("") +
        '<button class="btn sm" data-toast="Yeni düzey eklendi">' + svgI(I.plus, 14) + "Düzey ekle</button>";
      var auto = L.auto ? '<div class="field full"><label>Otomatik oluşturulan alt klasörler</label><div class="chips">' + L.auto.map(function (a) { var ty = t.subTypes[a]; return '<span class="chip acc">' + svgI(I.folder, 12) + esc(a) + (ty ? ' <span class="mono" style="color:var(--muted)" translate="no">' + ty.join(", ") + "</span>" : "") + "</span>"; }).join("") + '<button class="chip" data-toast="Alt klasör eklendi">+</button></div><span class="help">Bu düzeyde klasör açılınca alt klasörler de açılır. Parantezdeki belge türleri o klasöre yüklenebilir.</span></div>' : "";
      // önizleme ağacı
      var ex = { "Şirket": "Namuna Enerji (2000)", "İl": "Toshkent", "Sözleşme": "SZL-2026-0141 · Toshkent Energo Servis", "Sektör": "İnşaat", "Birim": "İnsan kaynakları", "Personel": "00003156 · Akmal Qodirov", "Proje": "IN-2026-TSH-07 · Yunusobod Residence", "Faz": "Faz 2 · Kaba inşaat", "Müşteri": "200245 · Buxoro Invest", "Yıl": "2026" };
      var prev = '<div class="tree" translate="no">' + '<div style="padding:6px 8px;display:flex;gap:8px;align-items:center">' + svgI(I.cabinet, 15) + "<b>" + esc(t.name) + "</b></div>" + t.levels.map(function (l, i) { return '<div style="padding:5px 8px 5px ' + (24 + i * 18) + 'px;display:flex;gap:8px;align-items:center">' + svgI(I.folder, 14) + esc(ex[l.name] || l.name) + "</div>"; }).join("") +
        (t.levels[t.levels.length - 1].auto || []).map(function (a) { return '<div style="padding:4px 8px 4px ' + (24 + t.levels.length * 18) + 'px;display:flex;gap:8px;align-items:center;color:var(--muted)">' + svgI(I.folder, 13) + esc(a) + "</div>"; }).join("") + "</div>";
      return DH.head({ title: "Kabinet şablonları", lead: "Klasör yapısını sıfırdan kurun: düzeyleri, her düzeyin klasör adı kalıbını, üst verisini, izin verilen belge türlerini ve otomatik alt klasörleri tanımlayın. Düzey sayısı sınırsızdır.", tech: "Özel sayfa · ZDH_CAB_TPL / ZDH_CAB_LVL",
        acts: '<button class="btn" data-toast="Şablon kopyalandı">Kopyala</button><button class="btn" data-toast="Doğrulama: sorun yok">Doğrula</button><button class="btn pri" data-toast="Şablon yayınlandı. Mevcut klasörler korunur, yeni klasörler yeni kurala göre açılır.">Yayınla</button>' }) +
        '<div class="gside"><div class="card"><div class="tree">' + left + '</div><button class="btn sm" style="margin-top:10px;width:100%;justify-content:center" data-toast="Boş şablon oluşturuldu">' + svgI(I.plus, 14) + "Yeni şablon</button></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2>' + esc(t.name) + '</h2><span class="chip">' + DH.fmt(t.folders) + ' klasör</span></div><p class="hint">' + esc(t.desc) + '</p><div class="toolbar" style="gap:10px;align-items:stretch;overflow-x:auto;padding:4px">' + chain + "</div></div>" +
        '<div class="g21" style="align-items:start"><div class="card" style="display:flex;flex-direction:column;gap:14px"><h2>Düzey ' + (lvlSel + 1) + ": " + esc(L.name) + '</h2><div class="form">' +
        '<div class="field"><label for="lvN">Düzey adı</label><input id="lvN" value="' + esc(L.name) + '"></div><div class="field"><label for="lvP">Klasör adı kalıbı</label><input id="lvP" class="mono" value="' + esc(L.pattern) + '"><span class="help">Süslü parantez içinde üst veri alanları</span></div>' +
        '<div class="field full"><label>Üst veri alanları</label><div class="chips">' + L.meta.map(function (m) { return '<span class="chip">' + esc(m) + "</span>"; }).join("") + '<button class="chip" data-toast="Alan eklendi">+</button></div></div>' +
        sel("lvS", "Klasör nasıl açılır", [["man", "Elle"], ["sap", "SAP'de kayıt oluşunca otomatik"], ["both", "İkisi de"]], /SAP/.test(L.src) ? "sap" : "man") + '<div class="field"><label>Veri kaynağı</label><input readonly value="' + esc(L.src) + '"></div>' +
        auto + '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox"' + (L.inherit ? " checked" : "") + '> <span>Yetkiler üst düzeyden devralınır</span></label>' +
        '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox"' + (L.name === "Sözleşme" ? " checked" : "") + '> <span>Bu düzeyin sorumlu birimine otomatik yetki ver (dinamik yetki)</span></label>' +
        '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox"' + (L.name === "Sözleşme" ? " checked" : "") + '> <span>İndeksi eşleşen SAP belgelerini bu klasörde göster (ör. Sözleşme no)</span></label></div></div>' +
        '<div class="card"><h2>Önizleme</h2><p class="hint">Örnek değerlerle oluşacak yapı</p>' + prev + "</div></div></div></div>" +
        DH.noteBox("cabtpl", "Kabinet şablonları");
    },
    after: function () {
      document.querySelectorAll("[data-tpl]").forEach(function (b) { b.addEventListener("click", function () { tplSel = b.getAttribute("data-tpl"); lvlSel = 0; DH.render(); }); });
      document.querySelectorAll("[data-lvl]").forEach(function (b) { b.addEventListener("click", function () { lvlSel = +b.getAttribute("data-lvl"); DH.render(); }); });
    }
  };

  // ================================================================ GELEN-GİDEN EVRAK
  var senders = ["Toshkent shahar hokimligi", "Soliq qo'mitasi", "Navoi Metall", "Chilonzor Qurilish", "Markaziy bank", "Buxoro Invest", "Samarqand Kabel"];
  var subjects = ["Vergi incelemesi bilgi talebi", "Sözleşme ek protokolü", "Fiyat güncellemesi bildirimi", "İhale davet mektubu", "Ödeme hatırlatması", "Ruhsat yenileme", "Teminat mektubu iadesi"];
  var rtypes = ["Resmî yazı", "Dilekçe", "Tebligat", "Teklif", "Fatura"], chans = ["Kargo", "Elden", "E-posta", "Kurye"];
  var rstat = ["Kaydedildi", "Havale edildi", "Cevap bekliyor", "Cevaplandı", "Kapatıldı", "Süresi geçti"];
  D.registry = [];
  for (var i = 0; i < 16; i++) {
    var inc = i % 3 !== 2, day = 3 - Math.floor(i / 3);
    D.registry.push({ id: (inc ? "GLN" : "GDN") + "-2026-00" + (4530 - i), dir: inc ? "in" : "out", date: (day > 0 ? "0" + day : "2" + (9 + day)) + "." + (day > 0 ? "12" : "11") + ".2026", party: senders[i % senders.length], extNo: inc ? "№ " + (1200 + i * 37) + "/" + (10 + i) : "", subj: subjects[i % subjects.length],
      type: rtypes[i % rtypes.length], ch: chans[i % chans.length], unit: ["EN-HK", "HQ-FN", "EN-SA", "IN-SL", "TX-HK"][i % 5], who: ["U08", "U07", "U04", "U05", "U08"][i % 5], due: inc ? (10 + i % 15) + ".12.2026" : "", status: inc ? rstat[i % rstat.length] : (i % 2 ? "Gönderildi" : "Onay bekliyor"), conf: i % 5 === 1 ? "Gizli" : "Kuruma özel", att: 1 + i % 4, ref: !inc ? "GLN-2026-00" + (4531 - i) : "" });
  }
  var regTab = "in", regSel = D.registry[0].id;
  S.evrak = {
    render: function () {
      var list = D.registry.filter(function (r) { return regTab === "all" || r.dir === regTab; });
      var r = D.registry.filter(function (x) { return x.id === regSel; })[0] || list[0]; regSel = r.id;
      var rows = list.map(function (x) { return '<tr class="click' + (x.id === regSel ? " sel" : "") + '" data-reg="' + x.id + '"><td><b class="mono" translate="no">' + x.id + '</b><div class="sub">' + esc(x.date) + "</div></td><td><span translate=\"no\">" + esc(x.party) + "</span><div class=\"sub\">" + esc(x.subj) + "</div></td><td>" + esc(x.type) + '<div class="sub">' + esc(x.ch) + "</div></td><td>" + esc(DH.orgPath(x.unit)) + "</td><td>" + esc(x.due || "—") + "</td><td>" + DH.pill(x.status) + (x.conf === "Gizli" ? ' <span class="pill p-violet">' + esc(x.conf) + "</span>" : "") + "</td></tr>"; }).join("");
      var hv = [["Kaydedildi", "Jasur Ergashev · evrak birimi · " + r.date + " 09:10", "ok"], ["Havale edildi", DH.orgPath(r.unit) + " · " + DH.user(r.who).name, "ok"], ["Cevap hazırlanıyor", "Son tarih: " + (r.due || "—"), r.status === "Cevaplandı" || r.status === "Kapatıldı" ? "ok" : "cur"], ["Giden evrak ile cevaplandı", r.status === "Cevaplandı" ? "GDN-2026-004522" : "", r.status === "Cevaplandı" ? "ok" : "todo"], ["Kapatıldı ve kabinete dosyalandı", "", r.status === "Kapatıldı" ? "ok" : "todo"]];
      return DH.head({ title: "Gelen-giden evrak", lead: "Kurumlara gelen ve giden resmî yazışmaları kaydedin, numara verin, birime havale edin, cevap süresini izleyin ve ilgili kabinete dosyalayın.", tech: "Özel sayfa · ZDH_REG + akış WF05/WF06",
        acts: '<button class="btn" data-toast="Barkod etiketi yazıcıya gönderildi">' + svgI(I.scan, 16) + 'Barkod etiketi</button><button class="btn" id="rgOut">' + svgI(I.send, 16) + 'Giden evrak</button><button class="btn pri" id="rgNew">' + svgI(I.inbox2, 16) + "Gelen evrak kaydet</button>" }) +
        '<div class="grid4">' + DH.kpi({ l: "Bugün gelen", v: "18", n: "Dün: 23" }) + DH.kpi({ l: "Cevap bekleyen", v: "42", n: "Bu hafta dolan: 11", cls: "v-warn" }) + DH.kpi({ l: "Süresi geçen", v: "6", n: "En eski: 9 gün", cls: "v-bad" }) + DH.kpi({ l: "Bu ay giden", v: "214", n: "Onay bekleyen: 9" }) + "</div>" +
        '<div class="g21" style="align-items:start"><div class="card flush">' + DH.tabs("rgTabs", [["in", "Gelen"], ["out", "Giden"], ["all", "Tümü"]], regTab) + '<div class="tw"><table class="t"><thead><tr><th>Evrak no</th><th>Kurum / konu</th><th>Tür / kanal</th><th>Havale</th><th>Cevap süresi</th><th>Durum</th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2 class="mono" translate="no">' + r.id + "</h2>" + DH.pill(r.status) + '</div><dl class="kv"><dt>' + (r.dir === "in" ? "Gönderen" : "Alıcı") + '</dt><dd translate="no">' + esc(r.party) + "</dd>" + (r.extNo ? '<dt>Gönderen sayısı</dt><dd translate="no">' + esc(r.extNo) + "</dd>" : "") + "<dt>Konu</dt><dd>" + esc(r.subj) + "</dd><dt>Tür</dt><dd>" + esc(r.type) + " · " + esc(r.ch) + "</dd><dt>Gizlilik</dt><dd>" + esc(r.conf) + "</dd><dt>Ek</dt><dd>" + r.att + " dosya</dd>" + (r.ref ? '<dt>İlgi</dt><dd class="mono" translate="no">' + r.ref + "</dd>" : "") + '<dt>Kabinet</dt><dd>Gelen-giden evrak / 2026 / Aralık</dd></dl>' +
        '<div class="toolbar" style="margin-top:12px"><button class="btn sm pri" data-toast="Havale penceresi: birim ve kişi seçin">Havale et</button><button class="btn sm" id="rgReply">' + svgI(I.send, 14) + 'Cevap yaz</button><button class="btn sm" id="rgShare">' + svgI(I.mail, 14) + 'E-posta ile gönder</button><button class="btn sm ghost" data-toast="Kabinete dosyalandı: Sözleşmeler / … / Yazışmalar">Kabinete dosyala</button></div></div>' +
        '<div class="card"><h2>Havale ve cevap</h2>' + '<div class="tl">' + hv.map(function (s, i) { return '<div class="s ' + (s[2] === "ok" ? "" : s[2]) + '"><div class="d"><i></i>' + (i < hv.length - 1 ? "<u></u>" : "") + '</div><div class="b"><b>' + esc(s[0]) + '</b><span translate="no">' + esc(s[1]) + "</span></div></div>"; }).join("") + "</div></div></div></div>" +
        '<div class="card" id="rgForm" style="display:flex;flex-direction:column;gap:14px"><div class="ch"><h2>Yeni gelen evrak</h2><span class="chip mono" translate="no">GLN-2026-004531</span><span class="hint" style="margin:0">Numara kaydedince kesinleşir</span></div><div class="form">' +
        '<div class="field"><label for="rgS">Gönderen kurum <span class="req">*</span></label><input id="rgS" placeholder="Kurum veya kişi"></div><div class="field"><label for="rgX">Gönderen sayısı ve tarihi</label><input id="rgX" placeholder="№ 1234/56 · 02.12.2026"></div>' +
        '<div class="field full"><label for="rgK">Konu <span class="req">*</span></label><input id="rgK"></div>' + sel("rgT", "Evrak türü", rtypes.map(function (x) { return [x, x]; }), "Resmî yazı") + sel("rgC", "Geliş kanalı", chans.map(function (x) { return [x, x]; }), "Kargo") +
        sel("rgU", "Havale edilecek birim", D.units.map(function (u) { return [u.id, DH.orgPath(u.id)]; }), "EN-HK") + sel("rgG", "Gizlilik", [["1", "Genel"], ["2", "Kuruma özel"], ["3", "Gizli"], ["4", "Çok gizli"]], "2") +
        '<div class="field"><label for="rgD">Cevap süresi</label><select id="rgD">' + [["", "Cevap gerekmez"], ["3", "3 iş günü"], ["10", "10 iş günü"], ["30", "30 gün"]].map(function (o) { return opt(o[0], o[1], o[0] === "10"); }).join("") + '</select></div><div class="field"><label for="rgF">Kabinet klasörü</label><input id="rgF" value="Gelen-giden evrak / 2026 / Aralık"></div>' +
        '<div class="field full"><label>Dosyalar</label><div class="drop" style="padding:16px">' + svgI(I.upload, 22) + "<span>Taranmış yazıyı ve eklerini bırakın</span></div></div></div>" +
        '<div class="toolbar"><label style="display:flex;gap:6px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Kaydedince barkod etiketi yazdır</span></label><span class="spacer"></span><button class="btn" data-toast="Taslak kaydedildi">Taslak</button><button class="btn pri" data-toast="GLN-2026-004531 kaydedildi ve Hukuk birimine havale edildi">Kaydet ve havale et</button></div></div>' +
        DH.noteBox("evrak", "Gelen-giden evrak");
    },
    after: function () {
      document.querySelectorAll("[data-reg]").forEach(function (b) { b.addEventListener("click", function () { regSel = b.getAttribute("data-reg"); DH.render(); }); });
      document.querySelectorAll("#rgTabs [data-tab]").forEach(function (b) { b.addEventListener("click", function () { regTab = b.getAttribute("data-tab"); regSel = null; DH.render(); }); });
      document.getElementById("rgNew").addEventListener("click", function () { var f = document.getElementById("rgForm"); f.scrollIntoView({ behavior: "smooth" }); document.getElementById("rgS").focus({ preventScroll: true }); });
      document.getElementById("rgOut").addEventListener("click", function () { DH.toast("Giden evrak: şablondan yazı oluştur, onaya gönder, numara al"); });
      document.getElementById("rgReply").addEventListener("click", function () { DH.toast("Giden evrak taslağı açıldı, ilgi: " + regSel); });
      document.getElementById("rgShare").addEventListener("click", function () { var r = D.registry.filter(function (x) { return x.id === regSel; })[0]; DH.shareModal({ title: r.id + " · " + r.subj, id: r.id }); });
    }
  };

  // ================================================================ PAYLAŞIM PENCERESİ (e-posta + süreli bağlantı)
  DH.shareModal = function (o) {
    var tab = "mail";
    var m = DH.modal('<div class="toolbar"><h3 style="flex:1">Paylaş</h3><button class="btn sm ghost" data-close aria-label="Kapat">' + svgI(I.x, 16) + '</button></div><p class="hint" style="margin:0" translate="no">' + esc(o.title) + "</p>" +
      DH.tabs("shTabs", [["mail", "E-posta ile gönder"], ["link", "Süreli bağlantı"], ["int", "Kişi ile paylaş"]], tab) + '<div id="shBody"></div>');
    function body() {
      var b = m.querySelector("#shBody"), h;
      if (tab === "mail") h = '<div class="form" style="margin-top:12px"><div class="field full"><label for="shTo">Alıcılar</label><input id="shTo" value="legal@navoimetall.uz; " placeholder="E-posta adresleri, noktalı virgülle"><span class="help">Dış adreslere gönderim rol izninize bağlıdır (Paylaşım izinleri).</span></div>' +
        '<div class="field full"><label for="shSu">Konu</label><input id="shSu" value="' + esc(o.title) + '"></div><div class="field full"><label for="shMs">Mesaj</label><textarea id="shMs">Sayın ilgili, belge ekte bilginize sunulur.</textarea></div>' +
        '<div class="field"><label for="shHow">Gönderim şekli</label><select id="shHow"><option value="link">Süreli bağlantı (önerilen)</option><option value="att">Dosya eki</option></select></div><div class="field"><label for="shExp">Bağlantı süresi</label><select id="shExp"><option>24 saat</option><option selected>7 gün</option><option>30 gün</option></select></div>' +
        '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked> <span>Filigran ekle (alıcı adresi, tarih)</span></label><label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox"> <span>Okunduğunda bana bildir</span></label></div>' +
        '<div class="row" style="margin-top:12px"><button class="btn" data-close>Vazgeç</button><button class="btn pri" id="shSend">' + svgI(I.send, 15) + "Gönder</button></div>";
      else if (tab === "link") h = '<div class="form" style="margin-top:12px"><div class="field"><label for="lkP">İzin</label><select id="lkP"><option>Yalnız görüntüle (tarayıcıda)</option><option>Görüntüle ve indir</option></select></div><div class="field"><label for="lkE">Geçerlilik</label><select id="lkE"><option>1 saat</option><option>24 saat</option><option selected>7 gün</option><option>Özel tarih</option></select></div>' +
        '<div class="field"><label for="lkPw">Parola</label><input id="lkPw" type="text" value="" placeholder="İsteğe bağlı"></div><div class="field"><label for="lkN">Görüntüleme sınırı</label><input id="lkN" value="10"></div>' +
        '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked> <span>Filigran ve ekran görüntüsü uyarısı</span></label><label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked> <span>Bağlantı yalnız kurum dışı e-posta doğrulamasıyla açılsın (tek kullanımlık kod)</span></label></div>' +
        '<div id="lkOut"></div><div class="row" style="margin-top:12px"><button class="btn" data-close>Kapat</button><button class="btn pri" id="lkGo">' + svgI(I.link, 15) + "Bağlantı oluştur</button></div>";
      else h = '<div class="form" style="margin-top:12px"><div class="field full"><label for="inU">Kişi, birim veya rol</label><select id="inU">' + D.users.map(function (u) { return opt(u.id, u.name + " · " + DH.orgPath(u.unit), u.id === "U07"); }).join("") + '</select></div>' +
        '<div class="field"><label for="inP">İzin</label><select id="inP"><option>Görüntüle</option><option>Görüntüle ve indir</option><option>Düzenle</option></select></div><div class="field"><label for="inE">Bitiş</label><input id="inE" value="31.12.2026"></div></div><p class="hint">Belgeye özel erişim, rol yetkisine ek olarak verilir ve süresi dolunca kalkar.</p>' +
        '<div class="row"><button class="btn" data-close>Vazgeç</button><button class="btn pri" id="inGo">Paylaş</button></div>';
      b.innerHTML = h; DH.translateDom(b);
      m.querySelectorAll("#shTabs [data-tab]").forEach(function (t) { t.setAttribute("aria-selected", String(t.getAttribute("data-tab") === tab)); });
      var s = b.querySelector("#shSend"); if (s) s.addEventListener("click", function () { m.remove(); DH.toast("E-posta gönderildi (prototip): 1 alıcı, bağlantı 7 gün geçerli"); });
      var g = b.querySelector("#lkGo"); if (g) g.addEventListener("click", function () { var url = "https://dochub.namuna.uz/s/7KQ2-M9XA"; var out = b.querySelector("#lkOut"); out.innerHTML = '<div class="assume" style="margin-top:12px;background:var(--good-soft);border-color:#CDE6B5;color:var(--good)"><div style="flex:1;min-width:0"><b>' + esc(T("Bağlantı hazır")) + '</b><div class="mono" id="lkUrl" style="overflow-wrap:anywhere;color:var(--ink)">' + url + '</div><span class="hint">' + esc(T("7 gün geçerli · en çok 10 görüntüleme · tüm açılışlar günlüğe yazılır")) + '</span></div><button class="btn sm" id="lkCp">' + esc(T("Kopyala")) + "</button></div>"; out.querySelector("#lkCp").addEventListener("click", function () { DH.copyText(url, out.querySelector("#lkUrl")); }); });
      var ig = b.querySelector("#inGo"); if (ig) ig.addEventListener("click", function () { m.remove(); DH.toast("Paylaşıldı, kişiye bildirim gitti"); });
    }
    m.querySelectorAll("#shTabs [data-tab]").forEach(function (t) { t.addEventListener("click", function () { tab = t.getAttribute("data-tab"); body(); }); });
    body();
  };

  // ================================================================ PAYLAŞIMLAR
  D.shares = [
    ["DOC-2026-004751", "legal@navoimetall.uz", "Dış e-posta", "Yalnız görüntüle", "10.12.2026", true, 6, "Aktif"],
    ["SZL-2026-0141 (klasör)", "audit@kpmg-example.uz", "Süreli bağlantı", "Görüntüle ve indir", "05.12.2026", true, 14, "Aktif"],
    ["DOC-2026-004748", "Sergey Ivanov", "İç kullanıcı", "Görüntüle", "31.12.2026", false, 3, "Aktif"],
    ["GLN-2026-004529", "info@buxoroinvest.uz", "Dış e-posta", "Yalnız görüntüle", "04.12.2026", false, 1, "Aktif"],
    ["DOC-2026-004733", "Herkes (bağlantıya sahip)", "Süreli bağlantı", "Yalnız görüntüle", "28.11.2026", true, 10, "Süresi doldu"],
    ["DOC-2026-004720", "tender@samarqandkabel.uz", "Dış e-posta", "Görüntüle ve indir", "20.11.2026", false, 0, "İptal edildi"]
  ];
  S.shares = {
    render: function () {
      return DH.head({ title: "Paylaşımlar", lead: "E-posta ile gönderilen belgeler, süreli bağlantılar ve kişiye özel paylaşımlar. Bir bağlantıyı istediğiniz an iptal edebilirsiniz.", tech: "Fiori Elements liste raporu · ZDH_SHARE + açılış günlüğü" }) +
        '<div class="grid4">' + DH.kpi({ l: "Etkin bağlantı", v: "37", n: "Dış alıcı: 21" }) + DH.kpi({ l: "24 saatte dolacak", v: "4", n: "Uzatma isteği: 1", cls: "v-warn" }) + DH.kpi({ l: "Bu hafta açılış", v: "268", n: "Farklı alıcı: 44" }) + DH.kpi({ l: "Engellenen açılış", v: "3", n: "Parola veya süre", cls: "v-bad" }) + "</div>" +
        '<div class="g21" style="align-items:start"><div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Belge / klasör</th><th>Alıcı</th><th>Tür</th><th>İzin</th><th>Bitiş</th><th class="num">Açılış</th><th>Durum</th><th></th></tr></thead><tbody>' +
        D.shares.map(function (s) { return '<tr><td class="mono" translate="no">' + esc(s[0]) + '</td><td translate="no">' + esc(s[1]) + "</td><td>" + esc(s[2]) + "</td><td>" + esc(s[3]) + (s[5] ? " · " + svgI(I.lock, 12) : "") + "</td><td>" + s[4] + '</td><td class="num">' + s[6] + "</td><td>" + DH.pill(s[7]) + "</td><td>" + (s[7] === "Aktif" ? '<button class="btn sm bad" data-toast="Bağlantı iptal edildi">İptal et</button>' : "") + "</td></tr>"; }).join("") + "</tbody></table></div></div>" +
        '<div class="card" style="display:flex;flex-direction:column;gap:10px"><h2>Dış paylaşım kuralları</h2><dl class="kv"><dt>En uzun süre</dt><dd>30 gün</dd><dt>Parolasız bağlantı</dt><dd>Yalnız “Genel” gizlilikte</dd><dt>Gizli belgeler</dt><dd>Dışarı paylaşılamaz</dd><dt>İzinli alan adları</dt><dd translate="no">*.uz, *.gov.uz</dd><dt>Onay</dt><dd>“Kuruma özel” dış paylaşım birim yöneticisi onayı ister</dd></dl><button class="btn sm" data-go="roles">Rol izinlerinde düzenle</button></div></div>' +
        DH.chartCard("sh-c", "Bağlantı açılışları", "Son 14 gün · iç ve dış alıcı", "s") + DH.noteBox("shares", "Paylaşımlar");
    },
    after: function () {
      var d = []; for (var i = 14; i >= 1; i--) d.push(String(i));
      DH.chart("sh-c", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: DH.C.muted } }, grid: { left: 36, right: 14, top: 34, bottom: 24 }, xAxis: Object.assign({ type: "category", data: d.map(function (_, i) { return String(i + 1); }) }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "İç alıcı", type: "bar", stack: "s", data: d.map(function (_, i) { return 12 + (i * 7) % 11; }) }, { name: "Dış alıcı", type: "bar", stack: "s", data: d.map(function (_, i) { return 4 + (i * 5) % 9; }), itemStyle: { color: DH.C.violet } }] });
    }
  };

  // ================================================================ ÇÖP KUTUSU
  S.trash = {
    render: function () {
      var rows = D.docs.slice(30, 36).map(function (d, i) { return '<tr><td><b translate="no">' + esc(d.title) + '</b><div class="sub mono" translate="no">' + d.id + "</div></td><td>" + esc(DH.dtype(d.type).name) + '</td><td translate="no">' + esc(DH.user(d.owner).name) + "</td><td>0" + (1 + i) + '.12.2026</td><td class="num">' + (29 - i * 4) + ' gün</td><td><button class="btn sm" data-toast="Belge geri yüklendi">Geri yükle</button></td></tr>'; }).join("");
      return DH.head({ title: "Çöp kutusu", lead: "Silinen belgeler 30 gün burada kalır, sonra imha onayına düşer. Saklama süresi dolmamış veya hukuki kilitli belgeler silinemez.", tech: "Fiori Elements liste raporu",
        acts: '<button class="btn bad" data-toast="Kalıcı silme için Arşiv yöneticisi onayı gerekir">Seçilenleri kalıcı sil</button>' }) +
        '<div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Belge</th><th>Tür</th><th>Silen</th><th>Silinme</th><th class="num">Kalan</th><th></th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" + DH.noteBox("trash", "Çöp kutusu");
    }
  };

  // ================================================================ ÖZELLİK HARİTASI (prototip şeridi)
  DH.features = function () {
    var F = [
      ["Belge yakalama", [["Sürükle-bırak ve çoklu yükleme", 1], ["SAP ArchiveLink ile otomatik gelen belgeler", 1], ["Barkodlu toplu tarama, geç arşivleme", 1], ["E-posta kutusundan içe aktarma", 0], ["Toplu içe aktarma (CSV + dosyalar)", 0], ["OCR ve otomatik indeks önerisi", 2], ["Mobil tarama", 2]]],
      ["Düzenleme ve sınıflandırma", [["Şablonlu kabinet ve klasör yapısı", 1], ["Belge türü ve indeks (üst veri) tanımları", 1], ["Aynı belgenin birden çok klasörde görünmesi", 1], ["Etiketler ve favoriler", 1], ["İlişkili belgeler", 1], ["Kayıtlı aramalar (sanal klasör)", 1]]],
      ["Arama", [["İndeks alanıyla koşullu arama", 1], ["Genel arama çubuğu", 1], ["Tam metin arama", 2], ["Filtre özetleri (faset)", 0]]],
      ["Sürüm ve iş birliği", [["Sürüm geçmişi ve karşılaştırma", 1], ["Online inceleme ve değişiklik izleme", 1], ["Ara sürüm (v0.x) ve nihai sürüm (v1.0)", 1], ["Belge takibi: şu an kimde, ne kadar süredir", 1], ["Teslim al / teslim et (kilitleme)", 1], ["Yorumlar ve @bahsetme", 1], ["Belge üzerinde işaretleme", 2], ["Office belgelerini tarayıcıda düzenleme", 2]]],
      ["Süreç", [["BPM akış tasarımcısı", 1], ["Görev kutusu, vekâlet, SLA", 1], ["Gelen-giden evrak ve havale", 1], ["Giden yazı şablonları", 0], ["Akış simülasyonu", 1]]],
      ["Paylaşım", [["E-posta ile gönderme", 1], ["Süreli, parolalı bağlantı", 1], ["Yalnız tarayıcıda görüntüleme", 1], ["Filigran", 1], ["Açılış günlüğü ve iptal", 1]]],
      ["Güvenlik ve uyum", [["Rol + sektör/birim kapsamı", 1], ["Klasör yetkisi ve devralma", 1], ["Alan düzeyinde kısıt", 1], ["Gizlilik seviyesi", 1], ["Denetim günlüğü", 1], ["Saklama ve imha, hukuki kilit", 1], ["Çöp kutusu", 1], ["E-imza", 2]]],
      ["Bildirim ve rapor", [["Klasör/belge takibi", 1], ["Süresi dolacak belge uyarıları", 1], ["ECharts raporları ve abonelik", 1], ["Outlook eklentisi", 2]]]
    ];
    var lab = { 1: ["Prototipte", "p-good"], 0: ["Birinci aşama", "p-info"], 2: ["Planlandı", "p-violet"] };
    DH.modal('<h3>Özellik haritası</h3><p class="hint" style="margin:0">Piyasadaki belge yönetim ürünlerinde yaygın olan özellikler ve bu projedeki yeri. İstemediğinizi çıkarmak ya da öne almak için ilgili ekranın talep kutusuna yazın.</p>' +
      '<div class="grid2">' + F.map(function (g) { return '<div class="card" style="padding:14px"><h2>' + esc(g[0]) + '</h2><div class="list">' + g[1].map(function (x) { return '<div class="it" style="padding:6px 0"><div class="tx"><span style="font-size:13px;color:var(--ink)">' + esc(x[0]) + '</span></div><span class="pill ' + lab[x[1]][1] + '">' + esc(lab[x[1]][0]) + "</span></div>"; }).join("") + "</div></div>"; }).join("") + '</div><div class="row"><button class="btn pri" data-close>Kapat</button></div>');
  };
})();
