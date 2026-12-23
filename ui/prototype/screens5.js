/* DocHub prototip – ekranlar 5: kalite doküman yönetimi (ISO 9001 madde 7.5)
   Kalite paneli, kontrollü dokümanlar (ana liste + detay), değişiklik talepleri, okuma onayları */
(function () {
  "use strict";
  var DH = window.DH, D = window.DHDATA, S = DH.screens, esc = DH.esc, I = DH.ICON, svgI = DH.svgI, T = DH.T;
  I.quality = "M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6zM9 12l2 2 4-4";
  I.book = "M5 4h10a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3zM5 17a3 3 0 0 1 3-3h10";
  I.request = "M4 4h16v12H9l-5 4zM8 8h8M8 12h5";
  I.ack = "M4 12l5 5L20 6M4 20h16";

  // ---------------------------------------------------------------- örnek veri
  if (!DH.unit("HQ-KAL").sector) { D.units.push({ id: "HQ-KAL", sector: "HQ", name: "Kalite yönetimi", cc: "HQ0300", mgr: "U12" }); }
  if (!DH.unit("TX-UR").sector) { D.units.push({ id: "TX-UR", sector: "TX", name: "Üretim", cc: "TX3300", mgr: "U07" }); }
  D.qdocs = [
    { id: "PR-KYS-001", title: "Doküman ve kayıtların kontrolü prosedürü", cat: "Prosedür", proc: "Kalite yönetimi", unit: "HQ-KAL", rev: 4, st: "Yürürlükte", eff: "12.03.2026", next: "12.03.2027", months: 12, owner: "U12", doc: 4701, ack: [118, 124] },
    { id: "PR-SAT-003", title: "Satın alma ve tedarikçi değerlendirme prosedürü", cat: "Prosedür", proc: "Satın alma", unit: "EN-SA", rev: 6, st: "Yürürlükte", eff: "02.12.2025", next: "02.12.2026", months: 12, owner: "U04", doc: 4688, ack: [41, 52], late: true },
    { id: "TL-URT-014", title: "Beton blok üretim hattı çalışma talimatı", cat: "Talimat", proc: "Üretim", unit: "IN-PR", rev: 2, st: "Revizyonda", eff: "05.06.2026", next: "05.06.2027", months: 12, owner: "U05", doc: 4720, ack: [36, 36], cr: "DDT-2026-0007" },
    { id: "FR-KAL-021", title: "Uygunsuzluk ve düzeltici faaliyet formu", cat: "Form", proc: "Kalite yönetimi", unit: "HQ-KAL", rev: 3, st: "Yürürlükte", eff: "20.01.2026", next: "20.12.2026", months: 12, owner: "U12", doc: 4693, ack: [0, 0] },
    { id: "PL-KAL-001", title: "Kalite politikası", cat: "Politika", proc: "Yönetim", unit: "HQ-KAL", rev: 5, st: "Yürürlükte", eff: "01.01.2026", next: "01.01.2027", months: 12, owner: "U01", doc: 4650, ack: [287, 312] },
    { id: "TL-LOJ-008", title: "Depo kabul ve sevkiyat talimatı", cat: "Talimat", proc: "Lojistik", unit: "LG-SA", rev: 1, st: "Taslak", eff: "—", next: "—", months: 24, owner: "U09", doc: 4741, ack: [0, 0] },
    { id: "PL-ISG-002", title: "İş sağlığı ve güvenliği politikası (2024)", cat: "Politika", proc: "İSG", unit: "HQ-KAL", rev: 3, st: "Yürürlükten kalktı", eff: "01.02.2024", next: "—", months: 12, owner: "U01", doc: 4402, ack: [0, 0] },
    { id: "SP-TKS-011", title: "Pamuk iplik kalite şartnamesi", cat: "Şartname", proc: "Üretim", unit: "TX-UR", rev: 7, st: "Yürürlükte", eff: "15.09.2026", next: "15.09.2027", months: 12, owner: "U07", doc: 4733, ack: [22, 29] }
  ];
  D.qrevs = {
    "PR-KYS-001": [[4, "12.03.2026", "—", "Elektronik onay ve süreli paylaşım kuralları eklendi (DDT-2026-0002)", "Malika Yusupova"],
      [3, "10.04.2025", "12.03.2026", "Saklama süreleri mevzuata göre güncellendi", "Malika Yusupova"],
      [2, "02.02.2024", "10.04.2025", "Kayıt listesi tablosu yeniden düzenlendi", "Dilshod Karimov"],
      [1, "15.06.2023", "02.02.2024", "İlk yayın", "Dilshod Karimov"]]
  };
  D.qdist = {
    "PR-KYS-001": [["Rol", "Belge sorumlusu (R04)", true], ["Birim (alt birimler dahil)", "Merkez · Kalite (HQ-KAL)", true], ["Rol", "Birim yöneticisi (R03)", true], ["Kullanıcı", "Sergey Ivanov", false]]
  };
  D.qcrs = [
    { id: "DDT-2026-0009", doc: "PR-SAT-003", reason: "Mevzuat değişikliği", prio: "Yüksek", st: "Yeni", by: "U04", at: "03.12.2026", text: "Yeni kamu alımları yönetmeliğine göre teklif değerlendirme eşikleri güncellenmeli." },
    { id: "DDT-2026-0008", doc: "FR-KAL-021", reason: "İyileştirme", prio: "Normal", st: "Yeni", by: "U10", at: "01.12.2026", text: "Forma kök neden analizi (5 neden) alanı eklensin." },
    { id: "DDT-2026-0007", doc: "TL-URT-014", reason: "Denetim bulgusu", prio: "Yüksek", st: "Kabul edildi", by: "U05", at: "24.11.2026", text: "İç denetim bulgusu İD-26/14: kalıp temizliği adımı talimatta yok.", dec: "Malika Yusupova · 25.11.2026 · Revizyon başlatıldı" },
    { id: "DDT-2026-0006", doc: "PL-KAL-001", reason: "Düzeltme", prio: "Normal", st: "Reddedildi", by: "U11", at: "10.11.2026", text: "Politikada şirket unvanı eski yazılmış.", dec: "Dilshod Karimov · 11.11.2026 · Unvan zaten güncel, yanlış sürüm incelenmiş" },
    { id: "DDT-2026-0002", doc: "PR-KYS-001", reason: "İyileştirme", prio: "Normal", st: "Tamamlandı", by: "U12", at: "10.02.2026", text: "Elektronik onay ve süreli paylaşım kuralları prosedüre eklensin.", dec: "Rev.4 ile yürürlüğe girdi · 12.03.2026" }
  ];
  D.qacks = [
    ["PR-SAT-003", 6, "Olga Smirnova", "09.12.2026", "Bekliyor"], ["PR-SAT-003", 6, "Sardor Aliyev", "09.12.2026", "Bekliyor"],
    ["PR-KYS-001", 4, "Bekzod Tursunov", "19.03.2026", "Gecikti"], ["SP-TKS-011", 7, "Sergey Ivanov", "22.09.2026", "Gecikti"],
    ["PL-KAL-001", 5, "Nilufar Saidova", "08.01.2026", "Onaylandı", "06.01.2026 10:42"], ["PL-KAL-001", 5, "Jasur Ergashev", "08.01.2026", "Onaylandı", "07.01.2026 09:15"],
    ["PR-KYS-001", 4, "Aziza Rakhimova", "19.03.2026", "Onaylandı", "13.03.2026 16:03"], ["SP-TKS-011", 7, "Elena Petrova", "22.09.2026", "Onaylandı", "16.09.2026 11:30"]
  ];
  var MY = [["PR-SAT-003", 6, "Satın alma ve tedarikçi değerlendirme prosedürü", "09.12.2026", false], ["PL-KAL-001", 5, "Kalite politikası", "08.01.2026", true]];
  var PILLQ = { "Yürürlükte": "good", "Revizyonda": "warn", "Yürürlükten kalktı": "bad", "Yeni": "info", "Onaylandı": "good" };
  function pill(t) { return PILLQ[t] ? '<span class="pill p-' + PILLQ[t] + '">' + esc(t) + "</span>" : DH.pill(t); }
  function q(id) { return D.qdocs.filter(function (x) { return x.id === id; })[0]; }
  var qSel = "PR-KYS-001", qTab = "all", qDetTab = "rev", crSel = "DDT-2026-0009";

  // ================================================================ KALİTE PANELİ
  S.qpanel = {
    render: function () {
      var eff = D.qdocs.filter(function (x) { return x.st === "Yürürlükte"; }).length;
      var acks = D.qdocs.filter(function (x) { return x.ack[1] > 0; });
      var done = acks.reduce(function (s, x) { return s + x.ack[0]; }, 0), all = acks.reduce(function (s, x) { return s + x.ack[1]; }, 0);
      var my = MY.filter(function (x) { return !x[4]; }).map(function (x) {
        return '<tr><td><b class="mono" translate="no">' + x[0] + '</b></td><td>' + esc(x[2]) + '</td><td class="num">' + x[1] + "</td><td>" + pill(x[3] < "10.12.2026" ? "Bekliyor" : "Bekliyor") + '<div class="sub">' + esc(x[3]) + "</div></td>" +
          '<td style="white-space:nowrap"><button class="btn sm" data-go="review">' + svgI(I.eye, 14) + 'Dokümanı oku</button> <button class="btn sm pri" data-ack="' + x[0] + '">' + svgI(I.check, 14) + "Okudum, anladım</button></td></tr>";
      }).join("");
      var rev = D.qdocs.filter(function (x) { return x.st === "Yürürlükte" && (x.late || x.next.slice(6) === "2026"); }).map(function (x) {
        return '<tr class="click" data-qd="' + x.id + '"><td><b class="mono" translate="no">' + x.id + '</b><div class="sub">' + esc(DH.orgPath(x.unit)) + "</div></td><td>" + esc(x.title) + "</td><td>" + pill(x.late ? "Gecikmiş" : "Riskte") + '<div class="sub">' + esc(x.next) + "</div></td></tr>";
      }).join("");
      var prog = acks.map(function (x) {
        var p = Math.round(x.ack[0] * 100 / x.ack[1]), late = x.id === "PR-SAT-003" ? 0 : x.ack[1] - x.ack[0];
        return '<tr><td><b class="mono" translate="no">' + x.id + '</b><div class="sub">Rev.' + x.rev + '</div></td><td style="min-width:140px"><div class="bar' + (late ? " b" : p < 100 ? " w" : "") + '"><i style="width:' + p + '%"></i></div><div class="sub">' + x.ack[0] + " / " + x.ack[1] + "</div></td>" +
          '<td class="num">' + (late ? '<span style="color:var(--bad);font-weight:600">' + late + "</span>" : "0") + '</td><td><button class="btn sm ghost" data-toast="Hatırlatma gönderildi" title="Okuma hatırlatması gönder">' + svgI(I.mail, 14) + "</button></td></tr>";
      }).join("");
      return DH.head({ title: "Kalite paneli", lead: "Kontrollü dokümanlar, gözden geçirme takvimi ve okuma onayları (ISO 9001 madde 7.5).", tech: "Özel sayfa · ZDH_QDOC, ZDH_QACK, ZCL_DH_QDM",
        acts: '<button class="btn" data-go="qdocs">' + svgI(I.book, 16) + 'Kontrollü dokümanlar</button><button class="btn pri" data-go="qcr">' + svgI(I.request, 16) + "Değişiklik talebi aç</button>" }) +
        '<div class="grid6">' + DH.kpi({ l: "Yürürlükte", v: String(eff), n: "kontrollü doküman", go: "qdocs" }) + DH.kpi({ l: "Hazırlık / revizyon", v: "2", n: "yürürlüğe girmemiş", cls: "v-warn" }) +
        DH.kpi({ l: "Gözden geçirme gecikti", v: "1", n: "son tarihi geçmiş", cls: "v-bad" }) + DH.kpi({ l: "Gözden geçirme yaklaşıyor", v: "1", n: "30 gün içinde", cls: "v-warn" }) +
        DH.kpi({ l: "Okuma onayı", v: (DH.lang() === "tr" ? "%" : "") + Math.round(done * 100 / all) + (DH.lang() === "tr" ? "" : "%"), n: "tamamlanma oranı" }) + DH.kpi({ l: "Açık değişiklik talebi", v: "3", n: "yeni ve kabul edilmiş", go: "qcr" }) + "</div>" +
        '<div class="card flush"><div class="ch" style="padding:14px 16px 0"><h2>Okuma onayı beklediğim dokümanlar</h2><span class="chip">' + MY.filter(function (x) { return !x[4]; }).length + " açık</span></div>" +
        '<div class="tw"><table class="t"><thead><tr><th>Doküman kodu</th><th>Belge</th><th class="num">Revizyon</th><th>Son tarih</th><th></th></tr></thead><tbody>' + (my || '<tr><td colspan="5" class="sub">Okuma onayı bekleyen dokümanınız yok</td></tr>') + "</tbody></table></div></div>" +
        '<div class="grid2"><div class="card flush"><div class="ch" style="padding:14px 16px 0"><h2>Gözden geçirme takvimi</h2></div><div class="tw"><table class="t"><thead><tr><th>Doküman kodu</th><th>Belge</th><th>Sonraki gözden geçirme</th></tr></thead><tbody>' + rev + "</tbody></table></div></div>" +
        '<div class="card flush"><div class="ch" style="padding:14px 16px 0"><h2>Okuma onayı durumu</h2></div><div class="tw"><table class="t"><thead><tr><th>Doküman kodu</th><th>Onaylayan / toplam</th><th class="num">Gecikmiş</th><th></th></tr></thead><tbody>' + prog + "</tbody></table></div></div></div>" +
        '<div class="grid2">' + DH.chartCard("chQCat", "Kategoriye göre", "", "") + DH.chartCard("chQSt", "Duruma göre", "", "") + "</div>" +
        DH.noteBox("qpanel", "Kalite paneli");
    },
    after: function () {
      var pie = function (o) {
        return { tooltip: { trigger: "item" }, legend: { right: 0, orient: "vertical", top: "middle" }, color: ["#0064D9", "#2C8AE8", "#7858FF", "#00A3A3", "#E9730C", "#8396A8"],
          series: [{ type: "pie", radius: ["45%", "72%"], center: ["35%", "50%"], label: { show: false }, itemStyle: { borderColor: "#fff", borderWidth: 2, borderRadius: 4 },
            data: Object.keys(o).map(function (k) { return { name: T(k), value: o[k] }; }) }] };
      };
      var c = {}, s = {};
      D.qdocs.forEach(function (x) { c[x.cat] = (c[x.cat] || 0) + 1; s[x.st] = (s[x.st] || 0) + 1; });
      DH.chart("chQCat", pie(c)); DH.chart("chQSt", pie(s));
      document.querySelectorAll("[data-ack]").forEach(function (b) {
        b.addEventListener("click", function () {
          var id = b.getAttribute("data-ack");
          var m = DH.modal('<h3>Okudum, anladım</h3><p translate="no"><b>' + esc(id) + "</b> · " + esc(q(id).title) + "</p><p>Dokümanı okuduğunuzu ve anladığınızı onaylıyor musunuz?</p>" +
            '<div class="row"><button class="btn" data-close>Vazgeç</button><button class="btn pri" id="ackY">' + svgI(I.check, 15) + "Onaylıyorum</button></div>");
          m.querySelector("#ackY").addEventListener("click", function () { MY.forEach(function (x) { if (x[0] === id) { x[4] = true; } }); m.remove(); DH.toast("Okuma onayınız kaydedildi"); DH.render(); });
        });
      });
      document.querySelectorAll("[data-qd]").forEach(function (r) { r.addEventListener("click", function () { qSel = r.getAttribute("data-qd"); DH.go("qdocs"); }); });
    }
  };

  // ================================================================ KONTROLLÜ DOKÜMANLAR (ana liste + detay)
  S.qdocs = {
    render: function () {
      var list = D.qdocs.filter(function (x) { return qTab === "all" || (qTab === "eff" ? x.st === "Yürürlükte" : qTab === "wip" ? (x.st === "Revizyonda" || x.st === "Taslak") : x.st === "Yürürlükten kalktı"); });
      var d = q(qSel) || list[0]; qSel = d.id;
      var rows = list.map(function (x) {
        return '<tr class="click' + (x.id === qSel ? " sel" : "") + '" data-q="' + x.id + '"><td><b class="mono" translate="no">' + x.id + '</b></td><td>' + esc(x.title) + '<div class="sub">' + esc(x.proc) + "</div></td><td>" + esc(x.cat) + '</td><td class="num">' + x.rev + "</td><td>" + pill(x.st) + '</td><td>' + esc(x.eff) + "</td><td>" + (x.late ? '<span style="color:var(--bad);font-weight:600">' + esc(x.next) + "</span>" : esc(x.next)) + "</td></tr>";
      }).join("");
      var revs = (D.qrevs[d.id] || [[d.rev, d.eff, "—", "Bu revizyon", DH.user(d.owner).name]]).map(function (r) {
        return "<tr><td><b>Rev." + r[0] + "</b></td><td>" + esc(r[1]) + "</td><td>" + esc(r[2]) + "</td><td>" + esc(r[3]) + '</td><td translate="no">' + esc(r[4]) + "</td></tr>";
      }).join("");
      var dist = (D.qdist[d.id] || [["Birim (alt birimler dahil)", DH.orgPath(d.unit), true]]).map(function (r) {
        return "<tr><td>" + esc(r[0]) + "</td><td>" + esc(r[1]) + "</td><td>" + (r[2] ? pill("Aktif") : pill("Pasif")) + '</td><td><button class="btn sm ghost" data-toast="Kayıt silindi (prototip)" aria-label="Sil">' + svgI(I.x, 14) + "</button></td></tr>";
      }).join("");
      var acts = d.st === "Yürürlükte" ? '<button class="btn sm" id="qdRev">' + svgI(I.pen, 14) + 'Revizyon başlat</button><button class="btn sm" data-toast="Gözden geçirildi: sonraki tarih 1 yıl ileri alındı">' + svgI(I.check, 14) + 'Gözden geçirildi (değişiklik yok)</button><button class="btn sm" data-toast="Okuma hatırlatması gönderildi">' + svgI(I.mail, 14) + 'Hatırlatma gönder</button><button class="btn sm bad" id="qdWd">Yürürlükten kaldır</button>'
        : d.st === "Yürürlükten kalktı" ? '<span class="hint" style="margin:0">Yürürlükten kalkmış doküman yalnız yetkililere açılır</span>'
          : '<button class="btn sm pri" id="qdRel">' + svgI(I.check, 14) + 'Yürürlüğe al</button><button class="btn sm" data-go="review">' + svgI(I.review, 14) + "İncelemeye gönder</button>";
      return DH.head({ title: "Kontrollü dokümanlar", lead: "Kalite yönetim sistemi doküman ana listesi: kod, revizyon, yürürlük, gözden geçirme ve dağıtım.", tech: "Bakım ekranı · ZR_DH_QDoc (dağıtım, revizyon geçmişi)",
        acts: '<button class="btn" data-toast="Ana liste Excel olarak indirildi">' + svgI(I.download, 16) + 'Excel’e aktar</button><button class="btn pri" id="qdNew">' + svgI(I.plus, 16) + "Yeni kayıt</button>" }) +
        '<div class="g21" style="align-items:start"><div class="card flush">' + DH.tabs("qdTabs", [["all", "Tümü"], ["eff", "Yürürlükte"], ["wip", "Hazırlık / revizyon"], ["old", "Yürürlükten kalktı"]], qTab) +
        '<div class="tw"><table class="t"><thead><tr><th>Doküman kodu</th><th>Belge</th><th>Kategori</th><th class="num">Revizyon</th><th>Durum</th><th>Yürürlük tarihi</th><th>Sonraki gözden geçirme</th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" +
        '<div style="display:flex;flex-direction:column;gap:14px;min-width:0"><div class="card"><div class="ch"><h2 class="mono" translate="no">' + d.id + "</h2>" + pill(d.st) + "</div>" +
        '<dl class="kv"><dt>Belge</dt><dd><a href="#doc-' + d.doc + '">' + esc(d.title) + '</a></dd><dt>Kategori</dt><dd>' + esc(d.cat) + "</dd><dt>Süreç</dt><dd>" + esc(d.proc) + "</dd><dt>Sahip birim</dt><dd>" + esc(DH.orgPath(d.unit)) + '</dd><dt>Revizyon</dt><dd>Rev.' + d.rev + "</dd><dt>Yürürlük tarihi</dt><dd>" + esc(d.eff) +
        "</dd><dt>Gözden geçirme aralığı (ay)</dt><dd>" + d.months + "</dd><dt>Sonraki gözden geçirme</dt><dd>" + esc(d.next) + "</dd>" + (d.cr ? '<dt>Değişiklik talebi</dt><dd><a href="#qcr" class="mono" translate="no">' + d.cr + "</a></dd>" : "") + "</dl>" +
        '<div class="toolbar" style="margin-top:12px;flex-wrap:wrap">' + acts + "</div></div>" +
        '<div class="card flush">' + DH.tabs("qdDet", [["rev", "Revizyon geçmişi"], ["dist", "Dağıtım listesi"]], qDetTab) +
        (qDetTab === "rev" ? '<div class="tw"><table class="t"><thead><tr><th>Revizyon</th><th>Yürürlük tarihi</th><th>Geçerliliğin bittiği tarih</th><th>Değişiklik özeti</th><th>Yürürlüğe alan</th></tr></thead><tbody>' + revs + "</tbody></table></div>"
          : '<div class="tw"><table class="t"><thead><tr><th>Tür</th><th>Kim</th><th>Okuma onayı gerekli</th><th></th></tr></thead><tbody>' + dist + '</tbody></table></div><div style="padding:10px 16px"><button class="btn sm" data-toast="Dağıtım listesine eklendi (prototip)">' + svgI(I.plus, 14) + "Ekle</button></div>") + "</div></div></div>" +
        DH.assume("Akıştaki “Nihai sürüm” adımı kontrollü dokümanı otomatik yürürlüğe alır; düzenleme yetkisi olmayan kullanıcılar yalnız yürürlükteki revizyonu görür.") +
        DH.noteBox("qdocs", "Kontrollü dokümanlar");
    },
    after: function () {
      document.querySelectorAll("[data-q]").forEach(function (r) { r.addEventListener("click", function () { qSel = r.getAttribute("data-q"); DH.render(); }); });
      document.querySelectorAll("#qdTabs [data-tab]").forEach(function (b) { b.addEventListener("click", function () { qTab = b.getAttribute("data-tab"); qSel = null; DH.render(); }); });
      document.querySelectorAll("#qdDet [data-tab]").forEach(function (b) { b.addEventListener("click", function () { qDetTab = b.getAttribute("data-tab"); DH.render(); }); });
      var rel = document.getElementById("qdRel");
      if (rel) rel.addEventListener("click", function () {
        var m = DH.modal('<h3>Yürürlüğe al</h3><div class="form"><div class="field"><label for="qrD">Yürürlük tarihi</label><input id="qrD" value="05.12.2026"></div><div class="field full"><label for="qrS">Değişiklik özeti</label><textarea id="qrS">Kalıp temizliği adımı eklendi (DDT-2026-0007)</textarea></div></div>' +
          '<p class="hint">Dağıtım listesindekilere okuma onayı görevi ve e-posta gider; önceki revizyon geçersiz olur.</p><div class="row"><button class="btn" data-close>Vazgeç</button><button class="btn pri" id="qrGo">Yürürlüğe al</button></div>');
        m.querySelector("#qrGo").addEventListener("click", function () { var d = q(qSel); d.st = "Yürürlükte"; d.rev = d.rev + (d.eff === "—" ? 0 : 1); d.eff = "05.12.2026"; d.next = "05.12.2027"; m.remove(); DH.toast("Yürürlüğe alındı: Rev." + d.rev + " · 36 kişiye okuma onayı gönderildi"); DH.render(); });
      });
      var rv = document.getElementById("qdRev");
      if (rv) rv.addEventListener("click", function () { var d = q(qSel); d.st = "Revizyonda"; DH.toast("Revizyon başlatıldı; okuyucular yürürlükteki revizyonu görmeye devam eder"); DH.render(); });
      var wd = document.getElementById("qdWd");
      if (wd) wd.addEventListener("click", function () { DH.toast("Yürürlükten kaldırma için açıklama zorunludur (prototip)"); });
      document.getElementById("qdNew").addEventListener("click", function () {
        DH.modal('<h3>Yeni kayıt · Kontrollü dokümanlar</h3><div class="form"><div class="field full"><label for="nqB">Belge</label><select id="nqB">' + D.docs.slice(0, 8).map(function (x) { return "<option>" + esc(x.title) + "</option>"; }).join("") + "</select></div>" +
          '<div class="field"><label for="nqC">Doküman kodu <span class="req">*</span></label><input id="nqC" placeholder="PR-KYS-002"></div><div class="field"><label for="nqK">Kategori</label><select id="nqK"><option>Prosedür</option><option>Talimat</option><option>Form</option><option>Politika</option><option>Plan</option><option>El kitabı</option><option>Şartname</option><option>Dış kaynaklı doküman</option></select></div>' +
          '<div class="field"><label for="nqP">Süreç</label><input id="nqP"></div><div class="field"><label for="nqA">Gözden geçirme aralığı (ay)</label><input id="nqA" value="12"></div>' +
          '<label class="full" style="display:flex;gap:8px;align-items:center"><input type="checkbox" checked> <span>Okuma onayı gerekli</span></label></div>' +
          '<div class="row"><button class="btn" data-close>Vazgeç</button><button class="btn pri" data-close data-toast="Kontrollü doküman oluşturuldu (taslak)">Kaydet</button></div>');
      });
    }
  };

  // ================================================================ DEĞİŞİKLİK TALEPLERİ
  S.qcr = {
    render: function () {
      var c = D.qcrs.filter(function (x) { return x.id === crSel; })[0] || D.qcrs[0]; crSel = c.id;
      var rows = D.qcrs.map(function (x) {
        return '<tr class="click' + (x.id === crSel ? " sel" : "") + '" data-cr="' + x.id + '"><td><b class="mono" translate="no">' + x.id + '</b><div class="sub">' + esc(x.at) + '</div></td><td class="mono" translate="no">' + x.doc + "</td><td>" + esc(x.reason) + "</td><td>" + DH.pill(x.prio) + "</td><td>" + pill(x.st) + '</td><td translate="no">' + esc(DH.user(x.by).name) + "</td></tr>";
      }).join("");
      var open = c.st === "Yeni";
      return DH.head({ title: "Değişiklik talepleri", lead: "Kontrollü dokümanlar için değişiklik önerisi açın; sahip birim veya kalite yöneticisi kabul edince revizyon başlar.", tech: "FE liste + detay · ZR_DH_QCr",
        acts: '<button class="btn pri" id="crNew">' + svgI(I.plus, 16) + "Oluştur</button>" }) +
        '<div class="grid4">' + DH.kpi({ l: "Yeni", v: "2", n: "karar bekliyor", cls: "v-warn" }) + DH.kpi({ l: "Kabul edildi", v: "1", n: "revizyonda" }) + DH.kpi({ l: "Tamamlandı", v: "1", n: "bu yıl" }) + DH.kpi({ l: "Reddedildi", v: "1", n: "bu yıl" }) + "</div>" +
        '<div class="g21" style="align-items:start"><div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Talep no</th><th>Doküman kodu</th><th>Gerekçe</th><th>Öncelik</th><th>Durum</th><th>Oluşturan</th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" +
        '<div class="card"><div class="ch"><h2 class="mono" translate="no">' + c.id + "</h2>" + pill(c.st) + '</div><dl class="kv"><dt>Doküman</dt><dd><span class="mono" translate="no">' + c.doc + "</span> · " + esc(q(c.doc).title) + "</dd><dt>Gerekçe</dt><dd>" + esc(c.reason) + "</dd><dt>Öncelik</dt><dd>" + esc(c.prio) +
        '</dd><dt>Oluşturan</dt><dd translate="no">' + esc(DH.user(c.by).name) + " · " + esc(c.at) + "</dd><dt>Açıklama</dt><dd>" + esc(c.text) + "</dd>" + (c.dec ? "<dt>Karar</dt><dd>" + esc(c.dec) + "</dd>" : "") + "</dl>" +
        (open ? '<div class="field" style="margin-top:12px"><label for="crN">Karar notu</label><textarea id="crN" placeholder="Reddetmek için açıklama yazın"></textarea></div><div class="toolbar" style="margin-top:10px"><button class="btn pri" id="crOk">' + svgI(I.check, 15) + 'Kabul et</button><button class="btn bad" id="crNo">' + svgI(I.x, 15) + "Reddet</button></div>" : "") + "</div></div>" +
        DH.noteBox("qcr", "Değişiklik talepleri");
    },
    after: function () {
      document.querySelectorAll("[data-cr]").forEach(function (r) { r.addEventListener("click", function () { crSel = r.getAttribute("data-cr"); DH.render(); }); });
      var ok = document.getElementById("crOk");
      if (ok) ok.addEventListener("click", function () { var c = D.qcrs.filter(function (x) { return x.id === crSel; })[0]; c.st = "Kabul edildi"; c.dec = "Malika Yusupova · 04.12.2026 · Revizyon başlatıldı"; var d = q(c.doc); if (d.st === "Yürürlükte") { d.st = "Revizyonda"; d.cr = c.id; } DH.toast("Kabul edildi: " + c.doc + " revizyona alındı"); DH.render(); });
      var no = document.getElementById("crNo");
      if (no) no.addEventListener("click", function () { var n = document.getElementById("crN").value.trim(); if (!n) { DH.toast("Reddetmek için açıklama yazın"); return; } var c = D.qcrs.filter(function (x) { return x.id === crSel; })[0]; c.st = "Reddedildi"; c.dec = "Malika Yusupova · 04.12.2026 · " + n; DH.toast("Reddedildi; talep edene bildirim gitti"); DH.render(); });
      document.getElementById("crNew").addEventListener("click", function () {
        DH.modal('<h3>Yeni kayıt · Değişiklik talepleri</h3><div class="form"><div class="field full"><label for="ncD">Doküman</label><select id="ncD">' + D.qdocs.filter(function (x) { return x.st !== "Yürürlükten kalktı"; }).map(function (x) { return '<option translate="no">' + x.id + " · " + esc(x.title) + "</option>"; }).join("") + "</select></div>" +
          '<div class="field"><label for="ncR">Gerekçe</label><select id="ncR"><option>Düzeltme</option><option>İyileştirme</option><option>Mevzuat değişikliği</option><option>Denetim bulgusu</option><option>Diğer</option></select></div><div class="field"><label for="ncP">Öncelik</label><select id="ncP"><option>Normal</option><option>Yüksek</option></select></div>' +
          '<div class="field full"><label for="ncT">Açıklama</label><textarea id="ncT"></textarea></div></div><div class="row"><button class="btn" data-close>Vazgeç</button><button class="btn pri" data-close data-toast="Değişiklik talebi açıldı: DDT-2026-0010 · sahip birim yöneticisine bildirim gitti">Kaydet</button></div>');
      });
    }
  };

  // ================================================================ OKUMA ONAYLARI
  S.qack = {
    render: function () {
      var rows = D.qacks.map(function (a) {
        return '<tr><td><b class="mono" translate="no">' + a[0] + "</b></td><td>" + esc(q(a[0]).title) + '</td><td class="num">' + a[1] + '</td><td translate="no">' + esc(a[2]) + "</td><td>" + esc(a[3]) + "</td><td>" + esc(a[5] || "—") + "</td><td>" + pill(a[4]) + "</td></tr>";
      }).join("");
      return DH.head({ title: "Okuma onayları", lead: "Yürürlüğe giren her revizyon için dağıtım listesindekilerin okudum-anladım onayları, gecikmeler ve hatırlatmalar.", tech: "FE liste · ZR_DH_QAck",
        acts: '<button class="btn" data-toast="Liste Excel olarak indirildi">' + svgI(I.download, 16) + "Excel’e aktar</button>" }) +
        '<div class="grid3">' + DH.chartCard("chAckSt", "Duruma göre", "", "sm") + DH.chartCard("chAckDoc", "Dokümana göre", "Bekleyen onaylar", "sm") + DH.chartCard("chAckM", "Aylara göre (son 12 ay)", "", "sm") + "</div>" +
        '<div class="card flush"><div class="tw"><table class="t"><thead><tr><th>Doküman kodu</th><th>Belge</th><th class="num">Revizyon</th><th>Kullanıcı</th><th>Son tarih</th><th>Onay zamanı</th><th>Durum</th></tr></thead><tbody>' + rows + "</tbody></table></div></div>" +
        DH.noteBox("qack", "Okuma onayları");
    },
    after: function () {
      DH.chart("chAckSt", { tooltip: { trigger: "item" }, legend: { right: 0, orient: "vertical", top: "middle" }, color: ["#3BB27B", "#E9730C", "#AA0808"],
        series: [{ type: "pie", radius: ["45%", "72%"], center: ["35%", "50%"], label: { show: false }, data: [{ name: T("Onaylandı"), value: 4 }, { name: T("Bekliyor"), value: 2 }, { name: T("Gecikti"), value: 2 }] }] });
      DH.chart("chAckDoc", { tooltip: { trigger: "axis" }, grid: { left: 90, right: 30, top: 6, bottom: 6 }, xAxis: { type: "value", show: false }, yAxis: { type: "category", data: ["SP-TKS-011", "PR-KYS-001", "PR-SAT-003"] },
        series: [{ type: "bar", barMaxWidth: 12, data: [7, 6, 11], itemStyle: { color: "#2C8AE8", borderRadius: 6 }, label: { show: true, position: "right" } }] });
      DH.chart("chAckM", { tooltip: { trigger: "axis" }, grid: { left: 30, right: 10, top: 10, bottom: 20 }, xAxis: { type: "category", data: ["01", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12"] }, yAxis: { type: "value" },
        series: [{ type: "bar", barMaxWidth: 14, itemStyle: { color: "#2C8AE8", borderRadius: [4, 4, 0, 0] }, data: [287, 4, 118, 12, 3, 36, 0, 5, 22, 2, 1, 41] }] });
    }
  };
})();
