/* DocHub prototip – ekranlar 1: giriş, panel, görevler, raporlar, gezgin, belge detayı, yükleme, depolar, belge türleri */
(function () {
  "use strict";
  var DH = window.DH, D = window.DHDATA, S = DH.screens, esc = DH.esc, I = DH.ICON, svgI = DH.svgI, T = DH.T;
  function opt(v, l, sel) { return '<option value="' + esc(v) + '"' + (sel ? " selected" : "") + ">" + esc(l) + "</option>"; }
  function sel(id, label, opts, val) { return '<div class="field"><label for="' + id + '">' + esc(label) + '</label><select id="' + id + '">' + opts.map(function (o) { return opt(o[0], o[1], o[0] === val); }).join("") + "</select></div>"; }
  DH.opt = opt; DH.sel = sel;
  var M12 = function () { return DH.months12(); };

  // ---------------------------------------------------------------- belge önizleme (sahte sayfa)
  DH.pageHtml = function (d, small) {
    var dt = DH.dtype(d.type), x = d.idx, body;
    if (d.type === "ZFI_INV") {
      var net = Math.round(x["Tutar"] / 1.12), vat = x["Tutar"] - net;
      body = '<div class="ph"><div><b>' + esc(x["Satıcı adı"]) + '</b><div>INN 30' + esc(x["Satıcı"]) + '7 · Toshkent</div></div><div style="text-align:right"><b>HISOB-FAKTURA</b><div>№ ' + esc(x["Fatura no"]) + "</div><div>" + esc(x["Fatura tarihi"]) + "</div></div></div>" +
        "<div>Xaridor: Namuna Holding · " + esc(DH.sector(DH.unit(d.unit).sector).name) + "</div>" +
        "<table><tr><th>Nomi</th><th>Miqdori</th><th style=\"text-align:right\">Summa</th></tr>" +
        "<tr><td>Texnik xizmat ko'rsatish</td><td>1</td><td style=\"text-align:right\">" + DH.fmt(net * 0.62) + "</td></tr>" +
        "<tr><td>Ehtiyot qismlar</td><td>14</td><td style=\"text-align:right\">" + DH.fmt(net * 0.38) + "</td></tr>" +
        "<tr><td>QQS 12%</td><td></td><td style=\"text-align:right\">" + DH.fmt(vat) + "</td></tr>" +
        "<tr><th>Jami</th><th></th><th style=\"text-align:right\">" + DH.fmt(x["Tutar"]) + " UZS</th></tr></table>" +
        '<div class="ln" style="width:80%"></div><div class="ln" style="width:65%"></div><div class="ln" style="width:72%"></div>' +
        (d.status === "İmzalı" || d.status === "Arşivlendi" ? '<div class="stamp">ARXIVLANDI<br>' + esc(d.date) + "</div>" : "");
    } else {
      var lines = ""; for (var i = 0; i < 9; i++) lines += '<div class="ln" style="width:' + (55 + (i * 37 % 40)) + '%"></div>';
      body = '<div class="ph"><div><b>' + esc(d.title.split(" · ")[0]) + "</b><div>" + esc(dt.objName) + " · " + esc(d.objKey) + '</div></div><div style="text-align:right"><b>' + esc(d.fmt) + "</b><div>" + esc(d.date) + "</div></div></div>" + lines +
        (d.type === "ZDM_DRW" ? '<svg viewBox="0 0 200 110" style="width:100%;border:1px solid #ccc;border-radius:4px"><rect x="20" y="15" width="160" height="80" fill="none" stroke="#1D2D3E"/><path d="M20 55h160M80 15v80M140 15v80" stroke="#8396A8" stroke-dasharray="3 3" fill="none"/><text x="24" y="28" font-size="8" fill="#1D2D3E">C-01</text></svg>' : "") +
        '<div class="ln" style="width:40%"></div>';
    }
    return '<div class="page" translate="no" aria-label="Belge önizlemesi">' + body + "</div>";
  };

  // ================================================================ GİRİŞ
  S.login = { render: function () {
    return '<div class="login"><div class="l"><div style="display:flex;gap:12px;align-items:center"><div class="logo" style="background:#0064D9">' + svgI(I.doc, 18) + '</div><b style="font-family:var(--font-display);font-size:18px">DocHub</b></div>' +
      "<div style=\"display:flex;flex-direction:column;gap:16px\"><h2>SAP içerik sunucusundaki tüm belgeler tek ekranda</h2><p>Belgeleri indeksleriyle arayın, onay akışlarını yönetin, kimin neyi gördüğünü sektör, birim ve kullanıcı düzeyinde belirleyin.</p></div>" +
      "<ul><li><b>1.284.530</b>arşivlenmiş belge</li><li><b>6</b>içerik deposu</li><li><b>4</b>dil: Türkçe, English, Русский, O'zbekcha</li><li><b>SAP SSO</b>kurumsal oturum ile giriş</li></ul></div>" +
      '<div class="r"><form id="loginForm"><h1 style="font-size:22px">Oturum aç</h1><p class="lead" style="font-size:13px">SAP kullanıcı adınızla giriş yapın.</p>' +
      '<div class="field"><label for="lgU">Kullanıcı</label><input id="lgU" value="DKARIMOV" autocomplete="username"></div>' +
      '<div class="field"><label for="lgP">Parola</label><input id="lgP" type="password" value="" autocomplete="current-password" placeholder="••••••••"></div>' +
      '<div class="field"><label for="lgL">Dil</label>' + DH.langSelect("lgL") + "</div>" +
      '<button class="btn pri" type="submit" style="height:40px;justify-content:center">Giriş yap</button><button class="btn" type="button" data-mode="app" style="height:40px;justify-content:center">Kurumsal oturum (SSO) ile devam et</button>' +
      '<p class="hint" style="margin:0">Özbekçe seçildiğinde SAP standart düğmeleri İngilizce görünür (SAP Özbekçe dil paketi sunmaz).</p></form></div></div>' +
      '<div style="padding:16px">' + DH.noteBox("login", "Giriş ekranı") + "</div>";
  } };
  document.addEventListener("submit", function (e) { if (e.target.id === "loginForm") { e.preventDefault(); try { sessionStorage.setItem("dh-mode", "app"); } catch (er) {} document.querySelector('[data-mode="app"]').click(); } });

  // ================================================================ GÖSTERGE PANELİ
  S.dash = {
    render: function () {
      var tasks = D.tasks.slice(0, 5).map(function (t) { var d = DH.doc(t.doc); return '<div class="it"><div class="ico ' + (t.due === "Gecikti" ? "b" : "w") + '">' + svgI(I.clock, 17) + '</div><div class="tx"><b>' + esc(t.step) + '</b><span translate="no">' + esc(d.id + " · " + d.title) + "</span></div>" + DH.pill(t.due === "Gecikti" ? "Gecikti" : t.pri) + ' <button class="btn sm" data-go="tasks">Aç</button></div>'; }).join("");
      var act = D.audit.slice(0, 6).map(function (a) { var u = DH.user(a.user); return '<div class="it"><div class="ico ' + (a.code === "!" ? "b" : "n") + '">' + svgI(a.code === "!" ? I.lock : a.code === "U" ? I.upload : a.code === "F" ? I.check : I.eye, 16) + '</div><div class="tx"><b><span translate="no">' + esc(u.name) + "</span> · " + esc(a.ev) + '</b><span><span translate="no">' + esc(a.target) + "</span> · " + esc(a.ch) + "</span></div><span class=\"hint\" style=\"margin:0\">" + esc(a.time.slice(11)) + "</span></div>"; }).join("");
      return DH.head({ title: "Gösterge paneli", lead: "İçerik sunucusundaki belge hacmi, depolama, onay akışları ve indeks kalitesi. Rakamlar SAP'den gece 02:00'de güncellenir; akış ve görev sayıları canlıdır.", tech: "Özel sayfa (UI5 + ECharts) · analitik CDS",
        acts: '<button class="btn" data-toast="Panel düzeni kaydedildi">Düzeni kaydet</button><button class="btn pri" data-go="upload">' + svgI(I.upload, 16) + "Belge yükle</button>" }) +
        '<div class="grid6">' +
        DH.kpi({ l: "Toplam belge", v: DH.fmt(1284530), n: "+38.920 bu ay", sp: "sp1", go: "explorer" }) +
        DH.kpi({ l: "Depolama", v: DH.fmt(2.41, 2) + " TB", n: "Doluluk: %68", sp: "sp2", go: "repos" }) +
        DH.kpi({ l: "Bu ay yüklenen", v: DH.fmt(38920), n: "Geçen aya göre: +%6,2", sp: "sp3", go: "reports" }) +
        DH.kpi({ l: "Bekleyen onay", v: "146", n: "Gecikmiş: 23", cls: "v-warn", sp: "sp4", go: "flows" }) +
        DH.kpi({ l: "SLA uyumu", v: "%" + DH.fmt(92.4, 1), n: "Hedef: %95", cls: "v-warn", sp: "sp5", go: "flows" }) +
        DH.kpi({ l: "İndeksi eksik", v: DH.fmt(1203), n: "Toplamın %0,09'u", cls: "v-bad", sp: "sp6", go: "doctypes" }) + "</div>" +
        '<div class="g21">' + DH.chartCard("c-in", "Aylık belge girişi", "Depo kırılımı · son 12 ay · bin belge", "l") + DH.chartCard("c-repo", "Depo bazında doluluk", "GB · toplam 2,41 TB", "l") + "</div>" +
        '<div class="grid3">' + DH.chartCard("c-sec", "Sektör ve belge türü", "Bin belge", "") + DH.chartCard("c-flow", "Akış durumu", "Açık akış örnekleri", "") + DH.chartCard("c-srv", "İçerik sunucusu yanıt süresi", "Son 24 saat · ms", "") + "</div>" +
        '<div class="grid2"><div class="card"><div class="ch"><h2>Bekleyen işlerim</h2><button class="btn sm ghost" data-go="tasks">Tümü</button></div><div class="list">' + tasks + '</div></div><div class="card"><div class="ch"><h2>Son etkinlik</h2><button class="btn sm ghost" data-go="audit">Denetim günlüğü</button></div><div class="list">' + act + "</div></div></div>" +
        DH.noteBox("dash", "Gösterge paneli");
    },
    after: function () {
      var C = DH.C;
      DH.spark("sp1", [1110, 1131, 1150, 1170, 1186, 1203, 1219, 1234, 1248, 1261, 1272, 1284], C.accent);
      DH.spark("sp2", [1.9, 1.95, 2.0, 2.05, 2.1, 2.14, 2.19, 2.24, 2.28, 2.32, 2.37, 2.41], C.violet);
      DH.spark("sp3", [29, 31, 33, 30, 34, 36, 32, 35, 37, 36, 36.6, 38.9], C.accent);
      DH.spark("sp4", [120, 131, 118, 140, 152, 139, 128, 133, 149, 160, 151, 146], C.warn);
      DH.spark("sp5", [94, 95.1, 93.8, 92, 91.4, 93.3, 94.2, 93.6, 92.1, 91.7, 92.8, 92.4], C.warn);
      DH.spark("sp6", [1800, 1720, 1650, 1600, 1510, 1490, 1420, 1380, 1330, 1290, 1240, 1203], C.bad);
      var repoSeries = [["Z1", [13.1, 13.6, 14.2, 13.4, 14.8, 15.2, 14.1, 14.9, 15.6, 15.3, 15.9, 16.4]], ["Z2", [3.1, 3.3, 3.5, 3.2, 3.6, 3.9, 3.4, 3.7, 3.9, 3.8, 4.0, 4.2]], ["Z3", [5.4, 5.6, 6.0, 5.5, 6.1, 6.3, 5.9, 6.2, 6.5, 6.4, 6.6, 6.9]], ["Z4", [1.6, 1.7, 2.4, 1.8, 1.9, 2.0, 1.7, 2.6, 2.1, 1.9, 2.0, 2.1]], ["Z5", [0.4, 0.5, 0.5, 0.4, 0.6, 0.6, 0.5, 0.6, 0.6, 0.7, 0.6, 0.7]], ["DM", [6.9, 7.1, 7.4, 7.0, 7.6, 7.9, 7.3, 7.8, 8.1, 7.9, 8.3, 8.6]]];
      DH.chart("c-in", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 40, right: 12, top: 36, bottom: 28 },
        xAxis: Object.assign({ type: "category", data: M12() }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: repoSeries.map(function (r) { return { name: r[0], type: "bar", stack: "a", data: r[1], barWidth: "55%", emphasis: { focus: "series" } }; }) });
      DH.chart("c-repo", { tooltip: Object.assign({ trigger: "item", formatter: function (p) { return p.marker + p.name + "<br><b>" + DH.fmt(p.value) + " GB</b> · %" + DH.fmt(p.percent, 1); } }, DH.TT), legend: { bottom: 0, textStyle: { color: C.muted } },
        series: [{ type: "pie", radius: ["48%", "72%"], center: ["50%", "44%"], itemStyle: { borderColor: "#fff", borderWidth: 2 }, label: { formatter: "{b}\n{c} GB", color: C.ink, fontSize: 11 },
          data: D.repos.map(function (r) { return { name: r.id + " · " + r.name, value: r.gb }; }) }] });
      var types = D.doctypes.map(function (t) { return t.name; });
      DH.chart("c-sec", { tooltip: Object.assign({ trigger: "axis", axisPointer: { type: "shadow" } }, DH.TT), grid: { left: 70, right: 14, top: 10, bottom: 24 },
        xAxis: Object.assign({ type: "value" }, DH.AX), yAxis: Object.assign({ type: "category", data: ["Merkez", "Lojistik", "Tekstil", "İnşaat", "Enerji"] }, DH.AX),
        series: types.map(function (t, i) { var base = [[30, 12, 61, 8, 9, 0, 0], [8, 2, 18, 41, 6, 0, 0], [5, 9, 14, 66, 3, 5, 0], [9, 3, 70, 22, 32, 2, 347], [10, 2, 49, 54, 12, 4, 0]]; return { name: t, type: "bar", stack: "s", data: base.map(function (row) { return row[i]; }) }; }) });
      DH.chart("c-flow", { tooltip: Object.assign({ trigger: "axis", axisPointer: { type: "shadow" } }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 10, right: 10, top: 34, bottom: 24, containLabel: true },
        xAxis: Object.assign({ type: "category", data: ["Fatura", "Sözleşme", "Personel"] }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "Zamanında", type: "bar", stack: "f", data: [64, 21, 20], itemStyle: { color: "#3BB27B" } }, { name: "Riskte", type: "bar", stack: "f", data: [11, 4, 2], itemStyle: { color: "#E9B10C" } }, { name: "Gecikmiş", type: "bar", stack: "f", data: [9, 6, 0], itemStyle: { color: C.bad, borderRadius: [4, 4, 0, 0] } }] });
      var hrs = []; for (var h = 0; h < 24; h++) hrs.push((h < 10 ? "0" : "") + h + ":00");
      function wave(b, a, s) { return hrs.map(function (_, i) { return Math.round(b + a * Math.max(0, Math.sin((i - 7) / 3.5)) + ((i * s) % 7)); }); }
      DH.chart("c-srv", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 36, right: 12, top: 34, bottom: 24 },
        xAxis: Object.assign({ type: "category", data: hrs, boundaryGap: false }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "CS-PRD-01", type: "line", smooth: true, symbol: "none", data: wave(30, 25, 3) }, { name: "CS-PRD-02", type: "line", smooth: true, symbol: "none", data: wave(42, 30, 5) }, { name: "CS-DR-01", type: "line", smooth: true, symbol: "none", data: wave(95, 60, 2), lineStyle: { type: "dashed" } }],
        visualMap: undefined });
    }
  };

  // ================================================================ GÖREVLERİM
  var curTask = "T1";
  S.tasks = {
    render: function () {
      var t = D.tasks.filter(function (x) { return x.id === curTask; })[0] || D.tasks[0];
      if (!t) return DH.head({ title: "Görevlerim" }) + '<div class="card"><p class="lead">Bekleyen göreviniz yok.</p></div>' + DH.noteBox("tasks", "Görevlerim");
      var d = DH.doc(t.doc), fl = D.flows.filter(function (f) { return f.id === t.flow; })[0], dt = DH.dtype(d.type);
      var list = D.tasks.map(function (x) { var dd = DH.doc(x.doc); return '<tr class="click' + (x.id === t.id ? " sel" : "") + '" data-task="' + x.id + '"><td><b>' + esc(x.step) + '</b><div class="sub" translate="no">' + esc(dd.id) + "</div></td><td>" + DH.pill(x.due === "Gecikti" ? "Gecikti" : x.pri) + '<div class="sub">' + esc(x.due) + "</div></td></tr>"; }).join("");
      var idx = dt.fields.slice(0, 6).map(function (f) { var v = d.idx[f.name]; return "<dt>" + esc(f.name) + "</dt><dd translate=\"no\">" + esc(typeof v === "number" ? DH.fmt(v) : v) + "</dd>"; }).join("");
      return DH.head({ title: "Görevlerim", lead: "Size ve vekâlet ettiğiniz kişilere atanan onay adımları. Karar verdiğinizde akış bir sonraki adıma geçer.", tech: "Özel sayfa · My Inbox benzeri",
        acts: '<button class="btn" data-toast="Vekâlet: 10–14 Aralık arası Murat Aydın">Vekâlet ver</button>' }) +
        '<div class="gside"><div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Görev</th><th>Süre</th></tr></thead><tbody>' + list + "</tbody></table></div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2>' + esc(t.step) + '</h2><span class="chip acc">' + esc(fl.name) + " · " + esc(fl.ver) + "</span></div>" +
        '<p class="hint"><span>Gönderen:</span> <span translate="no">' + esc(DH.user(t.from).name) + "</span> · <span>Bekleme: " + esc(t.age) + "</span> · <span>Son tarih: " + esc(t.due) + "</span></p>" +
        '<div class="grid2"><div class="preview" style="padding:12px">' + DH.pageHtml(d) + '</div><div style="display:flex;flex-direction:column;gap:12px;min-width:0"><div class="toolbar"><b translate="no">' + esc(d.id) + '</b><span class="spacer"></span><button class="btn sm" data-go="doc-' + d.no + '">Belgeyi aç</button>' + (t.flow === "WF02" ? '<button class="btn sm pri" data-go="review">İncelemeyi aç</button>' : "") + '</div>' +
        '<dl class="kv">' + idx + "</dl>" +
        '<div class="field"><label for="tkC">Açıklama</label><textarea id="tkC" placeholder="Kararınızın gerekçesi (reddet ve iade için zorunlu)"></textarea></div>' +
        '<div class="toolbar"><button class="btn good" data-dec="Onaylandı">' + svgI(I.check, 16) + 'Onayla</button><button class="btn bad" data-dec="Reddedildi">' + svgI(I.x, 16) + 'Reddet</button><button class="btn" data-dec="İade edildi">İade et</button><button class="btn ghost" data-toast="Görev devredildi: Sergey Ivanov">Devret</button></div>' +
        '<p class="hint" style="margin:0">Bu adımda e-imza istenmez. E-imza adımı onaydan sonra gelir (planlandı).</p></div></div></div>' +
        '<div class="card"><h2>Akış geçmişi</h2>' + DH.timeline(d) + "</div></div></div>" + DH.noteBox("tasks", "Görevlerim");
    },
    after: function () {
      var v = document.getElementById("view");
      v.querySelectorAll("[data-task]").forEach(function (r) { r.addEventListener("click", function () { curTask = r.getAttribute("data-task"); DH.render(); }); });
      v.querySelectorAll("[data-dec]").forEach(function (b) { b.addEventListener("click", function () {
        var dec = b.getAttribute("data-dec"), c = document.getElementById("tkC");
        if (dec !== "Onaylandı" && !c.value.trim()) { c.focus(); DH.toast("Reddet ve iade için açıklama yazın"); return; }
        var i = D.tasks.findIndex(function (x) { return x.id === curTask; }); D.tasks.splice(i, 1); curTask = D.tasks[0] && D.tasks[0].id; DH.toast("Karar kaydedildi: " + dec); DH.render();
      }); });
    }
  };
  DH.timeline = function (d) {
    var st = [["Belge yüklendi", "Aziza Rakhimova · " + d.date + " 09:14", "ok"], ["İndeks kontrolü", "Aziza Rakhimova · onayladı · 80 dk", "ok"], ["Tutar > 50 mn UZS?", "Koşul: Evet → paralel onay", "ok"],
      ["Müdür + finans direktörü", "Murat Aydın onayladı · Sergey Ivanov bekleniyor", "cur"], ["E-imza", "Planlandı", "todo"], ["SAP: faturayı kaydet", "BAPI_INCOMINGINVOICE_CREATE", "todo"], ["Arşivlendi", "", "todo"]];
    return '<div class="tl">' + st.map(function (s, i) { return '<div class="s ' + (s[2] === "ok" ? "" : s[2]) + '"><div class="d"><i></i>' + (i < st.length - 1 ? "<u></u>" : "") + '</div><div class="b"><b>' + esc(s[0]) + "</b><span>" + esc(s[1]) + "</span></div></div>"; }).join("") + "</div>";
  };

  // ================================================================ RAPORLAR
  var REPORTS = [
    ["vol", "Belge hacmi", "Aylık giriş, depo ve belge türü kırılımı"],
    ["stor", "Depolama büyümesi ve tahmin", "GB · 12 ay gerçekleşen + 6 ay tahmin"],
    ["unit", "Birim bazında belge dağılımı", "Sektör > birim · belge sayısı"],
    ["act", "Kullanıcı etkinliği", "Gün ve saat bazında erişim yoğunluğu"],
    ["sla", "Akış performansı (SLA)", "Adım bazında ortalama süre"],
    ["qual", "İndeks kalitesi", "Belge türü bazında eksik zorunlu alan"],
    ["ret", "Saklama süresi dolacak belgeler", "Yıllara göre imha / gözden geçirme"],
    ["sec", "Erişim reddi ve güvenlik", "Reddedilen erişim denemeleri"]
  ];
  var curRep = "vol";
  S.reports = {
    render: function () {
      var r = REPORTS.filter(function (x) { return x[0] === curRep; })[0];
      var left = REPORTS.map(function (x) { return '<button data-rep="' + x[0] + '"' + (x[0] === curRep ? ' aria-current="true"' : "") + ">" + svgI(I.chart, 16) + "<span>" + esc(x[1]) + "</span></button>"; }).join("");
      var rows = repTable(curRep);
      return DH.head({ title: "Raporlar", lead: "Hazır raporlar. Her rapor filtrelenebilir, Excel'e aktarılabilir ve e-posta ile düzenli gönderilebilir.", tech: "Özel sayfa (UI5 + ECharts) · analitik CDS sorguları",
        acts: '<button class="btn" data-toast="Rapor tasarımcısı ikinci aşamada">Yeni rapor</button>' }) +
        '<div class="gside"><div class="card"><div class="tree">' + left + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="filters" style="grid-template-columns:repeat(4,minmax(0,1fr)) auto">' +
        sel("rpP", "Dönem", [["12", "Son 12 ay"], ["6", "Son 6 ay"], ["y", "Bu yıl"]], "12") + sel("rpS", "Sektör", [["", "Tümü"]].concat(D.sectors.map(function (s) { return [s.id, s.name]; })), "") +
        sel("rpR", "Depo", [["", "Tümü"]].concat(D.repos.map(function (s) { return [s.id, s.id + " · " + s.name]; })), "") + sel("rpT", "Belge türü", [["", "Tümü"]].concat(D.doctypes.map(function (s) { return [s.id, s.name]; })), "") +
        '<button class="btn pri" data-toast="Rapor güncellendi">Uygula</button></div></div>' +
        DH.chartCard("rp-c", r[1], r[2], "l", '<button class="btn sm" data-toast="Excel dosyası hazırlandı">' + svgI(I.download, 15) + 'Excel</button><button class="btn sm" data-toast="Her pazartesi 08:00 e-posta ile gönderilecek">' + svgI(I.mail, 15) + "Abone ol</button>") +
        '<div class="card flush"><div class="tw"><table class="t"><thead><tr>' + rows.h.map(function (h, i) { return "<th" + (i > 0 && rows.num ? ' class="num"' : "") + ">" + esc(h) + "</th>"; }).join("") + "</tr></thead><tbody>" +
        rows.r.map(function (row) { return "<tr>" + row.map(function (c, i) { return "<td" + (i > 0 && rows.num ? ' class="num"' : "") + ">" + c + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table></div></div></div></div>" +
        DH.noteBox("reports-" + curRep, "Rapor: " + r[1]);
    },
    after: function () {
      document.querySelectorAll("[data-rep]").forEach(function (b) { b.addEventListener("click", function () { curRep = b.getAttribute("data-rep"); DH.render(); }); });
      repChart(curRep);
    }
  };
  function repTable(k) {
    var f = DH.fmt;
    if (k === "vol" || k === "stor") return { num: true, h: ["Depo", "Belge", "Boyut (GB)", "Aylık büyüme"], r: D.repos.map(function (r) { return ['<b translate="no">' + r.id + "</b> " + esc(r.name), f(r.docs), f(r.gb), "%" + f(r.growth, 1)]; }) };
    if (k === "unit") return { num: true, h: ["Birim", "Belge", "Bu ay", "Akışta"], r: D.units.slice(0, 9).map(function (u, i) { return [esc(DH.orgPath(u.id)), f(42000 + i * 13711 % 90000), f(900 + i * 377 % 2400), f(3 + i * 7 % 30)]; }) };
    if (k === "act") return { num: true, h: ["Kullanıcı", "Görüntüleme", "İndirme", "Yükleme"], r: D.users.slice(0, 8).map(function (u, i) { return ['<span translate="no">' + esc(u.name) + "</span>", f(120 + i * 97 % 400), f(20 + i * 31 % 90), f(i * 13 % 60)]; }) };
    if (k === "sla") return { num: true, h: ["Adım", "Ortalama (sa)", "SLA (sa)", "Gecikme oranı"], r: [["İndeks kontrolü", 3.2, 8, 4], ["Birim müdürü onayı", 11.8, 16, 9], ["Müdür + finans direktörü", 21.4, 24, 17], ["Hukuk incelemesi", 29.6, 24, 38], ["İK doğrulaması", 6.1, 8, 3]].map(function (x) { return [esc(x[0]), f(x[1], 1), f(x[2]), "%" + x[3]]; }) };
    if (k === "qual") return { num: true, h: ["Belge türü", "Belge", "İndeksi eksik", "Oran"], r: D.doctypes.map(function (t) { return [esc(t.name), f(t.count), f(t.missing), "%" + f(t.missing / t.count * 100, 2)]; }) };
    if (k === "ret") return { num: true, h: ["Belge türü", "2027", "2028", "2029"], r: D.doctypes.map(function (t, i) { return [esc(t.name), f(1200 + i * 517 % 3000), f(1800 + i * 911 % 4000), f(2100 + i * 733 % 5000)]; }) };
    return { num: false, h: ["Zaman", "Kullanıcı", "Hedef", "Kanal"], r: D.audit.filter(function (a) { return a.code === "!"; }).concat(D.audit.slice(0, 3)).map(function (a) { return [esc(a.time), '<span translate="no">' + esc(DH.user(a.user).name) + "</span>", '<span translate="no">' + esc(a.target) + "</span>", esc(a.ch)]; }) };
  }
  function repChart(k) {
    var C = DH.C, base = { tooltip: Object.assign({ trigger: "axis" }, DH.TT), grid: { left: 50, right: 20, top: 40, bottom: 30 }, legend: { top: 0, textStyle: { color: C.muted } } };
    var o;
    if (k === "vol") o = Object.assign(base, { xAxis: Object.assign({ type: "category", data: M12() }, DH.AX), yAxis: Object.assign({ type: "value", name: "bin" }, DH.AX),
      series: D.doctypes.map(function (t, i) { return { name: t.name, type: "bar", stack: "v", data: M12().map(function (_, m) { return Math.round((t.count / 12000) * (0.85 + ((m * 7 + i * 3) % 6) / 20)) / 10; }) }; }) });
    else if (k === "stor") { var real = [1900, 1950, 2000, 2050, 2100, 2140, 2190, 2240, 2280, 2320, 2370, 2410], fc = [null, null, null, null, null, null, null, null, null, null, null, 2410, 2455, 2500, 2548, 2596, 2645, 2695];
      var lab = M12().concat(["Ara", "Oca", "Şub", "Mar", "Nis", "May"]);
      o = Object.assign(base, { xAxis: Object.assign({ type: "category", data: lab, boundaryGap: false }, DH.AX), yAxis: Object.assign({ type: "value", name: "GB", min: 1800 }, DH.AX),
        series: [{ name: "Gerçekleşen", type: "line", data: real, smooth: true, areaStyle: { color: DH.grad("#0064D933", "#0064D900") }, symbol: "none" }, { name: "Tahmin", type: "line", data: fc, smooth: true, symbol: "none", lineStyle: { type: "dashed" } },
          { name: "Kapasite sınırı", type: "line", data: lab.map(function () { return 3500; }), symbol: "none", lineStyle: { color: C.bad, type: "dotted" } }] }); }
    else if (k === "unit") o = { tooltip: Object.assign({}, DH.TT), series: [{ type: "treemap", roam: false, nodeClick: false, breadcrumb: { show: false }, label: { show: true, formatter: "{b}" }, upperLabel: { show: true, height: 22, color: "#fff" }, levels: [{ itemStyle: { borderWidth: 0, gapWidth: 4 } }, { itemStyle: { gapWidth: 2, borderColorSaturation: 0.6 } }],
      data: D.sectors.map(function (s, i) { return { name: s.name, itemStyle: { color: DH.PAL[i] }, children: D.units.filter(function (u) { return u.sector === s.id; }).map(function (u, j) { return { name: u.name, value: 30000 + ((i + 1) * (j + 3) * 17351) % 160000 }; }) }; }) }] };
    else if (k === "act") { var days = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"], hrs = [], dat = []; for (var h = 0; h < 24; h++) hrs.push(String(h)); days.forEach(function (_, d) { hrs.forEach(function (_, hh) { var w = d < 5 ? 1 : 0.15; dat.push([hh, d, Math.round(w * 400 * Math.max(0.03, Math.sin((hh - 7) / 3.6)) + (hh * d) % 13)]); }); });
      o = { tooltip: Object.assign({ position: "top" }, DH.TT), grid: { left: 50, right: 20, top: 10, bottom: 60 }, xAxis: Object.assign({ type: "category", data: hrs, splitArea: { show: false } }, DH.AX), yAxis: Object.assign({ type: "category", data: days }, DH.AX),
        visualMap: { min: 0, max: 420, calculable: false, orient: "horizontal", left: "center", bottom: 0, inRange: { color: ["#F1F6FC", "#7FB5F2", "#0064D9", "#0A2E6E"] }, textStyle: { color: C.muted } }, series: [{ type: "heatmap", data: dat, itemStyle: { borderColor: "#fff", borderWidth: 1 } }] }; }
    else if (k === "sla") o = Object.assign(base, { xAxis: Object.assign({ type: "category", data: ["İndeks kontrolü", "Birim müdürü onayı", "Müdür + finans direktörü", "Hukuk incelemesi", "İK doğrulaması"], axisLabel: { interval: 0, color: C.muted, width: 110, overflow: "break" } }, DH.AX), yAxis: Object.assign({ type: "value", name: "sa" }, DH.AX),
      series: [{ name: "Ortalama süre", type: "bar", data: [3.2, 11.8, 21.4, { value: 29.6, itemStyle: { color: C.bad } }, 6.1], barWidth: "45%", itemStyle: { borderRadius: [6, 6, 0, 0] } }, { name: "SLA", type: "line", step: "middle", data: [8, 16, 24, 24, 8], symbol: "none", lineStyle: { color: C.warn, type: "dashed" } }] });
    else if (k === "qual") o = Object.assign(base, { grid: { left: 150, right: 30, top: 30, bottom: 30 }, xAxis: Object.assign({ type: "value", name: "%" }, DH.AX), yAxis: Object.assign({ type: "category", data: D.doctypes.map(function (t) { return t.name; }) }, DH.AX),
      series: [{ name: "Eksik oranı", type: "bar", data: D.doctypes.map(function (t) { return Math.round(t.missing / t.count * 10000) / 100; }), itemStyle: { color: C.warn, borderRadius: [0, 6, 6, 0] }, label: { show: true, position: "right", formatter: "%{c}", color: C.ink } }] });
    else if (k === "ret") o = Object.assign(base, { xAxis: Object.assign({ type: "category", data: ["2027", "2028", "2029", "2030", "2031"] }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
      series: [{ name: "İmha edilecek", type: "bar", stack: "r", data: [8200, 11400, 12900, 15100, 17800] }, { name: "Gözden geçirilecek", type: "bar", stack: "r", data: [2100, 2600, 3300, 3100, 4200], itemStyle: { color: "#E9B10C" } }] });
    else o = Object.assign(base, { xAxis: Object.assign({ type: "category", data: M12() }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
      series: [{ name: "Erişim reddedildi", type: "line", data: [41, 38, 52, 47, 33, 29, 36, 61, 44, 39, 35, 28], smooth: true, itemStyle: { color: C.bad }, areaStyle: { color: DH.grad("#AA080822", "#AA080800") } }, { name: "Başarısız giriş", type: "line", data: [12, 9, 15, 11, 8, 7, 10, 14, 9, 8, 6, 5], smooth: true, itemStyle: { color: C.warn } }] });
    DH.chart("rp-c", o);
  }

  // ================================================================ BELGE GEZGİNİ
  var EX = { repo: "", type: "", sector: "", status: "", q: "", conds: [["Tutar", ">", ""]] };
  S.explorer = {
    render: function () {
      if (DH.searchQ != null) { EX.q = DH.searchQ; DH.searchQ = null; }
      var idxFields = []; D.doctypes.forEach(function (t) { t.fields.forEach(function (f) { if (f.srch && idxFields.indexOf(f.name) < 0) idxFields.push(f.name); }); });
      var conds = EX.conds.map(function (c, i) { return '<div class="toolbar" data-cond="' + i + '"><select class="csel" style="height:36px;flex:1 1 160px" aria-label="İndeks alanı">' + idxFields.map(function (f) { return opt(f, f, f === c[0]); }).join("") + '</select><select class="cop csel" style="height:36px;width:70px" aria-label="İşleç">' + ["=", "≠", ">", "<", "içerir", "arasında"].map(function (o) { return opt(o, o, o === c[1]); }).join("") + '</select><input class="cval" style="height:36px;border:1px solid var(--field);border-radius:8px;padding:0 10px;flex:1 1 140px;min-width:0" aria-label="Değer" placeholder="Değer" value="' + esc(c[2]) + '"><button class="btn sm ghost" data-rmc="' + i + '" aria-label="Koşulu kaldır">' + svgI(I.x, 14) + "</button></div>"; }).join("");
      return DH.head({ title: "Belge gezgini", lead: "Belgeleri depo, tür, organizasyon ve indeks değerleriyle arayın. Satıra tıklayınca belge açılır; yalnız yetkiniz olan belgeler listelenir.", tech: "Fiori Elements liste raporu + özel indeks arama",
        acts: '<button class="btn" data-toast="Arama kaydedildi: Akıştaki faturalar">Aramayı kaydet</button><button class="btn pri" data-go="upload">' + svgI(I.upload, 16) + "Belge yükle</button>" }) +
        DH.assume("İndeks değerleri SAP tarafında, belge kimliğine bağlı Z tablolarında tutulur (ZDH_INDEX). Content Server yalnız dosyayı saklar. Arama SAP'de çalışır, dosya yalnız açılınca sunucudan okunur.") +
        '<div class="card" style="display:flex;flex-direction:column;gap:14px"><div class="filters">' +
        '<div class="field"><label for="exQ">Belge no, başlık veya değer</label><input id="exQ" value="' + esc(EX.q) + '" placeholder="Örn. F-26050, Navoi, 450004712"></div>' +
        sel("exR", "Depo", [["", "Tümü"]].concat(D.repos.map(function (r) { return [r.id, r.id + " · " + r.name]; })), EX.repo) +
        sel("exT", "Belge türü", [["", "Tümü"]].concat(D.doctypes.map(function (r) { return [r.id, r.name]; })), EX.type) +
        sel("exS", "Sektör", [["", "Tümü"]].concat(D.sectors.map(function (r) { return [r.id, r.name]; })), EX.sector) +
        sel("exSt", "Durum", [["", "Tümü"], ["Arşivlendi", "Arşivlendi"], ["Akışta", "Akışta"], ["İmzalı", "İmzalı"], ["Taslak", "Taslak"], ["Reddedildi", "Reddedildi"]], EX.status) +
        '<button class="btn pri" id="exGo">' + svgI(I.search, 16) + "Ara</button></div>" +
        '<details' + (EX.conds[0][2] ? " open" : "") + '><summary style="cursor:pointer;color:var(--accent-ink);font-weight:600">İndeks koşulları</summary><div style="display:flex;flex-direction:column;gap:8px;margin-top:10px" id="exConds">' + conds +
        '<div class="toolbar"><button class="btn sm" id="exAdd">' + svgI(I.plus, 14) + 'Koşul ekle</button><span class="hint" style="margin:0">Koşullar VE ile birleşir. Tam metin arama (OCR) ikinci aşamada.</span></div></div></details>' +
        '<div class="chips"><span class="hint" style="margin:0">Kayıtlı aramalar:</span><button class="chip acc" data-sq="ZFI_INV|Akışta">Akıştaki faturalar</button><button class="chip acc" data-sq="ZLG_CTR|">Hukuki sözleşmeler</button><button class="chip acc" data-sq="|Taslak">Taslak belgeler</button><button class="chip acc" data-sq="ZHR_PER|">Personel özlük</button></div></div>' +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><b id="exCount"></b><span class="spacer"></span><button class="btn sm" data-toast="Seçili belgeler ZIP olarak hazırlanıyor">' + svgI(I.download, 15) + 'Toplu indir</button><button class="btn sm" data-toast="Seçili belgeler için akış başlatıldı">' + svgI(I.play, 15) + 'Akış başlat</button><button class="btn sm" data-toast="Excel dosyası hazırlandı">Excel</button></div>' +
        '<div class="tw"><table class="t"><thead><tr><th><input type="checkbox" aria-label="Tümünü seç"></th><th>Belge</th><th>Tür</th><th>SAP nesnesi</th><th>Sektör / birim</th><th>Tarih</th><th class="num">Boyut</th><th>Durum</th></tr></thead><tbody id="exBody"></tbody></table></div></div>' +
        DH.noteBox("explorer", "Belge gezgini");
    },
    after: function () {
      function read() { EX.q = document.getElementById("exQ").value; EX.repo = document.getElementById("exR").value; EX.type = document.getElementById("exT").value; EX.sector = document.getElementById("exS").value; EX.status = document.getElementById("exSt").value;
        EX.conds = Array.prototype.map.call(document.querySelectorAll("[data-cond]"), function (r) { var s = r.querySelectorAll("select"); return [s[0].value, s[1].value, r.querySelector(".cval").value]; }); }
      function rows() {
        read();
        var q = EX.q.trim().toLocaleLowerCase("tr");
        var list = D.docs.filter(function (d) {
          if (EX.repo && d.repo !== EX.repo) return false; if (EX.type && d.type !== EX.type) return false;
          if (EX.sector && DH.unit(d.unit).sector !== EX.sector) return false; if (EX.status && d.status !== EX.status) return false;
          if (q) { var hay = (d.id + " " + d.title + " " + d.objKey + " " + Object.keys(d.idx).map(function (k) { return d.idx[k]; }).join(" ")).toLocaleLowerCase("tr"); if (hay.indexOf(q) < 0) return false; }
          for (var i = 0; i < EX.conds.length; i++) { var c = EX.conds[i]; if (!c[2]) continue; var v = d.idx[c[0]]; if (v == null) return false; var n = parseFloat(String(c[2]).replace(/\./g, "").replace(",", "."));
            if (c[1] === ">" && !(v > n)) return false; if (c[1] === "<" && !(v < n)) return false; if (c[1] === "=" && String(v) !== c[2]) return false; if (c[1] === "≠" && String(v) === c[2]) return false; if (c[1] === "içerir" && String(v).toLocaleLowerCase("tr").indexOf(c[2].toLocaleLowerCase("tr")) < 0) return false; }
          return true;
        });
        var b = document.getElementById("exBody");
        b.innerHTML = list.map(function (d) { var t = DH.dtype(d.type); return '<tr class="click" data-go="doc-' + d.no + '"><td><input type="checkbox" aria-label="Seç"></td><td><b translate="no">' + esc(d.title) + '</b><div class="sub mono" translate="no">' + esc(d.id) + " · " + esc(d.fmt) + " · " + d.pages + ' s.</div></td><td>' + esc(t.name) + '<div class="sub mono" translate="no">' + esc(d.type) + " · " + esc(d.repo) + '</div></td><td class="mono" translate="no">' + esc(d.obj) + "<div class=\"sub\">" + esc(d.objKey) + "</div></td><td>" + esc(DH.orgPath(d.unit)) + "</td><td>" + esc(d.date) + '</td><td class="num">' + DH.fmt(d.size, 1) + " MB</td><td>" + DH.pill(d.status) + "</td></tr>"; }).join("") ||
          '<tr><td colspan="8" style="padding:28px;text-align:center;color:var(--muted)">Bu ölçütlerle belge bulunamadı. Filtreleri azaltmayı deneyin.</td></tr>';
        DH.translateDom(b);
        document.getElementById("exCount").textContent = T("Bulunan belge: " + list.length);
      }
      rows();
      document.getElementById("exGo").addEventListener("click", rows);
      document.getElementById("exQ").addEventListener("keydown", function (e) { if (e.key === "Enter") rows(); });
      ["exR", "exT", "exS", "exSt"].forEach(function (id) { document.getElementById(id).addEventListener("change", rows); });
      document.getElementById("exAdd").addEventListener("click", function () { read(); EX.conds.push(["Satıcı", "=", ""]); DH.render(); });
      document.querySelectorAll("[data-rmc]").forEach(function (b) { b.addEventListener("click", function () { read(); EX.conds.splice(+b.getAttribute("data-rmc"), 1); if (!EX.conds.length) EX.conds.push(["Tutar", ">", ""]); DH.render(); }); });
      document.querySelectorAll("[data-sq]").forEach(function (b) { b.addEventListener("click", function () { var p = b.getAttribute("data-sq").split("|"); EX.type = p[0]; EX.status = p[1]; EX.q = ""; EX.repo = ""; EX.sector = ""; DH.render(); }); });
    }
  };

  // ================================================================ BELGE DETAYI
  var docTab = "idx", idxEdit = false, checkedOut = false;
  S.doc = {
    render: function (p) {
      var d = DH.doc(p) || D.docs[0], t = DH.dtype(d.type), r = D.repos.filter(function (x) { return x.id === d.repo; })[0];
      var tabs = [["idx", "İndeksler"], ["sap", "SAP bağlantısı"], ["ver", "Sürümler"], ["flow", "Akış geçmişi"], ["track", "Takip"], ["com", "Yorumlar (3)"], ["rel", "İlişkili belgeler"], ["sign", "İmzalar"], ["acc", "Kimler erişebilir"], ["log", "Erişim günlüğü"]];
      return DH.head({ crumb: [["Belge gezgini", "explorer"], [d.id]], title: d.title, tech: "Fiori Elements nesne sayfası + özel önizleme",
        acts: '<button class="btn" data-toast="İndirme başladı (erişim günlüğüne yazıldı)">' + svgI(I.download, 16) + 'İndir</button><button class="btn" id="dcCo">' + svgI(I.lock, 16) + (checkedOut ? "Teslim et" : "Teslim al") + '</button><button class="btn" id="dcMail">' + svgI(I.mail, 16) + 'E-posta ile gönder</button><button class="btn" id="dcLink">' + svgI(I.link, 16) + 'Süreli bağlantı</button><button class="btn" data-toast="E-imza entegrasyonu planlandı">' + svgI(I.pen, 16) + 'İmzala</button><button class="btn pri" data-toast="Akış başlatıldı: Gelen fatura onayı">' + svgI(I.play, 16) + "Akış başlat</button>" }) +
        '<div class="toolbar">' + DH.pill(d.status) + '<span class="chip" translate="no">' + esc(d.id) + '</span><span class="chip">' + esc(t.name) + '</span><span class="chip" translate="no">' + esc(r.id + " · " + d.fmt + " · " + d.pages) + '</span><span class="chip">' + esc(DH.orgPath(d.unit)) + '</span><span class="chip">Sürüm ' + d.ver + "</span>" + (checkedOut ? DH.pill("Teslim alındı") + '<span class="hint" style="margin:0">Siz düzenliyorsunuz, diğerleri salt okunur görür</span>' : "") + "</div>" +
        '<div class="toolbar"><span class="hint" style="margin:0">Kabinet:</span><button class="chip acc" data-go="cabinets" translate="no">' + esc(DH.cabPathOf && DH.cabPathOf(d.id) || "Sözleşmeler / Namuna Enerji (2000) / Toshkent / SZL-2026-0141 · Toshkent Energo Servis / Faturalar") + '</button><span class="hint" style="margin:0">Etiketler:</span><span class="chip">#bakım</span><span class="chip">#2026-Q4</span><button class="chip" data-toast="Etiket eklendi">+</button><button class="btn sm ghost" data-toast="Favorilere eklendi">' + svgI("M12 3l2.8 5.7 6.2.9-4.5 4.4 1 6.2L12 17.3 6.5 20.2l1-6.2L3 9.6l6.2-.9z", 15) + 'Favori</button></div>' +
        '<div class="grid2" style="align-items:start"><div class="card"><div class="ch"><h2>Önizleme</h2><span class="hint" style="margin:0">Sayfa: 1 / ' + d.pages + '</span><button class="btn sm" aria-label="Önceki sayfa">‹</button><button class="btn sm" aria-label="Sonraki sayfa">›</button><button class="btn sm" data-toast="Tam ekran görüntüleyici">' + svgI(I.eye, 15) + "</button></div>" +
        '<div class="preview">' + DH.pageHtml(d) + '<span class="hint" style="margin:0">Dosya, içerik sunucusundan imzalı ve süreli adresle okunur (SAP ArchiveLink).</span></div></div>' +
        '<div class="card flush" style="min-width:0">' + DH.tabs("docTabs", tabs, docTab) + '<div style="padding:18px" id="docTabBody">' + docTabBody(d, t, r) + "</div></div></div>" +
        DH.noteBox("doc", "Belge detayı");
    },
    after: function (p) {
      var d = DH.doc(p) || D.docs[0];
      document.querySelectorAll("#docTabs [data-tab]").forEach(function (b) { b.addEventListener("click", function () { docTab = b.getAttribute("data-tab"); idxEdit = false; DH.render(); }); });
      var e = document.getElementById("idxEdit"); if (e) e.addEventListener("click", function () { idxEdit = !idxEdit; if (!idxEdit) DH.toast("İndeksler kaydedildi, değişiklik günlüğe yazıldı"); DH.render(); });
      var sh = { title: d.title, id: d.id };
      document.getElementById("dcMail").addEventListener("click", function () { DH.shareModal(sh); });
      document.getElementById("dcLink").addEventListener("click", function () { DH.shareModal(sh); var l = document.querySelector('#shTabs [data-tab="link"]'); if (l) l.click(); });
      document.getElementById("dcCo").addEventListener("click", function () { checkedOut = !checkedOut; DH.toast(checkedOut ? "Belge sizde: başkaları yeni sürüm yükleyemez" : "Yeni sürüm yüklendi ve kilit kalktı"); DH.render(); });
      var cs = document.getElementById("cmSend"); if (cs) cs.addEventListener("click", function () { DH.toast("Yorum eklendi, Murat Aydın'a bildirim gitti"); });
    }
  };
  function docTabBody(d, t, r) {
    var f = DH.fmt;
    if (docTab === "idx") {
      return '<div class="toolbar" style="margin-bottom:12px"><span class="hint" style="margin:0;flex:1">Alanlar belge türü tanımından gelir. SAP kaynağı olan alanlar SAP nesnesinden doldurulur.</span><span class="chip mono" translate="no">' + esc(t.id) + "</span>" +
        '<button class="btn sm' + (idxEdit ? " pri" : "") + '" id="idxEdit">' + (idxEdit ? "Kaydet" : "Düzenle") + "</button></div><div class=\"form\">" +
        t.fields.map(function (fl) {
          var v = d.idx[fl.name], hidden = fl.tech === "ZZ_SAL";
          var val = hidden ? "•••••••• " : (typeof v === "number" ? f(v) : (v == null ? "" : v));
          return '<div class="field"><label>' + esc(fl.name) + (fl.req ? ' <span class="req">*</span>' : "") + '</label><input translate="no" value="' + esc(val) + '"' + (idxEdit && !fl.src && !hidden ? "" : " readonly") + ">" +
            (hidden ? '<span class="help">Hassas alan: yalnız İK belge sorumlusu rolü görür</span>' : fl.src ? '<span class="help mono">SAP: ' + esc(fl.src) + "</span>" : "") + "</div>";
        }).join("") + "</div>";
    }
    if (docTab === "sap") return '<dl class="kv"><dt>SAP nesne türü</dt><dd translate="no">' + esc(t.obj) + " · " + esc(t.objName) + '</dd><dt>Nesne anahtarı</dt><dd class="mono" translate="no">' + esc(d.objKey) + '</dd><dt>Belge türü (AR_OBJECT)</dt><dd class="mono" translate="no">' + esc(t.id) +
      '</dd><dt>İçerik deposu (ARCHIV_ID)</dt><dd class="mono" translate="no">' + esc(r.id + " · " + r.server) + '</dd><dt>Belge kimliği (ARC_DOC_ID)</dt><dd class="mono" translate="no">' + esc(d.arcId) + '</dd><dt>Bağlantı tablosu</dt><dd class="mono" translate="no">TOA01</dd><dt>Arşivleme tarihi</dt><dd>' + esc(d.date) +
      "</dd><dt>Saklama bitişi</dt><dd>" + esc(d.date.slice(0, 6) + (2026 + t.ret)) + " · " + t.ret + " yıl</dd></dl>" +
      '<div class="toolbar" style="margin-top:14px"><button class="btn sm" data-toast="SAP GUI: FB03 açılıyor">SAP\'de aç</button><button class="btn sm" data-toast="Bağlantı yeniden kuruldu">Bağlantıyı onar</button><button class="btn sm" data-toast="İkinci SAP nesnesine bağlantı eklendi">Başka nesneye bağla</button></div>';
    if (docTab === "ver") return '<p class="hint">Akış sırasındaki her tur ara sürüm (v0.x) oluşturur; onaylar bitince ana sürüm (v1.0) kilitlenir. Okuyucular yalnız son ana sürümü görür.</p><div class="toolbar" style="margin-bottom:10px"><button class="btn sm" data-go="review">' + svgI(I.eye, 14) + 'Değişiklikleri incele</button><button class="btn sm" data-toast="Yeni sürüm yükleme penceresi">' + svgI(I.upload, 14) + 'Yeni sürüm yükle</button></div><div class="tw"><table class="t"><thead><tr><th>Sürüm</th><th>Tarih</th><th>Kişi</th><th>Not</th><th class="num">Boyut</th><th></th></tr></thead><tbody>' +
      [[d.ver, d.date + " 11:02", "U02", "İndeks düzeltmesi: masraf yeri", d.size], [d.ver - 1 || 1, d.date + " 09:14", "U02", "İlk yükleme (tarama)", d.size * 0.9]].map(function (v) { return "<tr><td><b>v" + v[0] + "</b></td><td>" + esc(v[1]) + '</td><td translate="no">' + esc(DH.user(v[2]).name) + "</td><td>" + esc(v[3]) + '</td><td class="num">' + f(v[4], 1) + ' MB</td><td><button class="btn sm" data-go="review">Karşılaştır</button></td></tr>'; }).join("") + "</tbody></table></div>";
    if (docTab === "flow") return DH.timeline(d);
    if (docTab === "track") return DH.trackHtml(d);
    if (docTab === "sign") return '<div style="display:flex;flex-direction:column;gap:12px"><div class="assume" style="background:var(--violet-soft);border-color:#D6CCFF;color:#2E1A80">' + svgI(I.pen, 18) + "<div><b style=\"color:var(--violet)\">Planlandı</b> · <span>E-imza entegrasyonu ikinci aşamada. Akıştaki “E-imza” adımı ve bu sekme hazır; sağlayıcı seçilince bağlanacak.</span></div></div>" +
      '<dl class="kv"><dt>Seçenekler</dt><dd>E-IMZO (Özbekistan) · e-imza / mobil imza (Türkiye) · PAdES uzun süreli imza</dd><dt>İmza biçimi</dt><dd>PDF içinde PAdES-LT, imzalı sürüm yeni sürüm olarak arşivlenir</dd><dt>Doğrulama</dt><dd>Her açılışta imza ve sertifika zinciri kontrol edilir</dd></dl>' +
      '<div class="tw"><table class="t"><thead><tr><th>İmzalayan</th><th>Rol</th><th>Durum</th></tr></thead><tbody><tr><td translate="no">Murat Aydın</td><td>Birim yöneticisi</td><td>' + DH.pill("Planlandı") + '</td></tr><tr><td translate="no">Sergey Ivanov</td><td>Finans onaycısı</td><td>' + DH.pill("Planlandı") + "</td></tr></tbody></table></div></div>";
    if (docTab === "acc") return '<p class="hint">Bu belgeyi görebilenler ve yetkinin kaynağı. Kapsam belgenin birimi: <b>' + esc(DH.orgPath(d.unit)) + "</b>.</p>" +
      '<div class="tw"><table class="t"><thead><tr><th>Kişi</th><th>Yetki</th><th>Kaynak</th></tr></thead><tbody>' +
      [["U02", "Görüntüle, İndir, Yükle, İndeks düzenle", "Belge sorumlusu · Kendi birimi"], ["U03", "Görüntüle, İndir, Akış başlat, İmzala", "Birim yöneticisi · Kendi birimi"], ["U07", "Görüntüle, İndir, İmzala", "Finans onaycısı · Tümü"], ["U10", "Görüntüle, İndir, Yazdır", "Denetçi · Tümü"], ["U01", "Tüm eylemler", "Sistem yöneticisi · Tümü"]].map(function (x) { return '<tr><td translate="no">' + esc(DH.user(x[0]).name) + "</td><td>" + esc(x[1]) + '</td><td><span class="chip">' + esc(x[2]) + "</span></td></tr>"; }).join("") + "</tbody></table></div>" +
      '<div class="toolbar" style="margin-top:12px"><button class="btn sm" data-go="effective">Yetki analizinde aç</button><button class="btn sm" data-toast="Belgeye özel erişim verildi (30 gün)">Belgeye özel erişim ver</button></div>';
    if (docTab === "com") return '<div class="list">' + [["U02", "Masraf yerini EN110010 olarak düzelttim, irsaliye ekte.", "02.12.2026 11:04"], ["U03", "@Sergey Ivanov tutar sözleşme limitinin üstünde, kontrol eder misiniz?", "02.12.2026 14:31"], ["U07", "Ek protokol var, Ekler klasöründe. Uygun.", "03.12.2026 08:12"]].map(function (c) { var u = DH.user(c[0]); return '<div class="it" style="align-items:flex-start"><div class="avatar" style="display:grid;place-items:center;width:32px;height:32px;font-size:12px" translate="no">' + u.name.split(" ").map(function (x) { return x[0]; }).join("") + '</div><div class="tx"><b translate="no">' + esc(u.name) + ' <span class="hint" style="font-weight:400">' + esc(c[2]) + '</span></b><span style="color:var(--ink);font-size:13px" translate="no">' + esc(c[1]) + "</span></div></div>"; }).join("") + '</div><div class="field" style="margin-top:10px"><label for="cmT">Yorum ekle</label><textarea id="cmT" placeholder="@ ile kişi etiketleyin"></textarea></div><div class="toolbar" style="margin-top:8px"><span class="spacer"></span><button class="btn sm pri" id="cmSend">Gönder</button></div>';
    if (docTab === "rel") return '<div class="tw"><table class="t"><thead><tr><th>Belge</th><th>İlişki</th><th>Kaynak</th></tr></thead><tbody>' + [[D.docs[4], "Satınalma siparişi eki", "SAP · aynı satıcı ve sipariş"], [D.docs[7], "Bağlı sözleşme", "Kabinet · aynı sözleşme klasörü"], [D.docs[19], "Önceki fatura", "Elle bağlandı"]].map(function (x) { return '<tr class="click" data-go="doc-' + x[0].no + '"><td><b translate="no">' + esc(x[0].title) + '</b><div class="sub mono" translate="no">' + x[0].id + "</div></td><td>" + esc(x[1]) + '</td><td class="sub">' + esc(x[2]) + "</td></tr>"; }).join("") + '</tbody></table></div><div class="toolbar" style="margin-top:10px"><button class="btn sm" data-toast="Belge seçme penceresi">' + svgI(I.plus, 14) + "İlişki ekle</button></div>";
    return '<div class="tw"><table class="t"><thead><tr><th>Zaman</th><th>Kişi</th><th>İşlem</th><th>Kanal</th></tr></thead><tbody>' + D.audit.slice(0, 7).map(function (a) { return "<tr><td>" + esc(a.time) + '</td><td translate="no">' + esc(DH.user(a.user).name) + "</td><td>" + (a.code === "!" ? DH.pill("Erişim reddedildi") : esc(a.ev)) + "</td><td>" + esc(a.ch) + "</td></tr>"; }).join("") + "</tbody></table></div>";
  }

  // ================================================================ BELGE YÜKLE
  var upType = "ZFI_INV", upFilled = false;
  S.upload = {
    render: function () {
      var t = DH.dtype(upType), sample = D.docs.filter(function (d) { return d.type === upType; })[0];
      var files = [["Navoi_Metall_F-26112.pdf", "2,4 MB", 100], ["Navoi_Metall_irsaliye.pdf", "0,8 MB", 100], ["tarama_0412.tiff", "6,1 MB", 64]];
      return DH.head({ title: "Belge yükle", lead: "Dosyaları sürükleyin, belge türünü seçin, indeksleri doldurun. SAP nesnesi verilirse indeksler SAP'den otomatik gelir.", tech: "Özel sayfa · ArchiveLink (ARCHIV_CONNECTION_INSERT)" }) +
        '<div class="steps"><span class="ok"><b>✓</b>Dosya</span><span class="on"><b>2</b>Belge türü ve indeks</span><span><b>3</b>SAP bağlantısı</span><span><b>4</b>Akış ve erişim</span></div>' +
        '<div class="g12" style="align-items:start"><div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="drop" id="drop">' + svgI(I.upload, 28) + "<b>Dosyaları buraya bırakın</b><span>PDF, TIFF, JPG, DOCX, DWG · en çok 50 MB</span>" +
        '<label class="btn" style="margin-top:6px">Dosya seç<input type="file" id="upFile" multiple hidden></label></div>' +
        '<div class="list files" style="margin-top:8px">' + files.map(function (x) { return '<div class="it"><div class="ico n">' + svgI(I.doc, 16) + '</div><div class="tx"><b translate="no">' + esc(x[0]) + "</b><span>" + esc(x[1]) + '</span></div><div class="bar' + (x[2] < 100 ? "" : "") + '"><i style="width:' + x[2] + '%"></i></div></div>'; }).join("") + "</div></div>" +
        '<div class="card"><h2>Barkodlu toplu tarama</h2><p class="hint">Kâğıt belgeye barkod etiketi yapıştırılır, SAP\'de barkod girilir, tarayıcıdan gelen dosya barkodla otomatik eşleşir (geç arşivleme).</p><div class="toolbar"><button class="btn sm" data-toast="Barkod kuyruğu: 37 belge eşleşme bekliyor">Barkod kuyruğu (37)</button><button class="btn sm" data-toast="Tarama istasyonu: SCAN-TSH-02">Tarama istasyonları</button></div></div></div>' +
        '<div class="card" style="display:flex;flex-direction:column;gap:16px;min-width:0"><div class="form">' +
        sel("upT", "Belge türü", D.doctypes.map(function (x) { return [x.id, x.name + " (" + x.id + ")"]; }), upType) +
        '<div class="field"><label>İçerik deposu</label><input readonly value="' + esc(t.repo + " · " + D.repos.filter(function (r) { return r.id === t.repo; })[0].name) + '"></div>' +
        '<div class="field full"><label for="upO">SAP nesnesi (' + esc(t.obj) + ")</label><div class=\"toolbar\"><input id=\"upO\" style=\"flex:1;height:38px;border:1px solid var(--field);border-radius:8px;padding:0 10px;min-width:0\" value=\"" + (upFilled && sample ? esc(sample.objKey) : "") + '" placeholder="Nesne anahtarı"><button class="btn" id="upFill">' + svgI(I.sap, 16) + "SAP'den doldur</button></div></div>" +
        "</div><div><h2 style=\"font-size:15px;margin:0 0 10px\">İndeks alanları</h2><div class=\"form\">" +
        t.fields.map(function (f) { var v = upFilled && sample ? sample.idx[f.name] : ""; return '<div class="field"><label>' + esc(f.name) + (f.req ? ' <span class="req">*</span>' : "") + "</label>" +
          (f.list ? '<select>' + f.list.split(", ").map(function (o) { return opt(o, o, o === v); }).join("") + "</select>" : '<input translate="no" value="' + esc(typeof v === "number" ? DH.fmt(v) : (v || "")) + '"' + (f.type === "DATS" ? ' placeholder="GG.AA.YYYY"' : "") + ">") + "</div>"; }).join("") + "</div></div>" +
        '<div class="form">' + sel("upS", "Sektör / birim", D.units.map(function (u) { return [u.id, DH.orgPath(u.id)]; }), "EN-MH") +
        sel("upG", "Gizlilik", [["1", "Genel"], ["2", "Kuruma özel"], ["3", "Gizli"], ["4", "Çok gizli"]], "2") +
        '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked id="upF"> <span>Yükledikten sonra akışı başlat: <b>' + esc(t.flow ? D.flows.filter(function (f) { return f.id === t.flow; })[0].name : "—") + "</b></span></label></div>" +
        '<div class="toolbar"><span class="spacer"></span><button class="btn" data-toast="Taslak olarak kaydedildi">Taslak kaydet</button><button class="btn pri" id="upGo">' + svgI(I.upload, 16) + "Arşivle</button></div></div></div>" +
        DH.noteBox("upload", "Belge yükle");
    },
    after: function () {
      document.getElementById("upT").addEventListener("change", function (e) { upType = e.target.value; upFilled = false; DH.render(); });
      document.getElementById("upFill").addEventListener("click", function () { upFilled = true; DH.render(); DH.toast("İndeksler SAP nesnesinden dolduruldu"); });
      document.getElementById("upGo").addEventListener("click", function () { DH.toast("3 belge arşivlendi, akış başlatıldı"); });
      var dr = document.getElementById("drop");
      ["dragenter", "dragover"].forEach(function (ev) { dr.addEventListener(ev, function (e) { e.preventDefault(); dr.classList.add("on"); }); });
      ["dragleave", "drop"].forEach(function (ev) { dr.addEventListener(ev, function (e) { e.preventDefault(); dr.classList.remove("on"); if (ev === "drop") DH.toast("Dosya alındı (prototip, yüklenmez)"); }); });
      document.getElementById("upFile").addEventListener("change", function () { DH.toast("Dosya alındı (prototip, yüklenmez)"); });
    }
  };

  // ================================================================ DEPOLAR VE SUNUCULAR
  S.repos = {
    render: function () {
      var f = DH.fmt;
      var srv = D.servers.map(function (s) { return '<div class="card" style="display:flex;flex-direction:column;gap:10px"><div class="toolbar"><div class="ico ' + (s.status === "Çevrimiçi" ? "g" : "w") + '">' + svgI(I.server, 17) + '</div><div style="flex:1;min-width:0"><b translate="no">' + esc(s.id) + '</b><div class="hint mono" style="margin:0" translate="no">' + esc(s.host) + "</div></div>" + DH.pill(s.status) + "</div>" +
        '<dl class="kv"><dt>Sürüm</dt><dd>' + esc(s.ver) + "</dd><dt>Yanıt süresi</dt><dd>" + s.ms + ' ms</dd><dt>Disk</dt><dd><div class="bar' + (s.disk > 70 ? " w" : "") + '"><i style="width:' + s.disk + '%"></i></div><span class="hint">%' + s.disk + "</span></dd><dt>Sertifika bitişi</dt><dd" + (s.cert === "24.12.2026" ? ' class="v-warn"' : "") + ">" + esc(s.cert) + (s.cert === "24.12.2026" ? " · 21 gün" : "") + "</dd></dl>" +
        '<div class="toolbar"><button class="btn sm" data-toast="Bağlantı testi başarılı: ' + s.ms + ' ms">Bağlantıyı test et</button><button class="btn sm ghost" data-toast="Sertifika ayrıntısı (STRUST)">Sertifika</button></div></div>'; }).join("");
      return DH.head({ title: "Depolar ve sunucular", lead: "İçerik sunucularının durumu ve SAP'deki içerik depoları. Depo tanımları SAP'de (OAC0) yapılır, burada izlenir ve test edilir.", tech: "Fiori Elements liste raporu · ABAP: SCMS_* / OAC0",
        acts: '<button class="btn" data-toast="Tüm depolar test edildi: 5 başarılı, 1 uyarı">Tümünü test et</button>' }) +
        '<div class="grid3">' + srv + "</div>" +
        '<div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Depo</th><th>Sunucu</th><th>Belge türleri</th><th class="num">Belge</th><th class="num">Boyut</th><th class="num">Aylık büyüme</th><th>Güvenlik</th><th>Durum</th></tr></thead><tbody>' +
        D.repos.map(function (r) { return '<tr><td><b translate="no">' + r.id + "</b> " + esc(r.name) + '</td><td class="mono" translate="no">' + r.server + '</td><td><div class="chips" translate="no">' + r.types.map(function (x) { return '<span class="chip">' + x + "</span>"; }).join("") + '</div></td><td class="num">' + f(r.docs) + '</td><td class="num">' + f(r.gb) + ' GB</td><td class="num">%' + f(r.growth, 1) + "</td><td>" + esc(r.sec) + "</td><td>" + DH.pill(r.status) + "</td></tr>"; }).join("") + "</tbody></table></div></div>" +
        '<div class="grid2">' + DH.chartCard("rp-g", "Depolama büyümesi ve tahmin", "GB · kesikli çizgi 6 aylık tahmin", "") + DH.chartCard("rp-e", "İşlem hataları", "Son 30 gün · okuma / yazma hatası", "") + "</div>" +
        DH.noteBox("repos", "Depolar ve sunucular");
    },
    after: function () {
      var C = DH.C, lab = M12().concat(["Ara", "Oca", "Şub", "Mar", "Nis", "May"]);
      DH.chart("rp-g", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 46, right: 14, top: 34, bottom: 26 }, xAxis: Object.assign({ type: "category", data: lab, boundaryGap: false }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [["CS-PRD-01", 1324, 2.7], ["CS-PRD-02", 1148, 2.4]].map(function (s, i) { var real = M12().map(function (_, m) { return Math.round(s[1] * Math.pow(1 - s[2] / 100, 11 - m)); }); var fc = real.map(function () { return null; }); fc[11] = real[11]; for (var k = 1; k <= 6; k++) fc.push(Math.round(s[1] * Math.pow(1 + s[2] / 100, k)));
          return [{ name: s[0], type: "line", data: real, smooth: true, symbol: "none", itemStyle: { color: DH.PAL[i] } }, { name: s[0] + " tahmin", type: "line", data: fc, smooth: true, symbol: "none", lineStyle: { type: "dashed" }, itemStyle: { color: DH.PAL[i] } }]; }).reduce(function (a, b) { return a.concat(b); }, []) });
      var days = []; for (var d = 30; d >= 1; d--) days.push(d === 1 ? "dün" : String(d));
      DH.chart("rp-e", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 36, right: 14, top: 34, bottom: 26 }, xAxis: Object.assign({ type: "category", data: days.map(function (x, i) { return String(i + 1); }) }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "Okuma hatası", type: "bar", stack: "e", data: days.map(function (_, i) { return (i * 7) % 5 + (i === 22 ? 14 : 0); }), itemStyle: { color: C.warn } }, { name: "Yazma hatası", type: "bar", stack: "e", data: days.map(function (_, i) { return (i * 3) % 3; }), itemStyle: { color: C.bad } }] });
    }
  };

  // ================================================================ BELGE TÜRLERİ VE İNDEKSLER
  var dtSel = "ZFI_INV", dtTab = "fields";
  S.doctypes = {
    render: function () {
      var t = DH.dtype(dtSel), f = DH.fmt;
      var left = D.doctypes.map(function (x) { return '<button data-dt="' + x.id + '"' + (x.id === dtSel ? ' aria-current="true"' : "") + ">" + svgI(I.tag, 15) + "<span>" + esc(x.name) + '<br><span class="mono" style="color:var(--muted);font-weight:400" translate="no">' + x.id + " · " + x.repo + '</span></span><span class="c">' + f(x.count) + "</span></button>"; }).join("");
      var body;
      if (dtTab === "fields") body = '<div class="toolbar" style="padding:12px 16px"><span class="hint" style="margin:0;flex:1">Zorunlu alanlar yüklemede ve akışın ilk adımında kontrol edilir. Aranabilir alanlar belge gezgininde koşul olarak seçilir.</span><button class="btn sm" data-toast="SAP nesnesi ' + t.obj + ' alanlarından 3 öneri">' + svgI(I.sap, 15) + "SAP'den alan öner</button><button class=\"btn sm pri\" data-toast=\"Yeni alan eklendi\">" + svgI(I.plus, 15) + "Alan ekle</button></div>" +
        '<div class="tw"><table class="t mx"><thead><tr><th>#</th><th>Alan</th><th>Teknik ad</th><th>Tip</th><th class="num">Uzunluk</th><th class="c">Zorunlu</th><th class="c">Aranabilir</th><th>SAP kaynağı</th><th>Değer listesi</th></tr></thead><tbody>' +
        t.fields.map(function (x, i) { return '<tr><td class="sub">' + (i + 1) + "</td><td><b>" + esc(x.name) + '</b></td><td class="mono" translate="no">' + x.tech + '</td><td class="mono" translate="no">' + x.type + '</td><td class="num">' + x.len + '</td><td class="c"><input type="checkbox"' + (x.req ? " checked" : "") + ' aria-label="Zorunlu"></td><td class="c"><input type="checkbox"' + (x.srch ? " checked" : "") + ' aria-label="Aranabilir"></td><td class="mono" translate="no">' + (esc(x.src) || "—") + "</td><td>" + (x.list ? '<div class="chips">' + x.list.split(", ").map(function (o) { return '<span class="chip">' + esc(o) + "</span>"; }).join("") + "</div>" : '<span class="sub">—</span>') + "</td></tr>"; }).join("") + "</tbody></table></div>";
      else if (dtTab === "gen") body = '<div style="padding:18px" class="form">' + [["Kod", t.id], ["Ad", t.name], ["İçerik deposu", t.repo], ["SAP nesne türü", t.obj + " · " + t.objName], ["Bağlantı tablosu", "TOA01"], ["İzin verilen biçimler", "PDF, TIFF, JPG"], ["En büyük dosya", "50 MB"], ["Sürüm tutma", "Açık · en çok 10 sürüm"]].map(function (x) { return '<div class="field"><label>' + esc(x[0]) + '</label><input value="' + esc(x[1]) + '"' + (x[0] === "Kod" ? " readonly" : "") + "></div>"; }).join("") + "</div>";
      else if (dtTab === "ret") body = '<div style="padding:18px;display:flex;flex-direction:column;gap:14px"><div class="form">' + sel("rtY", "Saklama süresi", [["5", "5 yıl"], ["7", "7 yıl"], ["10", "10 yıl"], ["15", "15 yıl"], ["30", "30 yıl"], ["50", "50 yıl"]], String(t.ret)) + sel("rtB", "Süre başlangıcı", [["d", "Belge tarihi"], ["a", "Arşivleme tarihi"], ["e", "Sözleşme bitişi"]], "d") +
        sel("rtA", "Süre dolunca", [["r", "Onaylı imha (akış ile)"], ["k", "Arşivde tut, gözden geçir"], ["m", "Soğuk depoya taşı"]], "r") + '<div class="field"><label>Yasal dayanak</label><input value="Vergi Kodeksi md. 33 · muhasebe belgeleri"></div></div>' +
        '<label style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked> <span>Hukuki saklama kilidi konabilir (dava, denetim): kilitli belge silinemez ve imha edilmez</span></label></div>';
      else body = '<div style="padding:18px;display:flex;flex-direction:column;gap:14px"><div class="form">' + sel("afF", "Bağlı akış", [["", "Yok"]].concat(D.flows.map(function (x) { return [x.id, x.name + " · " + x.ver]; })), t.flow) + sel("afT", "Başlatma", [["auto", "Yüklenince otomatik"], ["man", "Kullanıcı başlatır"]], "auto") + "</div>" +
        '<div class="field"><label>Bildirimler</label><div class="chips"><span class="chip acc">Akış adımı atandığında e-posta</span><span class="chip acc">SLA aşımında yöneticiye</span><span class="chip">Saklama süresi dolmadan 90 gün önce</span></div></div></div>';
      return DH.head({ title: "Belge türleri ve indeksler", lead: "Her belge türünün deposunu, SAP nesnesini, indeks alanlarını, saklama kuralını ve bağlı akışını buradan yönetin.", tech: "Fiori Elements liste + nesne sayfası · Z tabloları + OAC2/OAC3",
        acts: '<button class="btn" data-toast="İndeks yenileme işi planlandı: bu gece 01:00">İndeksleri yeniden oluştur</button><button class="btn pri" data-toast="Yeni belge türü taslağı açıldı">' + svgI(I.plus, 16) + "Yeni belge türü</button>" }) +
        '<div class="gside"><div class="card"><div class="tree">' + left + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="grid4">' +
        DH.kpi({ l: "Belge", v: f(t.count), n: "Depo: " + t.repo }) + DH.kpi({ l: "İndeks alanı", v: String(t.fields.length), n: "Zorunlu: " + t.fields.filter(function (x) { return x.req; }).length }) +
        DH.kpi({ l: "İndeksi eksik", v: f(t.missing), n: "Oran: %" + f(t.missing / t.count * 100, 2), cls: t.missing ? "v-warn" : "v-good" }) + DH.kpi({ l: "Saklama", v: t.ret + " " + T("yıl"), n: "Belge tarihinden" }) + "</div>" +
        '<div class="card flush">' + DH.tabs("dtTabs", [["fields", "İndeks alanları"], ["gen", "Genel"], ["ret", "Saklama ve imha"], ["flow", "Akış ve bildirim"]], dtTab) + body + "</div></div></div>" +
        DH.noteBox("doctypes", "Belge türleri ve indeksler");
    },
    after: function () {
      document.querySelectorAll("[data-dt]").forEach(function (b) { b.addEventListener("click", function () { dtSel = b.getAttribute("data-dt"); DH.render(); }); });
      document.querySelectorAll("#dtTabs [data-tab]").forEach(function (b) { b.addEventListener("click", function () { dtTab = b.getAttribute("data-tab"); DH.render(); }); });
    }
  };
})();
