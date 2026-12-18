/* DocHub prototip – ekranlar 2: akış tasarımcısı, akış izleme, yetkilendirme, sistem, mimari */
(function () {
  "use strict";
  var DH = window.DH, D = window.DHDATA, S = DH.screens, esc = DH.esc, I = DH.ICON, svgI = DH.svgI, T = DH.T, sel = DH.sel, opt = DH.opt;

  // ================================================================ AKIŞ TASARIMCISI
  var selNode = "n3", simTimer = null, curFlow = "WF01";
  var KIND = {
    start: ["Başlangıç", "play", "g"], end: ["Bitiş", "stop", "n"], task: ["Kullanıcı görevi", "user", ""], parallel: ["Paralel onay", "split", ""], gateway: ["Koşul", "diamond", "w"],
    review: ["Belge inceleme", "review", ""], final: ["Nihai sürüm", "final", "g"],
    esign: ["E-imza", "pen", "v"], sap: ["SAP işlemi", "sap", ""], mail: ["Bildirim", "mail", ""], timer: ["Bekleme / zamanlayıcı", "clock", ""], sub: ["Alt akış", "flow", ""]
  };
  function nodeHalf(n) { return n.kind === "start" || n.kind === "end" ? 22 : n.kind === "gateway" ? 34 : 28; }
  function byId(id) { return D.nodes.filter(function (n) { return n.id === id; })[0]; }
  function canvasSvg(hl) {
    var edges = D.edges.map(function (e) {
      var a = byId(e[0]), b = byId(e[1]), p, lx, ly;
      if (e[3]) { // geri dönüş (iade)
        var off = e[4] || 40, ax = a.x - (a.kind === "gateway" ? 34 : 100), bx = b.x - 100; p = "M" + ax + " " + a.y + " H" + off + " V" + (b.y + (e[4] ? 10 : 0)) + " H" + bx; lx = off + 6; ly = (a.y + b.y) / 2 + (e[4] ? 40 : 0);
        return '<path d="' + p + '" fill="none" stroke="#C0392B" stroke-width="1.6" stroke-dasharray="5 4" marker-end="url(#arR)"/><text x="' + lx + '" y="' + ly + '" font-size="12" fill="#AA0808">' + esc(e[2]) + "</text>";
      }
      var y1 = a.y + nodeHalf(a), y2 = b.y - nodeHalf(b), my = Math.round((y1 + y2) / 2);
      p = a.x === b.x ? "M" + a.x + " " + y1 + " V" + y2 : "M" + a.x + " " + y1 + " V" + my + " H" + b.x + " V" + y2;
      lx = (a.x + b.x) / 2 + (b.x > a.x ? 30 : -60); ly = my - 6;
      var on = hl && hl.indexOf(e[0]) >= 0 && hl.indexOf(e[1]) >= 0;
      return '<path d="' + p + '" fill="none" stroke="' + (on ? "#0064D9" : "#8396A8") + '" stroke-width="' + (on ? 2.6 : 1.6) + '" marker-end="url(#' + (on ? "arA" : "ar") + ')"/>' + (e[2] ? '<text x="' + lx + '" y="' + ly + '" font-size="12" font-weight="600" fill="#475E75">' + esc(e[2]) + "</text>" : "");
    }).join("");
    var nodes = D.nodes.map(function (n) {
      var s = n.id === selNode, on = hl && hl.indexOf(n.id) >= 0, st = s ? "#0064D9" : on ? "#3BB27B" : "#8396A8", sw = s || on ? 3 : 1.4, g;
      if (n.kind === "start" || n.kind === "end") {
        g = '<circle cx="' + n.x + '" cy="' + n.y + '" r="22" fill="' + (n.kind === "start" ? "#F5FAE5" : "#EFF1F2") + '" stroke="' + st + '" stroke-width="' + (n.kind === "end" ? sw + 2 : sw) + '"/>' +
          '<text x="' + (n.x + 32) + '" y="' + (n.y - 2) + '" font-size="13" font-weight="600" fill="#1D2D3E">' + esc(n.label) + '</text><text x="' + (n.x + 32) + '" y="' + (n.y + 14) + '" font-size="11" fill="#556B82">' + esc(n.sub) + "</text>";
      } else if (n.kind === "gateway") {
        g = '<polygon points="' + n.x + "," + (n.y - 34) + " " + (n.x + 34) + "," + n.y + " " + n.x + "," + (n.y + 34) + " " + (n.x - 34) + "," + n.y + '" fill="#FFF8D6" stroke="' + st + '" stroke-width="' + sw + '"/><text x="' + n.x + '" y="' + (n.y + 5) + '" font-size="16" text-anchor="middle" fill="#A93E00">?</text>' +
          '<text x="' + (n.x + 44) + '" y="' + (n.y - 2) + '" font-size="13" font-weight="600" fill="#1D2D3E">' + esc(n.label) + '</text><text x="' + (n.x + 44) + '" y="' + (n.y + 14) + '" font-size="11" fill="#556B82">' + esc(n.sub) + "</text>";
      } else {
        var fill = n.kind === "esign" ? "#F1ECFF" : n.kind === "sap" ? "#E6F7F7" : n.kind === "review" ? "#EBF8FF" : n.kind === "final" ? "#F5FAE5" : "#FFFFFF", dash = n.kind === "esign" ? ' stroke-dasharray="6 4"' : "";
        g = '<rect x="' + (n.x - 100) + '" y="' + (n.y - 28) + '" width="200" height="56" rx="10" fill="' + fill + '" stroke="' + (n.kind === "esign" && !s ? "#5D36FF" : st) + '" stroke-width="' + sw + '"' + dash + "/>" +
          (n.kind === "parallel" ? '<rect x="' + (n.x - 96) + '" y="' + (n.y - 24) + '" width="192" height="48" rx="8" fill="none" stroke="#B8C4D0" stroke-width="1"/>' : "") +
          '<text x="' + n.x + '" y="' + (n.y - 3) + '" font-size="13" font-weight="600" text-anchor="middle" fill="#1D2D3E">' + esc(n.label) + '</text><text x="' + n.x + '" y="' + (n.y + 14) + '" font-size="11" text-anchor="middle" fill="#556B82">' + esc(n.sub.length > 34 ? n.sub.slice(0, 33) + "…" : n.sub) + "</text>" +
          (n.sla ? '<text x="' + (n.x + 94) + '" y="' + (n.y - 34) + '" font-size="10" text-anchor="end" fill="#556B82">SLA: ' + n.sla + " sa</text>" : "");
      }
      return '<g class="node" data-node="' + n.id + '" tabindex="0" role="button" aria-label="' + esc(n.label) + '">' + g + "</g>";
    }).join("");
    var vh = Math.max.apply(null, D.nodes.map(function (n) { return n.y; })) + 50;
    return '<svg viewBox="0 0 780 ' + vh + '" role="img" aria-label="Akış diyagramı"><defs>' +
      '<marker id="ar" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="#8396A8"/></marker>' +
      '<marker id="arA" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="#0064D9"/></marker>' +
      '<marker id="arR" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="#C0392B"/></marker></defs>' + edges + nodes + "</svg>";
  }
  function propsHtml() {
    var n = byId(selNode), k = KIND[n.kind], h = '<div class="toolbar"><div class="ico ' + k[2] + '">' + svgI(I[k[1]], 16) + '</div><b style="flex:1">' + esc(k[0]) + "</b>" + (n.kind === "esign" ? DH.pill("Planlandı") : "") + "</div>" +
      '<div class="field"><label for="pfN">Adım adı</label><input id="pfN" value="' + esc(n.label) + '"></div>';
    if (n.kind === "task" || n.kind === "parallel") {
      h += sel("pfA", "Atama", [["unitmgr", "Belgenin biriminin yöneticisi"], ["role", "Rol + belgenin organizasyonu"], ["sector", "Belgenin sektör yöneticisi"], ["user", "Belirli kullanıcı"], ["prev", "Önceki adımı yapanın yöneticisi"]], n.kind === "parallel" ? "role" : n.id === "n2" ? "role" : "unitmgr") +
        sel("pfR", "Rol", D.roles.map(function (r) { return [r.id, r.name]; }), n.id === "n2" ? "R04" : n.kind === "parallel" ? "R05" : "R03") +
        (n.kind === "parallel" ? sel("pfP", "Tamamlanma kuralı", [["all", "Tümü onaylamalı"], ["any", "Biri yeterli"], ["maj", "Çoğunluk"]], "all") : "") +
        '<div class="form"><div class="field"><label for="pfS">SLA (saat)</label><input id="pfS" type="number" value="' + (n.sla || 8) + '"></div>' + sel("pfE", "SLA aşılınca", [["n", "Yöneticiye bildir"], ["d", "Yöneticiye devret"], ["a", "Otomatik onayla"]], "n") + "</div>" +
        '<div class="field"><label>Kararlar</label><div class="chips">' + (n.decisions || "Onayla").split(", ").map(function (x) { return '<span class="chip acc">' + esc(x) + "</span>"; }).join("") + '<button class="chip" data-toast="Karar eklendi">+</button></div></div>' +
        '<div class="field"><label>Form</label><input value="' + esc(n.form || "") + '" readonly></div>' +
        '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Vekâlet kuralları uygulanır</span></label>';
    } else if (n.kind === "review") {
      h += sel("pfM", "Düzenleme modu", [["track", "Değişiklik izleyerek düzenleme"], ["suggest", "Yalnız öneri ve yorum"], ["ro", "Salt okunur inceleme"]], n.mode || "track") +
        '<div class="field"><label>Katılımcılar</label><input value="' + esc(n.who || "") + '" readonly></div>' +
        sel("pfC", "Birlikte çalışma", [["co", "Aynı anda ortak düzenleme"], ["seq", "Sırayla (teslim al / teslim et)"]], "co") +
        sel("pfK", "Değişiklikleri kim kabul eder", [["owner", "Hukuk müşaviri (adımın sahibi)"], ["author", "Belge sahibi"], ["auto", "Tur sonunda otomatik"]], "owner") +
        '<div class="form"><div class="field"><label for="pfS">SLA (saat)</label><input id="pfS" type="number" value="' + (n.sla || 24) + '"></div><div class="field"><label for="pfR">En çok tur</label><input id="pfR" type="number" value="3"></div></div>' +
        '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Tur bitince ara sürüm oluştur (v0.x)</span></label>' +
        '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Önceki turla otomatik karşılaştırma göster</span></label>' +
        (n.ext ? '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Dış katılımcı süreli ve e-posta doğrulamalı bağlantıyla katılır</span></label>' : "");
    } else if (n.kind === "final") {
      h += sel("pfV2", "Sürüm numarası", [["major", "Ana sürüm (v1.0, v2.0 …)"], ["keep", "Son ara sürümü koru"]], "major") +
        ["Açık değişiklik varsa adımı durdur", "Tüm değişiklikleri kabul et, izleri temizle", "PDF/A'ya dönüştür", "Belgeyi kilitle (değişiklik yalnız yeni akışla)", "Ara sürümleri denetim için sakla, okuyuculardan gizle", "SAP nesnesine bağla (VBAK / sözleşme kaydı)"].map(function (x) { return '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>' + esc(x) + "</span></label>"; }).join("") +
        '<div class="field"><label>Kabinete dosyala</label><input value="Sözleşmeler / {Şirket} / {İl} / {Sözleşme} / Ana sözleşme" class="mono" readonly></div>';
    } else if (n.kind === "gateway") {
      h += '<div class="field"><label>Koşul</label><div class="toolbar"><span class="chip">Tutar (WRBTR)</span><span class="chip">&gt;</span><span class="chip" translate="no">50.000.000 UZS</span></div></div>' +
        '<div class="tw"><table class="t"><thead><tr><th>Dal</th><th>Hedef adım</th></tr></thead><tbody><tr><td>Evet</td><td>Müdür + finans direktörü</td></tr><tr><td>Hayır</td><td>Birim müdürü onayı</td></tr></tbody></table></div>' +
        '<p class="hint" style="margin:0">Koşullarda indeks alanları, belge türü, sektör, birim ve önceki kararlar kullanılabilir.</p>';
    } else if (n.kind === "esign") {
      h += sel("pfV", "Sağlayıcı", [["", "Seçilecek"], ["eimzo", "E-IMZO (Özbekistan)"], ["tr", "e-imza / mobil imza (Türkiye)"]], "") + '<div class="field"><label>İmzalayanlar</label><input value="Önceki adımlarda onay verenler" readonly></div>' +
        sel("pfB", "İmza biçimi", [["pades", "PAdES-LT (PDF içinde)"], ["cades", "CAdES (ayrı imza dosyası)"]], "pades") + '<p class="hint" style="margin:0">Sağlayıcı bağlanana kadar bu adım atlanır ve akış geçmişine “atlandı” yazılır.</p>';
    } else if (n.kind === "sap") {
      h += sel("pfX", "SAP işlemi", [["inv", "Gelen faturayı kaydet (BAPI_INCOMINGINVOICE_CREATE)"], ["fi", "FI belgesi kaydet (BAPI_ACC_DOCUMENT_POST)"], ["st", "SAP nesnesinin durumunu güncelle"], ["z", "Özel fonksiyon (Z)"]], "inv") +
        '<div class="tw"><table class="t"><thead><tr><th>İndeks alanı</th><th>SAP parametresi</th></tr></thead><tbody>' + [["Şirket kodu", "HEADERDATA-COMP_CODE"], ["Satıcı", "HEADERDATA-DIFF_INV"], ["Fatura no", "HEADERDATA-REF_DOC_NO"], ["Tutar", "HEADERDATA-GROSS_AMOUNT"]].map(function (x) { return "<tr><td>" + esc(x[0]) + '</td><td class="mono" translate="no">' + x[1] + "</td></tr>"; }).join("") + "</tbody></table></div>" +
        sel("pfH", "Hata olursa", [["r", "3 kez yeniden dene, sonra yöneticiye görev"], ["s", "Akışı durdur"]], "r");
    } else if (n.kind === "start") {
      h += sel("pfT", "Tetikleyici", [["up", "Belge yüklendiğinde"], ["man", "Kullanıcı başlatır"], ["sap", "SAP olayı (BOR / RAP olayı)"], ["tm", "Zamanlanmış"]], "up") + '<div class="field"><label>Belge türleri</label><div class="chips"><span class="chip acc" translate="no">ZFI_INV</span></div></div>' +
        '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Kullanıcı elle de başlatabilir</span></label>';
    } else {
      h += sel("pfZ", "Belge durumu", [["a", "Arşivlendi"], ["s", "İmzalı"]], "a") + '<label style="display:flex;gap:8px;align-items:center;font-size:13px"><input type="checkbox" checked> <span>Belge sahibine e-posta gönder</span></label>';
    }
    return h + '<div class="toolbar"><button class="btn sm bad" data-toast="Adım silindi (prototip)">Adımı sil</button><span class="spacer"></span><button class="btn sm pri" data-toast="Adım güncellendi">Uygula</button></div>';
  }
  S.designer = {
    render: function () {
      var pal = Object.keys(KIND).map(function (k) { var x = KIND[k]; return '<button data-pal="' + k + '"><span class="ico ' + x[2] + '">' + svgI(I[x[1]], 15) + "</span><span>" + esc(x[0]) + (k === "esign" ? "<small>Planlandı</small>" : "") + "</span></button>"; }).join("");
      return DH.head({ title: "Akış tasarımcısı", lead: "Onay akışlarını adım adım tasarlayın. Bir adıma tıklayınca sağda ayarları açılır; atamalar sektör, birim ve role göre belgeden otomatik çözülür.", tech: "Özel sayfa (UI5 + SVG tuval) · ABAP akış motoru",
        acts: '<button class="btn" id="dsVal">' + svgI(I.check, 16) + 'Doğrula</button><button class="btn" id="dsSim">' + svgI(I.play, 16) + 'Simüle et</button><button class="btn" data-toast="Taslak kaydedildi: v4">Kaydet</button><button class="btn pri" data-toast="v4 yayınlandı. Açık örnekler v3 ile devam eder.">Yayınla</button>' }) +
        '<div class="card" style="padding:12px 16px"><div class="toolbar"><div class="field" style="flex:0 1 320px"><select id="dsFlow" aria-label="Akış">' + D.flows.map(function (f) { return opt(f.id, f.name + " · " + f.ver, f.id === curFlow); }).join("") + '</select></div>' +
        DH.pill("Yayında") + '<span class="chip">v3 yayında · v4 taslak</span><span class="chip" translate="no">' + esc(D.flowGraphs && D.flowGraphs[curFlow] ? D.flowGraphs[curFlow].type : "") + '</span><span class="spacer"></span><span class="hint" style="margin:0">Son değişiklik: <span translate="no">Malika Yusupova</span> · 21.11.2026</span></div></div>' +
        '<div class="designer"><div class="card palette-card"><h2>Adımlar</h2><p class="hint">Tuvale sürükleyin</p><div class="palette">' + pal + "</div></div>" +
        '<div class="card" style="padding:10px;min-width:0"><div class="canvas" id="canvas">' + canvasSvg() + '</div><div class="legend-row" style="padding:8px 4px 0"><span>— akış</span><span style="color:#AA0808">- - iade</span><span>◇ koşul</span><span style="color:#5D36FF">▭ kesikli: planlanan adım</span></div></div>' +
        '<div class="card props" id="props">' + propsHtml() + "</div></div>" +
        DH.noteBox("designer", "Akış tasarımcısı");
    },
    after: function () {
      function bindNodes() {
        document.querySelectorAll("#canvas [data-node]").forEach(function (g) {
          function pickN() { selNode = g.getAttribute("data-node"); redraw(); var p = document.getElementById("props"); p.innerHTML = propsHtml(); DH.translateDom(p); }
          g.addEventListener("click", pickN); g.addEventListener("keydown", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); pickN(); } });
        });
      }
      function redraw(hl) { var c = document.getElementById("canvas"); if (!c) return; c.innerHTML = canvasSvg(hl); DH.translateDom(c); bindNodes(); }
      bindNodes();
      document.querySelectorAll("[data-pal]").forEach(function (b) { b.addEventListener("click", function () { DH.toast("Adımı tuvale sürükleyip bırakın, sonra okla bağlayın"); }); });
      document.getElementById("dsFlow").addEventListener("change", function (e) { var g = D.flowGraphs[e.target.value]; if (!g) { e.target.value = curFlow; DH.toast("Prototipte “Gelen fatura onayı” ve “Sözleşme onayı” çizildi"); return; } curFlow = e.target.value; D.nodes = g.nodes; D.edges = g.edges; selNode = g.nodes[1].id; DH.render(); });
      document.getElementById("dsVal").addEventListener("click", function () { DH.toast("Doğrulama: 0 hata, 1 uyarı (E-imza adımının sağlayıcısı seçilmedi)"); });
      document.getElementById("dsSim").addEventListener("click", function () {
        var path = curFlow === "WF02" ? ["s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8"] : ["n1", "n2", "n3", "n5", "n6", "n7", "n8"], i = 0; clearInterval(simTimer);
        DH.toast(curFlow === "WF02" ? "Simülasyon: açık değişiklik yok, onay yolu" : "Simülasyon: 120 mn UZS tutarlı örnek fatura");
        simTimer = setInterval(function () { if (!document.getElementById("canvas")) { clearInterval(simTimer); return; } i++; redraw(path.slice(0, i)); if (i >= path.length) { clearInterval(simTimer); DH.toast(curFlow === "WF02" ? "Simülasyon tamamlandı: belge v1.0 olarak kilitlendi" : "Simülasyon tamamlandı: 7 adım, tahmini süre 41 sa"); } }, 650);
      });
    }
  };

  // ================================================================ AKIŞ İZLEME
  S.flows = {
    render: function () {
      var f = DH.fmt;
      var defs = D.flows.map(function (x) { return '<tr><td><b>' + esc(x.name) + '</b><div class="sub mono" translate="no">' + x.id + " · " + esc(x.type) + "</div></td><td>" + esc(x.ver) + "</td><td>" + DH.pill(x.status) + '</td><td class="num">' + x.running + '</td><td class="num">' + (x.avgH ? f(x.avgH, 1) + " sa" : "—") + '</td><td class="num">' + (x.sla ? "%" + f(x.sla, 1) : "—") + '</td><td><button class="btn sm" data-go="designer">Tasarımcıda aç</button></td></tr>'; }).join("");
      var inst = D.instances.map(function (x) { var d = DH.doc(x.doc), fl = D.flows.filter(function (y) { return y.id === x.flow; })[0]; return '<tr class="click" data-go="doc-' + d.no + '"><td class="mono" translate="no">' + x.id + "</td><td>" + esc(fl.name) + '<div class="sub" translate="no">' + esc(d.id) + "</div></td><td>" + esc(x.step) + '</td><td translate="no">' + esc(DH.user(x.who).name) + '</td><td class="num">' + f(x.age, 1) + " sa</td><td>" + DH.pill(x.status === "Tamamlandı" ? "Tamamlandı" : x.sla) + "</td></tr>"; }).join("");
      return DH.head({ title: "Akış izleme", lead: "Yayındaki akışlar, açık örnekler ve gecikmeler. Gecikmiş bir adımı hatırlatabilir ya da başka kişiye devredebilirsiniz.", tech: "Fiori Elements liste raporu + ECharts",
        acts: '<button class="btn" data-toast="Gecikmiş 23 adım için hatırlatma gönderildi">Gecikenlere hatırlat</button>' }) +
        '<div class="grid4">' + DH.kpi({ l: "Açık akış", v: "137", n: "Bugün başlatılan: 41" }) + DH.kpi({ l: "Ortalama süre", v: f(19.6, 1) + " " + T("sa"), n: "Gelen fatura onayı" }) + DH.kpi({ l: "SLA uyumu", v: "%" + f(92.4, 1), n: "Hedef: %95", cls: "v-warn" }) + DH.kpi({ l: "Gecikmiş adım", v: "23", n: "En çok: Hukuk incelemesi", cls: "v-bad" }) + "</div>" +
        '<div class="grid2">' + DH.chartCard("fl-b", "Darboğaz: adımda bekleyen", "Açık örnek sayısı · renk SLA durumuna göre", "") + DH.chartCard("fl-t", "Başlatılan ve tamamlanan", "Son 30 gün · günlük", "") + "</div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Akış tanımları</h2><button class="btn sm pri" data-go="designer">' + svgI(I.plus, 15) + 'Yeni akış</button></div><div class="tw"><table class="t"><thead><tr><th>Akış</th><th>Sürüm</th><th>Durum</th><th class="num">Açık</th><th class="num">Ort. süre</th><th class="num">SLA</th><th></th></tr></thead><tbody>' + defs + "</tbody></table></div></div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Açık örnekler</h2><button class="btn sm" data-toast="Seçili adımlar devredildi">Devret</button></div><div class="tw"><table class="t"><thead><tr><th>Örnek</th><th>Akış / belge</th><th>Bekleyen adım</th><th>Atanan</th><th class="num">Bekleme</th><th>SLA</th></tr></thead><tbody>' + inst + "</tbody></table></div></div>" +
        DH.noteBox("flows", "Akış izleme");
    },
    after: function () {
      var C = DH.C;
      DH.chart("fl-b", { tooltip: Object.assign({ trigger: "axis", axisPointer: { type: "shadow" } }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 10, right: 16, top: 34, bottom: 10, containLabel: true },
        xAxis: Object.assign({ type: "value" }, DH.AX), yAxis: Object.assign({ type: "category", data: ["İK doğrulaması", "Hukuk incelemesi", "Müdür + finans direktörü", "Birim müdürü onayı", "İndeks kontrolü"] }, DH.AX),
        series: [{ name: "Zamanında", type: "bar", stack: "x", data: [18, 9, 21, 38, 22], itemStyle: { color: "#3BB27B" } }, { name: "Riskte", type: "bar", stack: "x", data: [2, 4, 6, 5, 1], itemStyle: { color: "#E9B10C" } }, { name: "Gecikmiş", type: "bar", stack: "x", data: [0, 9, 7, 6, 1], itemStyle: { color: C.bad } }] });
      var dd = []; for (var i = 1; i <= 30; i++) dd.push(String(i));
      DH.chart("fl-t", { tooltip: Object.assign({ trigger: "axis" }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 36, right: 14, top: 34, bottom: 26 }, xAxis: Object.assign({ type: "category", data: dd, boundaryGap: false }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "Başlatılan", type: "line", smooth: true, symbol: "none", data: dd.map(function (_, i) { return i % 7 > 4 ? 6 + i % 3 : 38 + (i * 7) % 15; }), areaStyle: { color: DH.grad("#0064D922", "#0064D900") } }, { name: "Tamamlanan", type: "line", smooth: true, symbol: "none", data: dd.map(function (_, i) { return i % 7 > 4 ? 4 + i % 2 : 35 + (i * 5) % 14; }) }] });
    }
  };

  // ================================================================ ORGANİZASYON
  var orgSel = "EN";
  S.org = {
    render: function () {
      var cnt = function (unitIds) { return D.users.filter(function (u) { return unitIds.indexOf(u.unit) >= 0; }).length; };
      var tree = '<button data-org="H"' + (orgSel === "H" ? ' aria-current="true"' : "") + ">" + svgI(I.org, 15) + "<span translate=\"no\">" + esc(D.company.name) + '</span><span class="c">' + D.users.length + "</span></button>" +
        D.sectors.map(function (s) { var us = D.units.filter(function (u) { return u.sector === s.id; });
          return '<button class="l1" data-org="' + s.id + '"' + (orgSel === s.id ? ' aria-current="true"' : "") + ">" + svgI(I.group, 15) + "<span>" + esc(s.name) + '</span><span class="c">' + cnt(us.map(function (u) { return u.id; })) + "</span></button>" +
            us.map(function (u) { return '<button class="l2" data-org="' + u.id + '"' + (orgSel === u.id ? ' aria-current="true"' : "") + "><span>" + esc(u.name) + '</span><span class="c">' + cnt([u.id]) + "</span></button>"; }).join(""); }).join("");
      var det, users;
      if (orgSel === "H") { det = '<dl class="kv"><dt>Tür</dt><dd>Şirket</dd><dt>Şirket kodu</dt><dd translate="no">1000</dd><dt>Sektör</dt><dd>' + D.sectors.length + "</dd><dt>Birim</dt><dd>" + D.units.length + "</dd></dl>"; users = D.users; }
      else if (orgSel.indexOf("-") < 0) { var s = DH.sector(orgSel); var us = D.units.filter(function (u) { return u.sector === s.id; }).map(function (u) { return u.id; });
        det = '<dl class="kv"><dt>Tür</dt><dd>Sektör</dd><dt>Şirket kodu</dt><dd translate="no">' + s.code + '</dd><dt>Sektör yöneticisi</dt><dd translate="no">' + esc(DH.user(s.head).name) + "</dd><dt>Birim</dt><dd>" + us.length + "</dd><dt>Üst düzey</dt><dd translate=\"no\">" + esc(D.company.name) + "</dd></dl>"; users = D.users.filter(function (u) { return us.indexOf(u.unit) >= 0; }); }
      else { var u = DH.unit(orgSel); det = '<dl class="kv"><dt>Tür</dt><dd>Birim</dd><dt>Masraf yeri</dt><dd class="mono" translate="no">' + u.cc + '</dd><dt>Birim yöneticisi</dt><dd translate="no">' + esc(DH.user(u.mgr).name) + "</dd><dt>Üst düzey</dt><dd>" + esc(DH.sector(u.sector).name) + "</dd></dl>"; users = D.users.filter(function (x) { return x.unit === u.id; }); }
      var name = orgSel === "H" ? D.company.name : orgSel.indexOf("-") < 0 ? DH.sector(orgSel).name : DH.orgPath(orgSel);
      return DH.head({ title: "Organizasyon", lead: "Şirket, sektör ve birim yapısı. Roller bu yapıya göre kapsamlanır: “kendi birimi”, “kendi sektörü” ya da “tümü”.", tech: "Fiori Elements ağaç tablo · ZDH_ORG",
        acts: '<button class="btn" data-toast="SAP organizasyon yönetiminden eşitlendi: 2 değişiklik">SAP OM\'den eşitle</button><button class="btn pri" data-toast="Yeni birim taslağı">' + svgI(I.plus, 16) + "Birim ekle</button>" }) +
        DH.assume("Organizasyon SAP İK organizasyon yönetiminden (PA/OM) gece eşitlenir; SAP İK kullanılmıyorsa bu ekrandan elle yönetilir.") +
        '<div class="gside"><div class="card"><div class="tree">' + tree + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2>' + esc(name) + '</h2><button class="btn sm" data-toast="Düzenleme açıldı">Düzenle</button></div>' + det + "</div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Kullanıcılar</h2><button class="btn sm" data-toast="Kullanıcı ekleme penceresi">' + svgI(I.plus, 15) + "Kullanıcı ekle</button></div>" +
        '<div class="tw"><table class="t"><thead><tr><th>Kullanıcı</th><th>Unvan</th><th>Birim</th><th>Roller</th><th>Durum</th></tr></thead><tbody>' +
        users.map(function (u) { return '<tr class="click" data-go="users"><td><b translate="no">' + esc(u.name) + '</b><div class="sub mono" translate="no">' + u.sap + "</div></td><td>" + esc(u.title) + "</td><td>" + esc(DH.orgPath(u.unit)) + '</td><td><div class="chips">' + u.roles.map(function (r) { return '<span class="chip">' + esc(D.roles.filter(function (x) { return x.id === r[0]; })[0].name) + "</span>"; }).join("") + "</div></td><td>" + DH.pill(u.status) + "</td></tr>"; }).join("") +
        "</tbody></table></div></div>" +
        '<div class="card"><h2>Bu düzeye bağlı kurallar</h2><p class="hint">Bu düzeyde tanımlı kurallar alt birimlere de geçer.</p><div class="chips"><span class="chip acc">Gelen fatura · 50 mn UZS üstü finans onayı</span><span class="chip acc">Personel özlük · yalnız İK birimleri</span><span class="chip">İndirmede filigran zorunlu</span></div></div></div></div>' +
        DH.noteBox("org", "Organizasyon");
    },
    after: function () { document.querySelectorAll("[data-org]").forEach(function (b) { b.addEventListener("click", function () { orgSel = b.getAttribute("data-org"); DH.render(); }); }); }
  };

  // ================================================================ ROLLER VE İZİNLER
  var roleSel = "R04", roleTab = "docs";
  function hasPerm(role, type, a) { var p = role.perms["*"] || role.perms[type] || ""; return p.indexOf(a) >= 0; }
  S.roles = {
    render: function () {
      var r = D.roles.filter(function (x) { return x.id === roleSel; })[0];
      var left = D.roles.map(function (x) { return '<button data-role="' + x.id + '"' + (x.id === roleSel ? ' aria-current="true"' : "") + ">" + svgI(I.shield, 15) + "<span>" + esc(x.name) + '</span><span class="c">' + x.users + "</span></button>"; }).join("");
      var body;
      if (roleTab === "docs") body = '<div class="toolbar" style="padding:12px 16px"><span class="hint" style="margin:0;flex:1">Kapsam, rol kullanıcıya atanırken seçilir (kendi birimi, kendi sektörü, belirli birimler, tümü). Burada rolün izin verdiği eylemler tanımlanır.</span><button class="btn sm" data-toast="Rol kopyalandı">Kopyala</button></div>' +
        '<div class="tw"><table class="t mx"><thead><tr><th>Belge türü</th>' + D.actions.map(function (a) { return '<th class="c">' + esc(a[1]) + "</th>"; }).join("") + "</tr></thead><tbody>" +
        D.doctypes.map(function (t) { return "<tr><td><b>" + esc(t.name) + '</b><div class="sub mono" translate="no">' + t.id + "</div></td>" + D.actions.map(function (a) { return '<td class="c"><input type="checkbox"' + (hasPerm(r, t.id, a[0]) ? " checked" : "") + ' aria-label="' + esc(t.name + " · " + a[1]) + '"></td>'; }).join("") + "</tr>"; }).join("") + "</tbody></table></div>";
      else if (roleTab === "fields") body = '<div class="tw"><table class="t"><thead><tr><th>Belge türü</th><th>Alan</th><th>Kural</th><th>Bu rolde</th></tr></thead><tbody>' +
        [["Personel özlük belgesi", "Brüt ücret", "Gizle", r.sensitive ? "Görünür" : "Gizli"], ["Personel özlük belgesi", "Personel no", "Maskele (son 4 hane)", r.sensitive ? "Görünür" : "Maskeli"], ["Gelen fatura", "Tutar", "Salt okunur", r.perms.ZFI_INV && r.perms.ZFI_INV.indexOf("E") >= 0 ? "Düzenlenebilir" : "Salt okunur"], ["Hukuki sözleşme", "Karşı taraf", "Salt okunur", "Salt okunur"]].map(function (x) { return "<tr><td>" + esc(x[0]) + "</td><td>" + esc(x[1]) + "</td><td>" + esc(x[2]) + "</td><td>" + DH.pill(x[3] === "Gizli" ? "Kilitli" : "Aktif").replace(/>[^<]*<\/span>$/, ">" + esc(x[3]) + "</span>") + "</td></tr>"; }).join("") + '</tbody></table></div><div class="toolbar" style="padding:12px 16px"><button class="btn sm" data-toast="Alan kuralı eklendi">' + svgI(I.plus, 15) + "Alan kuralı ekle</button></div>";
      else if (roleTab === "app") body = '<div style="padding:18px;display:grid;grid-template-columns:repeat(auto-fill,minmax(240px,1fr));gap:10px">' + [["Belge türü ve indeks yönetimi", r.admin], ["Depo ve sunucu yönetimi", r.admin], ["Akış tasarlama ve yayınlama", r.designer || r.id === "R01"], ["Rol ve yetki yönetimi", r.id === "R01"], ["Organizasyon yönetimi", r.id === "R01"], ["Denetim günlüğünü görme", r.audit || r.id === "R01"], ["Rapor oluşturma", r.admin || r.audit], ["Toplu indirme", r.admin || r.audit], ["Saklama kilidi koyma", r.id === "R01" || r.id === "R02"]].map(function (x, i) { return '<label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="ap' + i + '"' + (x[1] ? " checked" : "") + "> <span>" + esc(x[0]) + "</span></label>"; }).join("") + "</div>";
      else if (roleTab === "cab") { var cp = r.admin ? "VCUAX" : r.id === "R03" ? "VCU" : r.id === "R04" || r.id === "R10" ? "VCU" : r.id === "R07" || r.id === "R06" ? "V" : "";
        var ep = { R01: "IOHGXA", R02: "A", R03: "HG", R10: "IOH", R07: "A" }[r.id] || "";
        body = '<div class="toolbar" style="padding:12px 16px"><span class="hint" style="margin:0;flex:1">Kabinet izni klasör ağacında aşağı doğru devralınır. Klasörde ayrıca kişi veya birim eklenebilir, devralma kesilebilir.</span></div><div class="tw"><table class="t mx"><thead><tr><th>Kabinet</th>' + [["V", "Görüntüle"], ["C", "Klasör oluştur"], ["U", "Belge ekle"], ["A", "Yetki yönet"], ["X", "Sil"]].map(function (a) { return '<th class="c">' + esc(a[1]) + "</th>"; }).join("") + "</tr></thead><tbody>" +
          ["Sözleşmeler", "Personel dosyaları", "Projeler", "Gelen-giden evrak"].map(function (c, ci) { return "<tr><td><b>" + esc(c) + "</b></td>" + "VCUAX".split("").map(function (a) { var on = cp.indexOf(a) >= 0 && !(ci === 1 && !r.sensitive && !r.admin); return '<td class="c"><input type="checkbox"' + (on ? " checked" : "") + ' aria-label="' + esc(c) + '"></td>'; }).join("") + "</tr>"; }).join("") + "</tbody></table></div>" +
          '<h2 style="font-size:15px;margin:0;padding:16px 16px 8px">Gelen-giden evrak işlemleri</h2><div style="padding:0 16px 16px;display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:10px">' + [["I", "Gelen evrak kaydet"], ["O", "Giden evrak kaydet"], ["H", "Havale et"], ["G", "Gizli evrakı görür"], ["X", "Evrak kaydını iptal et"], ["A", "Tüm birimlerin evrakını görür"]].map(function (x, i) { return '<label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="ev' + i + '"' + (ep.indexOf(x[0]) >= 0 ? " checked" : "") + "> <span>" + esc(x[1]) + "</span></label>"; }).join("") + "</div>"; }
      else if (roleTab === "share") { var lvl = r.admin ? 3 : r.id === "R03" || r.id === "R05" ? 2 : r.id === "R04" || r.id === "R10" || r.id === "R08" ? 1 : 0;
        body = '<div style="padding:18px;display:flex;flex-direction:column;gap:14px"><div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(260px,1fr));gap:10px">' + [["Kurum içi kişiyle paylaşabilir", lvl >= 1], ["Dış e-posta adresine gönderebilir", lvl >= 2], ["Süreli bağlantı oluşturabilir", lvl >= 1], ["Parolasız bağlantı oluşturabilir", lvl >= 3], ["İndirme izni verebilir", lvl >= 2], ["Klasör paylaşabilir", lvl >= 2], ["Başkalarının paylaşımını iptal edebilir", lvl >= 3]].map(function (x, i) { return '<label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="sp' + i + '"' + (x[1] ? " checked" : "") + "> <span>" + esc(x[0]) + "</span></label>"; }).join("") + "</div>" +
          '<div class="form">' + sel("spD", "En uzun bağlantı süresi", [["1", "24 saat"], ["7", "7 gün"], ["30", "30 gün"]], lvl >= 3 ? "30" : "7") + sel("spG", "Dışarı paylaşılabilen en yüksek gizlilik", [["1", "Genel"], ["2", "Kuruma özel"], ["3", "Gizli"]], lvl >= 3 ? "2" : "1") + "</div></div>"; }
      else body = '<div class="tw"><table class="t"><thead><tr><th>Kullanıcı</th><th>Kapsam</th><th>Geçerlilik</th></tr></thead><tbody>' + D.users.filter(function (u) { return u.roles.some(function (x) { return x[0] === r.id; }); }).map(function (u) { var a = u.roles.filter(function (x) { return x[0] === r.id; })[0]; return '<tr><td><b translate="no">' + esc(u.name) + '</b><div class="sub">' + esc(DH.orgPath(u.unit)) + '</div></td><td><span class="chip acc">' + esc(a[1]) + "</span></td><td>01.01.2026 – 31.12.2027</td></tr>"; }).join("") + "</tbody></table></div>";
      return DH.head({ title: "Roller ve izinler", lead: "Rol, belge türü başına hangi eylemlere izin verildiğini tanımlar. Kişiye rol atanırken kapsam (sektör, birim) belirlenir; ikisi birlikte etkin yetkiyi verir.", tech: "Fiori Elements nesne sayfası · ZCL_DH_AUTH + CDS erişim kontrolü (DCL)",
        acts: '<button class="btn" data-go="effective">Yetki analizi</button><button class="btn pri" data-toast="Yeni rol taslağı">' + svgI(I.plus, 16) + "Yeni rol</button>" }) +
        '<div class="gside"><div class="card"><div class="tree">' + left + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2>' + esc(r.name) + '</h2><span class="chip mono" translate="no">' + r.id + '</span><button class="btn sm pri" data-toast="Rol kaydedildi, değişiklik denetim günlüğüne yazıldı">Kaydet</button></div><p class="hint" style="margin:0">' + esc(r.desc) + " · " + r.users + " kullanıcı</p></div>" +
        '<div class="card flush">' + DH.tabs("rlTabs", [["docs", "Belge izinleri"], ["cab", "Kabinet ve evrak"], ["share", "Paylaşım"], ["fields", "Alan kısıtları"], ["app", "Uygulama izinleri"], ["users", "Atanan kullanıcılar"]], roleTab) + body + "</div>" +
        '<div class="legend-row">' + D.actions.map(function (a) { return "<span><b translate=\"no\">" + a[0] + "</b> " + esc(a[1]) + "</span>"; }).join("") + "</div></div></div>" +
        DH.noteBox("roles", "Roller ve izinler");
    },
    after: function () {
      document.querySelectorAll("[data-role]").forEach(function (b) { b.addEventListener("click", function () { roleSel = b.getAttribute("data-role"); DH.render(); }); });
      document.querySelectorAll("#rlTabs [data-tab]").forEach(function (b) { b.addEventListener("click", function () { roleTab = b.getAttribute("data-tab"); DH.render(); }); });
    }
  };
  DH.hasPerm = hasPerm;

  // ================================================================ KULLANICILAR
  var userSel = "U02";
  S.users = {
    render: function () {
      var u = DH.user(userSel);
      var rows = D.users.map(function (x) { return '<tr class="click' + (x.id === userSel ? " sel" : "") + '" data-user="' + x.id + '"><td><b translate="no">' + esc(x.name) + '</b><div class="sub mono" translate="no">' + x.sap + "</div></td><td>" + esc(DH.orgPath(x.unit)) + '</td><td><div class="chips">' + x.roles.map(function (r) { return '<span class="chip">' + esc(D.roles.filter(function (y) { return y.id === r[0]; })[0].name) + "</span>"; }).join("") + '</div></td><td translate="no">' + x.lang.toUpperCase() + "</td><td>" + DH.pill(x.status) + "</td></tr>"; }).join("");
      var asg = u.roles.map(function (r) { var ro = D.roles.filter(function (y) { return y.id === r[0]; })[0]; return "<tr><td><b>" + esc(ro.name) + "</b></td><td>" + sel("sc" + r[0], "Kapsam", [["Kendi birimi", "Kendi birimi"], ["Kendi sektörü", "Kendi sektörü"], ["Belirli birimler", "Belirli birimler"], ["Tümü", "Tümü"]], r[1]).replace('<label for="sc' + r[0] + '">Kapsam</label>', "") + '</td><td>01.01.2026 – 31.12.2027</td><td><button class="btn sm ghost bad" data-toast="Rol ataması kaldırıldı" aria-label="Kaldır">' + svgI(I.x, 14) + "</button></td></tr>"; }).join("");
      return DH.head({ title: "Kullanıcılar", lead: "Kullanıcılar SAP kullanıcılarıdır. Burada rollerini kapsamıyla atar, vekâlet ve geçici yetki verirsiniz.", tech: "Fiori Elements liste raporu + nesne sayfası",
        acts: '<button class="btn" data-toast="SAP kullanıcıları eşitlendi: 3 yeni">SAP\'den eşitle</button><button class="btn pri" data-toast="Kullanıcı ekleme penceresi">' + svgI(I.plus, 16) + "Kullanıcı ekle</button>" }) +
        '<div class="card"><div class="filters" style="grid-template-columns:repeat(4,minmax(0,1fr)) auto">' + '<div class="field"><label for="usQ">Ad veya SAP kullanıcısı</label><input id="usQ" placeholder="Ara"></div>' + sel("usS", "Sektör", [["", "Tümü"]].concat(D.sectors.map(function (s) { return [s.id, s.name]; })), "") + sel("usR", "Rol", [["", "Tümü"]].concat(D.roles.map(function (s) { return [s.id, s.name]; })), "") + sel("usSt", "Durum", [["", "Tümü"], ["Aktif", "Aktif"], ["Kilitli", "Kilitli"]], "") + '<button class="btn pri" data-toast="Filtre uygulandı">Ara</button></div></div>' +
        '<div class="g21" style="align-items:start"><div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Kullanıcı</th><th>Sektör / birim</th><th>Roller</th><th>Dil</th><th>Durum</th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="toolbar"><div class="avatar" style="display:grid;place-items:center" translate="no">' + u.name.split(" ").map(function (x) { return x[0]; }).join("") + '</div><div style="flex:1;min-width:0"><b translate="no">' + esc(u.name) + '</b><div class="hint" style="margin:0">' + esc(u.title) + "</div></div>" + DH.pill(u.status) + "</div>" +
        '<dl class="kv" style="margin-top:12px"><dt>SAP kullanıcısı</dt><dd class="mono" translate="no">' + u.sap + "</dd><dt>Organizasyon</dt><dd>" + esc(DH.orgPath(u.unit)) + "</dd><dt>Son giriş</dt><dd>" + esc(u.last) + "</dd><dt>Dil</dt><dd translate=\"no\">" + u.lang.toUpperCase() + "</dd></dl></div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Rol atamaları</h2><button class="btn sm" data-toast="Rol atama penceresi">' + svgI(I.plus, 15) + 'Rol ata</button></div><div class="tw"><table class="t"><thead><tr><th>Rol</th><th>Kapsam</th><th>Geçerlilik</th><th></th></tr></thead><tbody>' + asg + "</tbody></table></div></div>" +
        '<div class="card"><h2>Vekâlet</h2><p class="hint">İzindeyken görevleriniz vekile gider. Vekil sizin belge yetkilerinizi kullanmaz, yalnız akış görevlerini alır.</p><div class="form"><div class="field"><label for="vkU">Vekil</label><select id="vkU">' + D.users.map(function (x) { return opt(x.id, x.name, x.id === "U03"); }).join("") + '</select></div><div class="field"><label for="vkD">Tarih aralığı</label><input id="vkD" value="10.12.2026 – 14.12.2026"></div></div></div>' +
        '<div class="toolbar"><button class="btn" data-go="effective">Etkin yetkilerini gör</button><button class="btn bad" data-toast="Kullanıcı kilitlendi">Kilitle</button></div></div></div>' +
        DH.noteBox("users", "Kullanıcılar");
    },
    after: function () { document.querySelectorAll("[data-user]").forEach(function (b) { b.addEventListener("click", function () { userSel = b.getAttribute("data-user"); DH.effUser = userSel; DH.render(); }); }); }
  };

  // ================================================================ YETKİ ANALİZİ
  var effCell = null;
  S.effective = {
    render: function () {
      var uid = DH.effUser || "U02", u = DH.user(uid), locked = u.status === "Kilitli";
      function src(t, a) { var out = []; u.roles.forEach(function (r) { var ro = D.roles.filter(function (y) { return y.id === r[0]; })[0]; if (hasPerm(ro, t, a)) out.push(ro.name + " · " + r[1]); }); return out; }
      function scopeText(r) { return r === "Kendi birimi" ? DH.orgPath(u.unit) : r === "Kendi sektörü" ? DH.sector(DH.unit(u.unit).sector).name : r === "Tümü" ? T("Tüm şirket") : T("Belirli birimler"); }
      var grid = D.doctypes.map(function (t) { var scopes = []; return "<tr><td><b>" + esc(t.name) + "</b></td>" + D.actions.map(function (a) { var s = src(t.id, a[0]); s.forEach(function (x) { if (scopes.indexOf(x.split(" · ")[1]) < 0) scopes.push(x.split(" · ")[1]); });
        return '<td class="c"><button class="btn sm ghost" style="width:34px;justify-content:center" data-cell="' + t.id + "|" + a[0] + '" aria-label="' + esc(t.name + " · " + a[1]) + '">' + (locked && s.length ? '<span class="deny">✕</span>' : s.length ? '<span class="yes">✓</span>' : '<span class="no">–</span>') + "</button></td>"; }).join("") +
        "<td>" + (scopes.length ? scopes.map(function (x) { return '<span class="chip">' + esc(scopeText(x)) + "</span>"; }).join(" ") : '<span class="sub">—</span>') + "</td></tr>"; }).join("");
      var why = "";
      if (effCell) { var p = effCell.split("|"), t = DH.dtype(p[0]), a = D.actions.filter(function (x) { return x[0] === p[1]; })[0], s = src(p[0], p[1]);
        why = '<div class="card"><h2>' + esc(t.name) + " · " + esc(a[1]) + "</h2>" + (locked ? '<p class="v-bad"><b>Reddedildi</b> · <span>Kullanıcı kilitli. Kilit tüm rollerin önüne geçer.</span></p>' : s.length ? '<p class="v-good"><b>İzinli</b></p><ul style="margin:0;padding-left:18px;display:flex;flex-direction:column;gap:4px">' + s.map(function (x) { var q = x.split(" · "); return "<li><b>" + esc(q[0]) + "</b> · <span>Kapsam: " + esc(scopeText(q[1])) + "</span></li>"; }).join("") + "</ul>" : '<p class="v-bad"><b>İzin yok</b> · <span>Kullanıcının hiçbir rolü bu eylemi vermiyor.</span></p>') + "</div>"; }
      return DH.head({ title: "Yetki analizi", lead: "Bir kullanıcının hangi belge türünde ne yapabildiğini ve bu yetkinin hangi rolden, hangi kapsamla geldiğini gösterir. Hücreye tıklayın.", tech: "Özel sayfa · ZCL_DH_AUTH=>EXPLAIN" }) +
        '<div class="card"><div class="filters" style="grid-template-columns:repeat(3,minmax(0,1fr)) auto">' + '<div class="field"><label for="efU">Kullanıcı</label><select id="efU">' + D.users.map(function (x) { return opt(x.id, x.name + " · " + x.sap, x.id === uid); }).join("") + "</select></div>" +
        '<div class="field"><label>Organizasyon</label><input readonly value="' + esc(DH.orgPath(u.unit)) + '"></div><div class="field"><label for="efD">Belge ile test et</label><input id="efD" placeholder="Örn. DOC-2026-004756"></div><button class="btn pri" id="efGo">Test et</button></div><div id="efRes"></div></div>' +
        '<div class="g21" style="align-items:start"><div class="card flush"><div class="tw"><table class="t mx"><thead><tr><th>Belge türü</th>' + D.actions.map(function (a) { return '<th class="c" title="' + esc(a[1]) + '">' + esc(a[1]) + "</th>"; }).join("") + "<th>Kapsam</th></tr></thead><tbody>" + grid + "</tbody></table></div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0">' + (why || '<div class="card"><p class="hint" style="margin:0">Ayrıntı için tablodaki bir hücreye tıklayın.</p></div>') +
        '<div class="card"><h2>Değerlendirme sırası</h2><ol style="margin:0;padding-left:18px;display:flex;flex-direction:column;gap:6px;font-size:13px"><li>Kullanıcı kilitli mi?</li><li>Belgede hukuki saklama kilidi var mı? (silme ve imha engellenir)</li><li>Rollerin bu belge türü ve eylem için izni var mı?</li><li>Belgenin sektör ve birimi rol kapsamında mı?</li><li>Belgenin gizlilik seviyesi kullanıcının seviyesini aşıyor mu?</li><li>Belgeye özel erişim verilmiş mi?</li><li>Alan kısıtları uygulanır (gizle, maskele, salt okunur).</li></ol></div></div></div>' +
        DH.noteBox("effective", "Yetki analizi");
    },
    after: function () {
      document.getElementById("efU").addEventListener("change", function (e) { DH.effUser = e.target.value; effCell = null; DH.render(); });
      document.querySelectorAll("[data-cell]").forEach(function (b) { b.addEventListener("click", function () { effCell = b.getAttribute("data-cell"); DH.render(); }); });
      document.getElementById("efGo").addEventListener("click", function () {
        var v = document.getElementById("efD").value.trim() || "DOC-2026-004756", d = DH.doc(v.replace(/^DOC-2026-00/, "")), u = DH.user(DH.effUser || "U02"), out = document.getElementById("efRes");
        if (!d) { out.innerHTML = '<p class="v-bad" style="margin:12px 0 0">' + esc(T("Belge bulunamadı.")) + "</p>"; return; }
        var ok = u.status !== "Kilitli" && u.roles.some(function (r) { var ro = D.roles.filter(function (y) { return y.id === r[0]; })[0]; if (!hasPerm(ro, d.type, "V")) return false; if (r[1] === "Tümü") return true; if (r[1] === "Kendi sektörü") return DH.unit(d.unit).sector === DH.unit(u.unit).sector; if (r[1] === "Kendi birimi") return d.unit === u.unit; return false; });
        out.innerHTML = '<div class="assume" style="margin-top:12px;' + (ok ? "background:var(--good-soft);border-color:#CDE6B5;color:var(--good)" : "background:var(--bad-soft);border-color:#F2C2D6;color:var(--bad)") + '"><div><b>' + esc(T(ok ? "Görebilir" : "Göremez")) + '</b> · <span translate="no">' + esc(d.id + " · " + d.title) + "</span> · " + esc(DH.orgPath(d.unit)) + "</div></div>";
        DH.translateDom(out);
      });
    }
  };

  // ================================================================ ENTEGRASYONLAR
  S.integ = {
    render: function () {
      var cards = [
        ["sap", "SAP ArchiveLink", "Bağlı", "Belge ile SAP nesnesi arasındaki bağlantı (TOA01–TOA03). Yükleme ve okuma ArchiveLink üzerinden."],
        ["server", "SAP Content Server (HTTP)", "Bağlı", "3 sunucu, 6 depo. İmzalı ve süreli adreslerle okuma."],
        ["org", "SAP İK organizasyonu", "Bağlı", "Sektör, birim ve yönetici bilgisi her gece eşitlenir."],
        ["key", "Kurumsal oturum (SSO)", "Bağlı", "SAP oturumu ile giriş; Fiori Launchpad üzerinden."],
        ["mail", "E-posta bildirimleri", "Bağlı", "Görev atama, SLA aşımı ve saklama uyarıları (SAPconnect)."],
        ["pen", "E-imza", "Planlandı", "E-IMZO (Özbekistan) veya Türkiye e-imza / mobil imza. PAdES uzun süreli imza."],
        ["scan", "OCR ve otomatik indeksleme", "Planlandı", "Taranan belgeden fatura no, tarih, tutar gibi alanları okuyup öneri olarak doldurur."],
        ["link", "Dış sistem API'si", "Bağlı", "Diğer uygulamalar için OData / REST: belge yükle, ara, oku."],
        ["upload", "Tarama istasyonları", "Bağlı", "2 istasyon · barkodlu toplu tarama ve geç arşivleme."]
      ];
      return DH.head({ title: "Entegrasyonlar", lead: "SAP ve dış sistemlerle bağlantılar. Planlanan entegrasyonlar için ekranlar ve akış adımları hazır; sağlayıcı seçilince bağlanacak.", tech: "Fiori Elements liste · ZDH_INT_CFG" }) +
        '<div class="grid3">' + cards.map(function (c) { var p = c[2] === "Planlandı"; return '<div class="card int-card"><div class="top"><div class="ico ' + (p ? "v" : "g") + '">' + svgI(I[c[0]], 17) + "</div><b>" + esc(c[1]) + "</b>" + DH.pill(c[2]) + "</div><p>" + esc(c[3]) + '</p><div class="toolbar"><button class="btn sm" data-toast="' + (p ? "Sağlayıcı seçimi bekleniyor" : "Bağlantı testi başarılı") + '">' + (p ? "Hazırlık durumu" : "Test et") + '</button><button class="btn sm ghost" data-toast="Yapılandırma sayfası">Yapılandır</button></div></div>'; }).join("") + "</div>" +
        '<div class="card flush"><div class="toolbar" style="padding:12px 16px;border-bottom:1px solid var(--line)"><h2 style="margin:0;font-size:15px;flex:1">Son entegrasyon çağrıları</h2></div><div class="tw"><table class="t"><thead><tr><th>Zaman</th><th>Entegrasyon</th><th>İşlem</th><th class="num">Süre</th><th>Sonuç</th></tr></thead><tbody>' +
        [["09:31:12", "SAP Content Server (HTTP)", "get · Z1", 38, "Başarılı"], ["09:30:58", "SAP ArchiveLink", "ARCHIV_CONNECTION_INSERT", 112, "Başarılı"], ["09:29:40", "E-posta bildirimleri", "Görev atandı · MAYDIN", 210, "Başarılı"], ["09:12:05", "SAP Content Server (HTTP)", "create · Z4", 5012, "Hata"], ["08:55:31", "Dış sistem API'si", "POST /documents", 640, "Başarılı"], ["02:00:00", "SAP İK organizasyonu", "Gece eşitleme · 2 değişiklik", 18200, "Başarılı"]].map(function (x) { return "<tr><td>" + x[0] + "</td><td>" + esc(x[1]) + '</td><td class="mono" translate="no">' + esc(x[2]) + '</td><td class="num">' + DH.fmt(x[3]) + " ms</td><td>" + DH.pill(x[4]) + "</td></tr>"; }).join("") + "</tbody></table></div></div>" +
        DH.noteBox("integ", "Entegrasyonlar");
    }
  };

  // ================================================================ DENETİM GÜNLÜĞÜ
  S.audit = {
    render: function () {
      return DH.head({ title: "Denetim günlüğü", lead: "Kim, hangi belgeye, ne zaman, hangi kanaldan erişti. Kayıtlar değiştirilemez ve 10 yıl saklanır.", tech: "Fiori Elements liste raporu · ZDH_AUDIT (yalnız ekleme)",
        acts: '<button class="btn" data-toast="Excel dosyası hazırlandı">' + svgI(I.download, 16) + "Excel</button>" }) +
        '<div class="card"><div class="filters">' + sel("auU", "Kişi", [["", "Tümü"]].concat(D.users.map(function (u) { return [u.id, u.name]; })), "") + sel("auE", "İşlem", [["", "Tümü"], ["V", "Görüntüledi"], ["D", "İndirdi"], ["U", "Yükledi"], ["E", "İndeks değiştirdi"], ["!", "Erişim reddedildi"], ["R", "Rol atadı"]], "") +
        sel("auC", "Kanal", [["", "Tümü"], ["Fiori", "Fiori"], ["SAP GUI (OAOR)", "SAP GUI (OAOR)"], ["API", "API"]], "") + '<div class="field"><label for="auD">Tarih</label><input id="auD" value="03.12.2026"></div><div class="field"><label for="auB">Belge no</label><input id="auB" placeholder="DOC-…"></div><button class="btn pri" id="auGo">Ara</button></div></div>' +
        DH.chartCard("au-c", "Saat bazında işlem", "Bugün · işlem türüne göre", "s") +
        '<div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Zaman</th><th>Kişi</th><th>İşlem</th><th>Hedef</th><th>Kanal</th><th>IP</th></tr></thead><tbody id="auBody"></tbody></table></div></div>' +
        DH.noteBox("audit", "Denetim günlüğü");
    },
    after: function () {
      function rows() {
        var u = document.getElementById("auU").value, e = document.getElementById("auE").value, c = document.getElementById("auC").value, b = document.getElementById("auB").value.trim();
        var list = D.audit.filter(function (a) { return (!u || a.user === u) && (!e || a.code === e) && (!c || a.ch === c) && (!b || a.target.indexOf(b) >= 0); });
        var tb = document.getElementById("auBody");
        tb.innerHTML = list.map(function (a) { return "<tr><td>" + esc(a.time) + '</td><td translate="no">' + esc(DH.user(a.user).name) + "</td><td>" + (a.code === "!" ? DH.pill("Erişim reddedildi") : esc(a.ev)) + '</td><td class="mono" translate="no">' + esc(a.target) + "</td><td>" + esc(a.ch) + '</td><td class="mono" translate="no">' + a.ip + "</td></tr>"; }).join("") || '<tr><td colspan="6" style="padding:24px;text-align:center;color:var(--muted)">Kayıt yok.</td></tr>';
        DH.translateDom(tb);
      }
      rows();
      document.getElementById("auGo").addEventListener("click", rows);
      ["auU", "auE", "auC"].forEach(function (id) { document.getElementById(id).addEventListener("change", rows); });
      var C = DH.C, hrs = []; for (var h = 7; h <= 19; h++) hrs.push((h < 10 ? "0" : "") + h + ":00");
      function s(b, a) { return hrs.map(function (_, i) { return Math.round(b * Math.max(0.1, Math.sin((i + 0.5) / 4)) + (i * a) % 9); }); }
      DH.chart("au-c", { tooltip: Object.assign({ trigger: "axis", axisPointer: { type: "shadow" } }, DH.TT), legend: { top: 0, textStyle: { color: C.muted } }, grid: { left: 40, right: 14, top: 34, bottom: 24 }, xAxis: Object.assign({ type: "category", data: hrs }, DH.AX), yAxis: Object.assign({ type: "value" }, DH.AX),
        series: [{ name: "Görüntüledi", type: "bar", stack: "a", data: s(320, 7) }, { name: "İndirdi", type: "bar", stack: "a", data: s(80, 5) }, { name: "Yükledi", type: "bar", stack: "a", data: s(60, 3) }, { name: "Erişim reddedildi", type: "bar", stack: "a", data: s(4, 2), itemStyle: { color: C.bad } }] });
    }
  };

  // ================================================================ AYARLAR
  S.config = {
    render: function () {
      function grp(title, inner) { return '<div class="card" style="display:flex;flex-direction:column;gap:12px"><h2>' + esc(title) + '</h2><div class="form">' + inner + "</div></div>"; }
      function inp(id, l, v, h) { return '<div class="field"><label for="' + id + '">' + esc(l) + '</label><input id="' + id + '" value="' + esc(v) + '">' + (h ? '<span class="help">' + esc(h) + "</span>" : "") + "</div>"; }
      function chk(id, l, on) { return '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="' + id + '"' + (on ? " checked" : "") + "> <span>" + esc(l) + "</span></label>"; }
      return DH.head({ title: "Ayarlar", lead: "Uygulama genelindeki parametreler. Değişiklikler denetim günlüğüne yazılır.", tech: "Fiori Elements nesne sayfası · ZDH_CONFIG", acts: '<button class="btn pri" data-toast="Ayarlar kaydedildi">Kaydet</button>' }) +
        '<div class="grid2">' +
        grp("Dil ve bölge", sel("cfL", "Varsayılan dil", [["uz", "O'zbekcha"], ["ru", "Русский"], ["tr", "Türkçe"], ["en", "English"]], "uz") + inp("cfZ", "Saat dilimi", "Asia/Tashkent (UTC+5)") + inp("cfF", "Tarih biçimi", "GG.AA.YYYY", "Kullanıcı dili ayarı önceliklidir") + inp("cfC", "Varsayılan para birimi", "UZS") +
          '<div class="field full"><label>Desteklenen diller</label><div class="chips" translate="no"><span class="chip acc">Türkçe</span><span class="chip acc">English</span><span class="chip acc">Русский</span><span class="chip acc">O\'zbekcha (Z1)</span></div><span class="help">Özbekçe için SAP\'de müşteri dili tanımlanır (Basis). SAP standart metinleri İngilizce görünür.</span></div>') +
        grp("Yükleme", inp("cfM", "En büyük dosya", "50 MB") + inp("cfT", "İzin verilen biçimler", "PDF, TIFF, JPG, PNG, DOCX, XLSX, DWG") + chk("cfV", "Yüklemede virüs taraması (SAP VSI)", true) + chk("cfP", "PDF/A'ya dönüştür (uzun süreli saklama)", false)) +
        grp("Güvenlik", inp("cfS", "Paylaşım bağlantısı süresi", "7 gün") + inp("cfO", "Oturum zaman aşımı", "30 dk") + chk("cfW", "İndirilen ve yazdırılan belgeye filigran ekle (kişi, tarih)", true) + chk("cfX", "Toplu indirmede yönetici onayı iste (100 belge üstü)", true)) +
        grp("Numaralandırma ve saklama", inp("cfN", "Belge numarası biçimi", "DOC-{YYYY}-{NNNNNN}") + inp("cfR", "Varsayılan saklama süresi", "10 yıl") + chk("cfI", "İmha öncesi onay akışı zorunlu", true) + chk("cfH", "Silinen belgeyi 30 gün çöp kutusunda tut", true)) +
        "</div>" + DH.noteBox("config", "Ayarlar");
    }
  };

  // ================================================================ MİMARİ VE VARSAYIMLAR (prototip şeridi)
  DH.arch = function () {
    function box(x, y, w, h, t1, t2, fill, stroke) { return '<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + h + '" rx="10" fill="' + fill + '" stroke="' + stroke + '"/><text x="' + (x + w / 2) + '" y="' + (y + h / 2 - (t2 ? 3 : -4)) + '" text-anchor="middle" font-size="12" font-weight="600" fill="#1D2D3E">' + t1 + "</text>" + (t2 ? '<text x="' + (x + w / 2) + '" y="' + (y + h / 2 + 13) + '" text-anchor="middle" font-size="10.5" fill="#556B82">' + t2 + "</text>" : ""); }
    function ar(x1, y1, x2, y2) { return '<path d="M' + x1 + " " + y1 + " L" + x2 + " " + y2 + '" stroke="#8396A8" stroke-width="1.5" fill="none" marker-end="url(#aa)"/>'; }
    var svg = '<div class="tw"><svg viewBox="0 0 700 430" style="width:100%;min-width:560px" role="img" aria-label="Mimari"><defs><marker id="aa" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="#8396A8"/></marker></defs>' +
      box(230, 10, 240, 48, "Fiori Launchpad · tarayıcı", "TR · EN · RU · UZ", "#FFFFFF", "#B8C4D0") + ar(350, 58, 350, 82) +
      box(200, 84, 300, 52, "DocHub Fiori uygulaması", "UI5 · Fiori Elements · ECharts · SVG tuval", "#EBF8FF", "#0064D9") + ar(350, 136, 350, 160) +
      box(230, 162, 240, 44, "OData V4 · RAP servisi", "ZUI_DH_*", "#FFFFFF", "#B8C4D0") + ar(350, 206, 350, 228) +
      '<rect x="20" y="230" width="660" height="110" rx="12" fill="#F5F6F7" stroke="#D5DCE3"/><text x="34" y="250" font-size="11" font-weight="700" fill="#556B82">ABAP (S/4HANA)</text>' +
      box(34, 260, 150, 66, "Yetki", "ZCL_DH_AUTH + DCL", "#FFFFFF", "#B8C4D0") + box(196, 260, 150, 66, "İndeks ve arama", "ZDH_INDEX", "#FFFFFF", "#B8C4D0") + box(358, 260, 150, 66, "Akış motoru", "ZDH_WF_*", "#F1ECFF", "#5D36FF") + box(520, 260, 146, 66, "ArchiveLink", "SCMS_* · TOA01", "#FFFFFF", "#B8C4D0") +
      ar(593, 326, 593, 370) + box(500, 372, 186, 48, "SAP Content Server", "HTTP 0047 · 3 sunucu", "#E6F7F7", "#00A3A3") +
      ar(433, 326, 433, 370) + box(330, 372, 156, 48, "SAP iş nesneleri", "BKPF · VBAK · EKKO · PA", "#FFFFFF", "#B8C4D0") +
      ar(110, 326, 110, 370) + box(20, 372, 170, 48, "E-imza · OCR", "planlandı", "#FFFFFF", "#5D36FF") +
      ar(270, 326, 270, 370) + box(200, 372, 120, 48, "E-posta", "SAPconnect", "#FFFFFF", "#B8C4D0") + "</svg></div>";
    var qs = [["İndeksler nerede tutulacak?", "Önerim: belge kimliğine bağlı Z tablosu (ZDH_INDEX). Content Server yalnız dosya saklar; DMS sınıflandırması kullanılıyorsa ona da bağlanabiliriz."],
      ["Akış motoru", "Önerim: kendi ABAP akış motorumuz (tasarımcıyla birebir uyumlu, lisans gerektirmez). Alternatifler: SAP Business Workflow ya da SAP Build Process Automation (BTP lisansı)."],
      ["Organizasyon kaynağı", "SAP İK organizasyon yönetimi (PA/OM) kullanılıyor mu? Kullanılmıyorsa sektör ve birimleri uygulamada yönetiriz."],
      ["SAP sürümü", "Filo projesi gibi S/4HANA ve RAP varsaydım. ECC ise OData SEGW ile yapılır."],
      ["Online belge düzenleyici", "Sözleşme incelemesi için tarayıcı içi düzenleyici: kurum içi OnlyOffice / Collabora mı, Microsoft 365 mi? Değişiklik izleme her ikisinde de korunur."],
      ["E-imza sağlayıcısı", "E-IMZO (Özbekistan) mı, Türkiye e-imza mı, ikisi birden mi?"],
      ["Mevcut belgeler", "Bugün Content Server'daki belgelerin indeks bilgisi nerede (TOA01, OAOR, Excel)? İlk yükleme bu kaynaktan yapılır."]];
    DH.modal("<h3>Mimari ve varsayımlar</h3>" + svg + '<h3 style="font-size:16px">Karar bekleyen konular</h3><ol style="margin:0;padding-left:20px;display:flex;flex-direction:column;gap:8px">' + qs.map(function (q) { return "<li><b>" + esc(q[0]) + "</b><br><span style=\"color:var(--muted)\">" + esc(q[1]) + "</span></li>"; }).join("") + '</ol><div class="row"><button class="btn pri" data-close>Kapat</button></div>');
  };
})();
