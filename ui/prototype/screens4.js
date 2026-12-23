/* DocHub prototip – ekranlar 4: sözleşme inceleme (değişiklik izleme, ara/ana sürüm), belge takibi, sözleşme akışı grafiği */
(function () {
  "use strict";
  var DH = window.DH, D = window.DHDATA, S = DH.screens, esc = DH.esc, I = DH.ICON, svgI = DH.svgI, T = DH.T;
  I.review = "M4 20h4l10-10-4-4L4 16zM13 7l4 4M15 20h5";
  I.final = "M6 11h12v10H6zM8 11V7a4 4 0 0 1 8 0v4M9 16l2 2 4-4";

  // ---------------------------------------------------------------- akış grafikleri (tasarımcı)
  D.flowGraphs = {
    WF01: { nodes: D.nodes, edges: D.edges, type: "ZFI_INV" },
    WF02: { type: "ZLG_CTR, ZSD_CTR", nodes: [
      { id: "s1", kind: "start", x: 380, y: 44, label: "Sözleşme taslağı yüklendi", sub: "ZLG_CTR · kabinetten veya SAP'den" },
      { id: "s2", kind: "review", x: 380, y: 132, label: "Hukuk incelemesi", sub: "Online düzenleme · değişiklik izleme", sla: 24, mode: "track", who: "Hukuk müşaviri (belgenin sektörü)" },
      { id: "s3", kind: "review", x: 380, y: 226, label: "Karşı taraf görüşü", sub: "Süreli bağlantı · yorum ve öneri", sla: 72, mode: "suggest", who: "Dış taraf (e-posta doğrulamalı)", ext: true },
      { id: "s4", kind: "gateway", x: 380, y: 326, label: "Açık değişiklik var mı?", sub: "Kabul bekleyen değişiklik sayısı > 0" },
      { id: "s5", kind: "parallel", x: 380, y: 428, label: "Hukuk müdürü + finans onayı", sub: "Paralel · ikisi de onaylamalı", sla: 24, decisions: "Onayla, Reddet", form: "Salt okunur" },
      { id: "s6", kind: "esign", x: 380, y: 518, label: "E-imza", sub: "Planlandı · iki taraf imzalar", sla: 48 },
      { id: "s7", kind: "final", x: 380, y: 608, label: "Nihai sürüm", sub: "v1.0 · kilitli · PDF/A" },
      { id: "s8", kind: "end", x: 380, y: 690, label: "Kabinete dosyalandı", sub: "Sözleşmeler / … / Ana sözleşme" }],
      edges: [["s1", "s2"], ["s2", "s3"], ["s3", "s4"], ["s4", "s5", "Hayır"], ["s6", "s7"], ["s5", "s6"], ["s7", "s8"], ["s4", "s2", "Evet: yeni tur", true], ["s5", "s2", "Reddet: revizyon", true, 70]] }
  };

  // ---------------------------------------------------------------- sözleşme metni ve değişiklikler
  var CH0 = [
    { id: "c1", p: 1, kind: "del", txt: "30 (otuz)", by: "U08", round: "Hukuk turu 2", note: "" },
    { id: "c2", p: 1, kind: "ins", txt: "45 (kırk beş)", by: "U08", round: "Hukuk turu 2", note: "Satış biriminin talebi" },
    { id: "c3", p: 2, kind: "ins", txt: " Gecikme cezası, sözleşme bedelinin %10'unu aşamaz.", by: "EXT", round: "Karşı taraf", note: "Buxoro Invest önerisi" },
    { id: "c4", p: 3, kind: "del", txt: "Taşkent Ticaret Mahkemesi", by: "U08", round: "Hukuk turu 2", note: "" },
    { id: "c5", p: 3, kind: "ins", txt: "Taşkent Uluslararası Tahkim Merkezi (TIAC)", by: "U08", round: "Hukuk turu 2", note: "Tahkim maddesi şirket standardı" },
    { id: "c6", p: 4, kind: "ins", txt: " Kişisel veriler Özbekistan Kişisel Veriler Kanunu'na uygun işlenir.", by: "U03", round: "Hukuk turu 2", note: "" }
  ];
  var CH = CH0.map(function (c) { return Object.assign({ st: "Bekliyor" }, c); });
  var PARAS = [
    ["Madde 1 · Konu", "Satıcı, ekteki şartnameye uygun 2.400 adet beton blok ve montaj hizmetini Alıcı'ya teslim eder."],
    ["Madde 4 · Ödeme", "Alıcı, faturanın tebliğinden itibaren {c1}{c2} gün içinde ödemeyi Satıcı'nın banka hesabına yapar."],
    ["Madde 7 · Gecikme", "Teslimin gecikmesi halinde Satıcı, geciken her gün için sözleşme bedelinin %0,1'i oranında ceza öder.{c3}"],
    ["Madde 11 · Uyuşmazlıklar", "Bu sözleşmeden doğan uyuşmazlıklarda {c4}{c5} yetkilidir."],
    ["Madde 12 · Gizlilik", "Taraflar sözleşme kapsamında edindikleri bilgileri üçüncü kişilerle paylaşmaz.{c6}"]
  ];
  var AUTH = { U08: ["Zeynep Koç", "#5D36FF"], U03: ["Murat Aydın", "#00A3A3"], EXT: ["Buxoro Invest (dış)", "#E9730C"] };
  function chSpan(c) {
    var a = AUTH[c.by], col = a[1];
    if (c.st === "Kabul edildi") return c.kind === "ins" ? esc(c.txt) : "";
    if (c.st === "Reddedildi") return c.kind === "del" ? esc(c.txt) : "";
    var st = c.kind === "ins" ? "color:" + col + ";text-decoration:underline;background:" + col + "14" : "color:#AA0808;text-decoration:line-through;background:#AA080810";
    return '<span data-ch="' + c.id + '" title="' + esc(a[0] + " · " + c.round) + '" style="' + st + ';cursor:pointer;border-radius:3px;padding:0 1px">' + esc(c.txt) + "</span>";
  }
  function docHtml(showMarks) {
    return PARAS.map(function (p) {
      var body = esc(p[1]).replace(/\{(c\d)\}/g, function (_, id) { var c = CH.filter(function (x) { return x.id === id; })[0]; if (!showMarks) { return c.kind === "ins" ? (c.st === "Reddedildi" ? "" : esc(c.txt)) : (c.st === "Reddedildi" ? esc(c.txt) : ""); } return chSpan(c); });
      return '<p style="margin:0 0 12px"><b>' + esc(p[0]) + "</b><br>" + body + "</p>";
    }).join("");
  }
  var VERS = [
    ["v0.1", "Bekzod Tursunov", "İlk taslak (satış)", "01.12.2026 10:12", "Taslak", 0],
    ["v0.2", "Zeynep Koç", "Hukuk turu 1 · 7 değişiklik kabul edildi", "01.12.2026 16:40", "Ara sürüm", 7],
    ["v0.3", "Buxoro Invest (dış)", "Karşı taraf görüşü · 1 öneri, 3 yorum", "02.12.2026 14:05", "Ara sürüm", 1],
    ["v0.4", "Zeynep Koç", "Hukuk turu 2 · çalışma kopyası", "03.12.2026 09:20", "Düzenleniyor", 6],
    ["v1.0", "—", "Onaylar ve e-imzadan sonra oluşur", "—", "Nihai (bekleniyor)", 0]
  ];
  var showMarks = true, cmpA = "v0.3", cmpB = "v0.4";

  // ================================================================ BELGE İNCELEME
  S.review = {
    render: function () {
      var open = CH.filter(function (c) { return c.st === "Bekliyor"; }).length;
      var steps = [["Taslak", "ok"], ["Hukuk turu 1", "ok"], ["Karşı taraf", "ok"], ["Hukuk turu 2", "on"], ["Onay", ""], ["E-imza", ""], ["Nihai sürüm", ""]];
      var list = CH.map(function (c) { var a = AUTH[c.by]; return '<div class="it" style="align-items:flex-start"><div class="ico" style="background:' + a[1] + '1A;color:' + a[1] + '">' + svgI(c.kind === "ins" ? I.plus : I.x, 15) + '</div><div class="tx"><b>' + esc(c.kind === "ins" ? "Ekleme" : "Silme") + ' · <span translate="no">' + esc(a[0]) + '</span></b><span translate="no" style="color:var(--ink)">“' + esc(c.txt.trim()) + "”</span><span>" + esc(c.round) + (c.note ? " · " : "") + '<span translate="no">' + esc(c.note) + "</span></span>" +
        (c.st === "Bekliyor" ? '<div class="toolbar" style="margin-top:4px"><button class="btn sm good" data-acc="' + c.id + '">' + svgI(I.check, 13) + 'Kabul et</button><button class="btn sm bad" data-rej="' + c.id + '">' + svgI(I.x, 13) + "Reddet</button></div>" : DH.pill(c.st)) + "</div></div>"; }).join("");
      var vers = VERS.map(function (v) { return '<div class="it"><div class="ico ' + (v[0] === "v1.0" ? "g" : v[4] === "Düzenleniyor" ? "w" : "n") + '">' + svgI(v[0] === "v1.0" ? I.final : I.hist, 15) + '</div><div class="tx"><b translate="no">' + v[0] + ' <span style="font-weight:400" translate="no">' + esc(v[1]) + "</span></b><span>" + esc(v[2]) + "</span><span>" + esc(v[3]) + "</span></div>" + DH.pill(v[4]) + "</div>"; }).join("");
      var vopts = VERS.slice(0, 4).map(function (v) { return v[0]; });
      return DH.head({ crumb: [["Kabinetler", "cabinets"], ["SZL-2026-0219 · Buxoro Invest"]], title: "Belge inceleme", lead: "Sözleşme akışında belge tarayıcıda incelenir. Her değişiklik kişi ve tur bilgisiyle izlenir; tur bitince ara sürüm (v0.x) oluşur, onaylar ve imza bitince belge nihai sürüm (v1.0) olarak kilitlenir.", tech: "Özel sayfa · tarayıcı içi belge düzenleyici + ZDH_DOC_VER / ZDH_DOC_CHG",
        acts: '<button class="btn" data-toast="Ara sürüm kaydedildi: v0.5">' + svgI(I.hist, 16) + 'Ara sürüm kaydet</button><button class="btn" id="rvAll">' + svgI(I.check, 16) + 'Tümünü kabul et</button><button class="btn pri" id="rvDone">' + svgI(I.send, 16) + "Turu tamamla</button>" }) +
        '<div class="card" style="padding:12px 16px"><div class="toolbar"><div class="steps">' + steps.map(function (s, i) { return '<span class="' + s[1] + '"><b>' + (s[1] === "ok" ? "✓" : i + 1) + "</b>" + esc(s[0]) + "</span>"; }).join("") + '</div><span class="spacer"></span><span class="chip acc">Sözleşme onayı · v2</span><span class="chip">Bekleyen değişiklik: ' + open + "</span></div></div>" +
        DH.assume("Tarayıcı içi düzenleme için kurum içine kurulan bir belge düzenleyici (ör. OnlyOffice veya Collabora) ya da Microsoft 365 kullanılabilir. Word belgesinin kendi değişiklik izleme özelliği korunur. Seçim karar bekliyor.") +
        '<div class="g21" style="align-items:start"><div class="card"><div class="ch"><h2>Sözleşme metni</h2><span class="chip mono" translate="no">v0.4</span><label style="display:flex;gap:6px;align-items:center;font-size:13px"><input type="checkbox" id="rvMarks"' + (showMarks ? " checked" : "") + '> <span>Değişiklikleri göster</span></label><button class="btn sm" data-toast="Belge masaüstü Word ile açılıyor (teslim alındı)">Word\'de aç</button></div>' +
        '<div class="legend-row" style="margin-bottom:10px">' + Object.keys(AUTH).map(function (k) { return '<span translate="no"><b style="color:' + AUTH[k][1] + '">■</b> ' + esc(AUTH[k][0]) + "</span>"; }).join("") + '<span><b style="color:#AA0808">S̶</b> <span>silinen</span></span></div>' +
        '<div class="page" translate="no" style="max-width:none;aspect-ratio:auto;font-size:13.5px;line-height:1.6;color:#222;padding:28px 34px" id="rvDoc"><div class="ph"><b>HİZMET VE TEDARİK SÖZLEŞMESİ</b><span>SZL-2026-0219</span></div>' + docHtml(showMarks) + "</div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2>Değişiklikler</h2><span class="hint" style="margin:0">Metinde tıklayarak da bulabilirsiniz</span></div><div class="list">' + list + "</div></div>" +
        '<div class="card"><div class="ch"><h2>Sürümler</h2></div><div class="list">' + vers + '</div><div class="toolbar" style="margin-top:10px"><select id="rvA" class="csel" aria-label="İlk sürüm" style="height:32px;border:1px solid var(--field);border-radius:8px">' + vopts.map(function (v) { return DH.opt(v, v, v === cmpA); }).join("") + '</select><span>↔</span><select id="rvB" class="csel" aria-label="İkinci sürüm" style="height:32px;border:1px solid var(--field);border-radius:8px">' + vopts.map(function (v) { return DH.opt(v, v, v === cmpB); }).join("") + '</select><button class="btn sm" id="rvCmp">Karşılaştır</button></div></div>' +
        '<div class="card"><h2>Nihai sürüm kuralları</h2><p class="hint">Akış tasarımcısındaki “Nihai sürüm” adımından gelir.</p><ul style="margin:0;padding-left:18px;display:flex;flex-direction:column;gap:4px;font-size:13px"><li>Açık değişiklik kalmamalı</li><li>Tüm onaylar ve e-imza tamamlanmalı</li><li>İzler temizlenir, PDF/A oluşturulur, belge kilitlenir</li><li>Ara sürümler denetim için saklanır, okuyucular yalnız v1.0\'ı görür</li><li>Değişiklik için yeni akış (zeyilname) başlatılır</li></ul></div></div></div>' +
        DH.noteBox("review", "Belge inceleme");
    },
    after: function () {
      function set(id, st) { CH.forEach(function (c) { if (c.id === id) c.st = st; }); DH.render(); }
      document.querySelectorAll("[data-acc]").forEach(function (b) { b.addEventListener("click", function () { set(b.getAttribute("data-acc"), "Kabul edildi"); }); });
      document.querySelectorAll("[data-rej]").forEach(function (b) { b.addEventListener("click", function () { set(b.getAttribute("data-rej"), "Reddedildi"); }); });
      document.querySelectorAll("#rvDoc [data-ch]").forEach(function (s) { s.addEventListener("click", function () { var id = s.getAttribute("data-ch"); var el = document.querySelector('[data-acc="' + id + '"]'); if (el) { el.scrollIntoView({ block: "center", behavior: "smooth" }); el.focus({ preventScroll: true }); } }); });
      document.getElementById("rvAll").addEventListener("click", function () { CH.forEach(function (c) { if (c.st === "Bekliyor") c.st = "Kabul edildi"; }); DH.render(); DH.toast("Tüm değişiklikler kabul edildi"); });
      document.getElementById("rvMarks").addEventListener("change", function (e) { showMarks = e.target.checked; DH.render(); });
      document.getElementById("rvDone").addEventListener("click", function () { var open = CH.filter(function (c) { return c.st === "Bekliyor"; }).length; DH.toast(open ? "Açık değişiklik var: akış yeni inceleme turuna döner" : "Tur tamamlandı: v0.5 oluştu, belge onaya gitti"); });
      document.getElementById("rvCmp").addEventListener("click", function () { cmpA = document.getElementById("rvA").value; cmpB = document.getElementById("rvB").value; showMarks = true; DH.render(); DH.toast("Karşılaştırma: " + cmpA + " ↔ " + cmpB); });
      document.querySelectorAll("#rvA,#rvB").forEach(function (s) { s.addEventListener("change", function () { cmpA = document.getElementById("rvA").value; cmpB = document.getElementById("rvB").value; }); });
    }
  };
  DH.resetReview = function () { CH = CH0.map(function (c) { return Object.assign({ st: "Bekliyor" }, c); }); };

  // ---------------------------------------------------------------- belge takibi (detaydaki sekme)
  DH.trackHtml = function (d) {
    var ev = [
      ["upload", "Yüklendi", "Aziza Rakhimova · Fiori · v0.1", d.date + " 09:14"],
      ["eye", "İndeks kontrolü için açıldı", "Aziza Rakhimova · 4 dk", d.date + " 09:20"],
      ["pen", "İndeks değiştirdi", "Masraf yeri · v0.2", d.date + " 11:02"],
      ["play", "Akışa girdi", "Gelen fatura onayı · v3", d.date + " 11:03"],
      ["check", "Onayladı", "Murat Aydın · Birim müdürü onayı", d.date + " 15:47"],
      ["mail", "E-posta ile gönderildi", "legal@navoimetall.uz · 7 gün", "02.12.2026 10:30"],
      ["eye", "Dış alıcı açtı", "legal@navoimetall.uz · 2 kez", "02.12.2026 12:11"],
      ["clock", "Bekliyor", "Sergey Ivanov · Müdür + finans direktörü · 22 sa", "şimdi"]];
    return '<div class="grid3" style="margin-bottom:14px"><div><div class="hint" style="margin:0">Şu an kimde</div><b translate="no">Sergey Ivanov</b><div class="hint" style="margin:0">Müdür + finans direktörü</div></div><div><div class="hint" style="margin:0">Bu adımda</div><b>22 sa</b><div class="hint" style="margin:0">SLA: 24 sa</div></div><div><div class="hint" style="margin:0">Geçerli sürüm</div><b translate="no">v' + d.ver + '</b><div class="hint" style="margin:0">Teslim alınmadı</div></div></div>' +
      '<div class="list">' + ev.map(function (e) { return '<div class="it"><div class="ico n">' + svgI(I[e[0]], 15) + '</div><div class="tx"><b>' + esc(e[1]) + '</b><span translate="no">' + esc(e[2]) + '</span></div><span class="hint" style="margin:0">' + esc(e[3]) + "</span></div>"; }).join("") + "</div>";
  };
})();
