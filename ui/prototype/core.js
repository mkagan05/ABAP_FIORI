/* DocHub prototip – çekirdek: dil, yönlendirme, menü, yardımcılar, talep notları */
(function () {
  "use strict";
  var DH = window.DH = window.DH || {};
  var D = window.DHDATA;
  DH.screens = {};

  // ============================================================ i18n
  var LANGS = [["tr", "Türkçe"], ["en", "English"], ["ru", "Русский"], ["uz", "O'zbekcha"]];
  var LOCALE = { tr: "tr-TR", en: "en-US", ru: "ru-RU", uz: "uz-Latn-UZ" };
  var DICT = {};
  (window.DH_I18N || "").split("\n").forEach(function (l) { var a = l.split("|"); if (a.length === 4) DICT[a[0].trim()] = { en: a[1].trim(), ru: a[2].trim(), uz: a[3].trim() }; });
  var LANG = "tr";
  try { LANG = localStorage.getItem("dh-lang") || "tr"; } catch (e) {}
  DH.lang = function () { return LANG; };
  DH.miss = {};
  function look(k) {
    var d = DICT[k]; if (d) return d[LANG];
    var m;
    if ((m = k.match(/^·\s+(.+)$/))) { var z = look(m[1]); if (z != null) return "· " + z; }
    if ((m = k.match(/^(.+?)\s+·$/))) { var z2 = look(m[1]); if (z2 != null) return z2 + " ·"; }
    if (k.indexOf(" / ") > 0) { var ok3 = false, ps3 = k.split(" / ").map(function (x) { var y = look(x); if (y != null) { ok3 = true; return y; } return x; }); if (ok3) return ps3.join(" / "); }
    if (k.indexOf(" · ") > 0) { var ok = false, parts = k.split(" · ").map(function (x) { var y = look(x); if (y != null) { ok = true; return y; } return x; }); if (ok) return parts.join(" · "); }
    if (k.indexOf(", ") > 0 && k.length < 120) { var ok2 = false, ps = k.split(", ").map(function (x) { var y = look(x); if (y != null) { ok2 = true; return y; } return x; }); if (ok2) return ps.join(", "); }
    if ((m = k.match(/^(.+?):$/))) { var a = look(m[1]); if (a != null) return a + ":"; }
    if ((m = k.match(/^(.+?):\s+(.+)$/))) { var b = look(m[1]); if (b != null) { var c = look(m[2]); return b + ": " + (c == null ? m[2] : c); } }
    if ((m = k.match(/^(.*\S)\s+(\([^)]*\)|[+\-−]?[\d.,%]+|v\d+|[A-Z][A-Z0-9_\-]*\d[\w\-]*)$/))) { var e = look(m[1]); if (e != null) { var e2 = m[2].charAt(0) === "(" ? look(m[2].slice(1, -1)) : null; return e + " " + (e2 != null ? "(" + e2 + ")" : m[2]); } }
    if ((m = k.match(/^([+\-−]?[\d.,%]+|\d+\/\d+|[A-Z][A-Z0-9_]{1,8})\s+(.+)$/))) { var f = look(m[2]); if (f != null) return m[1] + " " + f; }
    if ((m = k.match(/^(.+?)\s*([>→<=]+)\s*(.+)$/))) { var g = look(m[1]), h = look(m[3]); if (g != null || h != null) return (g == null ? m[1] : g) + " " + m[2] + " " + (h == null ? m[3] : h); }
    return null;
  }
  function T(x) {
    if (LANG === "tr" || typeof x !== "string") return x;
    var k = x.trim(); if (!k || !/[A-Za-zÇĞİÖŞÜçğıöşü]{2}/.test(k)) return x;
    var r = look(k);
    if (r == null) { DH.miss[k] = (DH.miss[k] || 0) + 1; return x; }
    return x.replace(k, r);
  }
  DH.T = T;
  var SKIP_KEYS = { extraCssText: 1, step: 1, overflow: 1, borderColor: 1, backgroundColor: 1, focus: 1, formatter: 1, type: 1, color: 1, coordinateSystem: 1, position: 1, orient: 1, left: 1, right: 1, top: 1, bottom: 1, width: 1, height: 1, radius: 1, center: 1, stack: 1, roseType: 1, sort: 1, fontFamily: 1, trigger: 1, rotate: 1, symbol: 1, id: 1, barGap: 1, shape: 1, borderType: 1 };
  function trOpt(o, key) {
    if (LANG === "tr") return o;
    if (typeof o === "string") return SKIP_KEYS[key] ? o : T(o);
    if (Array.isArray(o)) return o.map(function (v) { return trOpt(v, key); });
    if (o && typeof o === "object" && Object.getPrototypeOf(o) === Object.prototype) { var r = {}; Object.keys(o).forEach(function (k) { r[k] = trOpt(o[k], k); }); return r; }
    return o;
  }
  function translateDom(root) {
    if (LANG === "tr") return;
    var w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, null), n;
    while ((n = w.nextNode())) {
      var p = n.parentNode;
      if (!p || /^(SCRIPT|STYLE|TEXTAREA)$/.test(p.nodeName)) continue;
      if (p.closest && p.closest('[translate="no"]')) continue;
      if (n.__tr == null) n.__tr = n.nodeValue;
      n.nodeValue = T(n.__tr);
    }
    root.querySelectorAll && root.querySelectorAll("[placeholder],[aria-label],[title]").forEach(function (el) {
      if (el.closest('[translate="no"]') && !el.classList.contains("langsel")) return;
      ["placeholder", "aria-label", "title"].forEach(function (a) { if (!el.hasAttribute(a)) return; var o = "data-tr-" + a; if (!el.hasAttribute(o)) el.setAttribute(o, el.getAttribute(a)); el.setAttribute(a, T(el.getAttribute(o))); });
    });
  }
  DH.translateDom = translateDom;
  function resetDom(root) { // dil TR'ye dönünce kabuktaki metinleri geri al
    var w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, null), n;
    while ((n = w.nextNode())) {
      if (n.parentNode && n.parentNode.closest && n.parentNode.closest('[translate="no"]')) continue;
      if (n.__tr == null) n.__tr = n.nodeValue;
      n.nodeValue = LANG === "tr" ? n.__tr : T(n.__tr);
    }
    root.querySelectorAll("[placeholder],[aria-label],[title]").forEach(function (el) {
      ["placeholder", "aria-label", "title"].forEach(function (a) { if (!el.hasAttribute(a)) return; var o = "data-tr-" + a; if (!el.hasAttribute(o)) el.setAttribute(o, el.getAttribute(a)); el.setAttribute(a, LANG === "tr" ? el.getAttribute(o) : T(el.getAttribute(o))); });
    });
  }
  function setLang(l) { LANG = l; try { localStorage.setItem("dh-lang", l); } catch (e) {} document.documentElement.lang = l === "uz" ? "uz-Latn" : l; document.querySelectorAll(".langsel").forEach(function (x) { x.value = l; }); render(); }
  DH.langSelect = function (id) { return '<span translate="no"><select id="' + id + '" class="langsel" aria-label="Dil">' + LANGS.map(function (l) { return '<option value="' + l[0] + '"' + (l[0] === LANG ? " selected" : "") + ">" + l[1] + "</option>"; }).join("") + "</select></span>"; };
  document.addEventListener("change", function (e) { if (e.target.classList && e.target.classList.contains("langsel")) setLang(e.target.value); });

  // ============================================================ yardımcılar
  var C = DH.C = { accent: "#0064D9", ink: "#1D2D3E", muted: "#556B82", line: "#E5E9ED", good: "#256F3A", warn: "#E9730C", bad: "#AA0808", violet: "#5D36FF" };
  var FONT = "Inter, system-ui, sans-serif";
  DH.TT = { backgroundColor: "#fff", borderColor: C.line, textStyle: { color: C.ink, fontFamily: FONT }, extraCssText: "box-shadow:0 4px 16px rgba(34,53,72,.14);border-radius:10px;" };
  DH.PAL = ["#0064D9", "#5D36FF", "#00A3A3", "#E9730C", "#8396A8", "#3BB27B", "#C8357F", "#2C8AE8"];
  DH.AX = { axisLine: { lineStyle: { color: C.line } }, axisTick: { show: false }, axisLabel: { color: C.muted }, splitLine: { lineStyle: { color: "#EEF1F4" } } };
  DH.fmt = function (v, d) { return Number(v).toLocaleString(LOCALE[LANG] || "tr-TR", { minimumFractionDigits: d || 0, maximumFractionDigits: d || 0 }); };
  DH.money = function (v) { return v >= 1e9 ? DH.fmt(v / 1e9, 2) + " " + T("mlr") : v >= 1e6 ? DH.fmt(v / 1e6, 1) + " " + T("mn") : DH.fmt(v); };
  var esc = DH.esc = function (s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); };
  var charts = [];
  DH.chart = function (id, opt) { var el = document.getElementById(id); if (!el) return null; var c = echarts.init(el); c.setOption(Object.assign({ textStyle: { fontFamily: FONT, color: C.ink }, color: DH.PAL }, trOpt(opt))); charts.push(c); return c; };
  function disposeCharts() { charts.forEach(function (c) { c.dispose(); }); charts = []; }
  window.addEventListener("resize", function () { charts.forEach(function (c) { c.resize(); }); });
  DH.grad = function (a, b) { return new echarts.graphic.LinearGradient(0, 0, 0, 1, [{ offset: 0, color: a }, { offset: 1, color: b }]); };
  DH.months12 = function () { var m = D.months, r = []; for (var i = 11; i >= 0; i--) { var k = (10 - i + 12) % 12; r.push(m[k]); } return r; }; // Ara..Kas

  var ICON = DH.ICON = {
    dash: "M3 3h8v8H3zM13 3h8v5h-8zM13 10h8v11h-8zM3 13h8v8H3z", chart: "M4 20V10M10 20V4M16 20v-7M22 20H2", user: "M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21c0-4 4-6 8-6s8 2 8 6",
    inbox: "M4 4h16v16H4zM8 12l3 3 5-6", search: "M11 18a7 7 0 1 0 0-14 7 7 0 0 0 0 14zM21 21l-5-5", upload: "M12 16V4M7 9l5-5 5 5M4 20h16",
    server: "M4 4h16v6H4zM4 14h16v6H4zM8 7h.01M8 17h.01", tag: "M3 12V3h9l9 9-9 9zM7.5 7.5h.01", flow: "M4 5h6v4H4zM14 15h6v4h-6zM7 9v4a2 2 0 0 0 2 2h5",
    monitor: "M3 12h4l3-8 4 16 3-8h4", org: "M10 3h4v4h-4zM4 17h4v4H4zM16 17h4v4h-4zM12 7v5M6 17v-2a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v2", shield: "M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z",
    group: "M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20c0-3.5 3-5.5 6.5-5.5s6.5 2 6.5 5.5M16 4.5a3.5 3.5 0 0 1 0 7M18 14.5c2 .6 3.5 2.3 3.5 5.5", key: "M14 10a4 4 0 1 0-1.2 2.8L21 21M17 17l2-2",
    plug: "M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0zM12 17v4", log: "M6 3h12v18H6zM9 8h6M9 12h6M9 16h4", gear: "M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM19 12l2-1-1-3-2 .2-1.2-1.6.4-2-3-1-1 1.8h-2L10 3.6l-3 1 .4 2L6 8.2 4 8 3 11l2 1-2 1 1 3 2-.2 1.2 1.6-.4 2 3 1 1-1.8h2l1 1.8 3-1-.4-2 1.2-1.6 2 .2 1-3z",
    doc: "M6 3h9l4 4v14H6zM9 12h7M9 16h7", pen: "M4 20l4-1 11-11-3-3L5 16zM14 6l3 3", check: "M5 12l5 5 9-10", x: "M6 6l12 12M18 6L6 18", clock: "M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18zM12 7v5l3 2",
    bolt: "M13 3L5 13h6l-1 8 8-10h-6z", mail: "M3 5h18v14H3zM3 6l9 7 9-7", diamond: "M12 3l9 9-9 9-9-9z", split: "M6 3v6l6 6v6M18 3v6l-6 6", play: "M7 4l13 8-13 8z", stop: "M6 6h12v12H6z",
    sap: "M4 6h16v12H4zM8 10h3M8 14h8", eye: "M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z", download: "M12 4v12M7 11l5 5 5-5M4 20h16",
    lock: "M6 11h12v10H6zM8 11V7a4 4 0 0 1 8 0v4", link: "M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1",
    scan: "M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4M4 12h16", plus: "M12 5v14M5 12h14", hist: "M3 12a9 9 0 1 0 3-6.7L3 8M3 3v5h5M12 7v5l3 2", chat: "M4 5h16v11H8l-4 4z", copy: "M8 8h12v12H8zM4 16V4h12"
  };
  DH.svgI = function (p, s) { return '<svg width="' + (s || 18) + '" height="' + (s || 18) + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="' + p + '"/></svg>'; };
  var PILL = { "Arşivlendi": "info", "Akışta": "warn", "İmzalı": "good", "Taslak": "neutral", "Reddedildi": "bad", "Çevrimiçi": "good", "Uyarı": "warn", "Çevrimdışı": "bad",
    "Aktif": "good", "Pasif": "neutral", "Kilitli": "bad", "Planlandı": "violet", "Bağlı": "good", "Gecikmiş": "bad", "Riskte": "warn", "Zamanında": "good", "Devam ediyor": "info", "Tamamlandı": "good",
    "Bekliyor": "warn", "Yayında": "good", "Kaydedildi": "info", "Havale edildi": "info", "Cevap bekliyor": "warn", "Cevaplandı": "good", "Kapatıldı": "neutral", "Süresi geçti": "bad", "Gönderildi": "good", "Onay bekliyor": "warn", "Süresi doldu": "neutral", "İptal edildi": "neutral", "Teslim alındı": "violet", "Kabul edildi": "good", "Ara sürüm": "info", "Düzenleniyor": "warn", "Nihai (bekleniyor)": "violet", "Nihai": "good", "Yüksek": "bad", "Normal": "neutral", "Başarılı": "good", "Hata": "bad", "Erişim reddedildi": "bad", "Gecikti": "bad", "Tasarımda": "violet" };
  DH.pill = function (t) { return '<span class="pill p-' + (PILL[t] || "neutral") + '">' + esc(t) + "</span>"; };
  DH.user = function (id) { return D.users.filter(function (u) { return u.id === id; })[0] || { name: id, unit: "" }; };
  DH.unit = function (id) { return D.units.filter(function (u) { return u.id === id; })[0] || { name: id, sector: "" }; };
  DH.sector = function (id) { return D.sectors.filter(function (s) { return s.id === id; })[0] || { name: id }; };
  DH.dtype = function (id) { return D.doctypes.filter(function (t) { return t.id === id; })[0]; };
  DH.doc = function (id) { return D.docs.filter(function (d) { return d.id === id || String(d.no) === String(id); })[0]; };
  DH.orgPath = function (unitId) { var u = DH.unit(unitId); return DH.sector(u.sector).name + " / " + u.name; };
  DH.toast = function (msg) { var t = document.createElement("div"); t.className = "toast"; t.setAttribute("role", "status"); t.textContent = T(msg); document.body.appendChild(t); setTimeout(function () { t.remove(); }, 2600); };
  DH.tech = function (txt) { return '<span class="tech">' + DH.svgI(ICON.sap, 14) + "<span>Yayındaki karşılığı:</span><b>" + esc(txt) + "</b></span>"; };
  DH.assume = function (txt) { return '<div class="assume">' + DH.svgI("M12 9v4M12 17h.01M10.3 3.9L2 18a2 2 0 0 0 1.7 3h16.6A2 2 0 0 0 22 18L13.7 3.9a2 2 0 0 0-3.4 0z", 18) + "<div><b>Varsayım</b> · <span>" + esc(txt) + "</span></div></div>"; };
  DH.head = function (o) {
    var cr = (o.crumb || []).map(function (c) { return c[1] ? '<button data-go="' + c[1] + '">' + esc(c[0]) + "</button>" : "<span>" + esc(c[0]) + "</span>"; }).join("<span>/</span>");
    return '<div class="phead"><div>' + (cr ? '<div class="crumb">' + cr + "</div>" : "") + "<h1>" + esc(o.title) + "</h1>" + (o.lead ? '<p class="lead">' + esc(o.lead) + "</p>" : "") + (o.tech ? DH.tech(o.tech) : "") + "</div>" +
      (o.acts ? '<div class="acts">' + o.acts + "</div>" : "") + "</div>";
  };
  DH.chartCard = function (id, title, hint, size, extra) { return '<div class="card"><div class="ch"><h2>' + esc(title) + "</h2>" + (extra || "") + "</div>" + (hint ? '<p class="hint">' + esc(hint) + "</p>" : "") + '<div class="chart ' + (size || "") + '" id="' + id + '"></div></div>'; };
  DH.kpi = function (o) { return '<div class="card flush"><button class="kpi" ' + (o.go ? 'data-go="' + o.go + '"' : "") + '><span class="l">' + esc(o.l) + '</span><span class="v ' + (o.cls || "") + '">' + o.v + '</span><span class="n">' + esc(o.n) + "</span>" + (o.sp ? '<div class="sp" id="' + o.sp + '"></div>' : "") + "</button></div>"; };
  DH.spark = function (id, data, color, area) {
    DH.chart(id, { grid: { left: 6, right: 6, top: 6, bottom: 4 }, xAxis: { type: "category", show: false, boundaryGap: false, data: data.map(function (_, i) { return i; }) }, yAxis: { type: "value", show: false, scale: true },
      series: [{ type: "line", data: data, smooth: true, symbol: "none", lineStyle: { width: 2, color: color }, areaStyle: area === false ? undefined : { color: DH.grad(color + "33", color + "00") },
        markPoint: { symbol: "circle", symbolSize: 7, itemStyle: { color: color }, label: { show: false }, data: [{ coord: [data.length - 1, data[data.length - 1]] }] } }] });
  };
  DH.tabs = function (id, items, sel) { return '<div class="tabs" role="tablist" id="' + id + '">' + items.map(function (t) { return '<button role="tab" data-tab="' + t[0] + '" aria-selected="' + (t[0] === sel) + '">' + esc(t[1]) + "</button>"; }).join("") + "</div>"; };
  DH.modal = function (html) { var m = document.createElement("div"); m.className = "modal-bg"; m.innerHTML = '<div class="modal" role="dialog" aria-modal="true">' + html + "</div>"; document.body.appendChild(m); translateDom(m); m.addEventListener("click", function (e) { if (e.target === m || e.target.closest("[data-close]")) m.remove(); }); return m; };
  DH.copyText = function (txt, el) { function fb() { if (el) { var r = document.createRange(); r.selectNodeContents(el); var s = window.getSelection(); s.removeAllRanges(); s.addRange(r); } DH.toast("Metni seçtim, Ctrl+C ile kopyalayın"); } try { navigator.clipboard.writeText(txt).then(function () { DH.toast("Panoya kopyalandı"); }, fb); } catch (e) { fb(); } };

  // ============================================================ talep notları
  var NOTE_KEY = "dh-notes";
  var notes = {};
  try { notes = JSON.parse(localStorage.getItem(NOTE_KEY) || "{}") || {}; } catch (e) { notes = {}; }
  function saveNotes() { try { localStorage.setItem(NOTE_KEY, JSON.stringify(notes)); } catch (e) {} updateNoteCount(); }
  function filled() { return Object.keys(notes).filter(function (k) { return notes[k] && notes[k].text && notes[k].text.trim(); }); }
  function updateNoteCount() { document.getElementById("noteCount").textContent = filled().length; }
  DH.noteBox = function (key, title) {
    var v = (notes[key] && notes[key].text) || "";
    return '<section class="note" aria-label="Değişiklik talebi"><div class="h">' + DH.svgI(ICON.chat, 16) + "<span>Değişiklik talebi:</span> <span>" + esc(title) + "</span></div>" +
      '<textarea id="note-' + esc(key) + '" data-note="' + esc(key) + '" data-title="' + esc(title) + '" placeholder="Bu ekranda eklenmesini, çıkarılmasını ya da değişmesini istediğiniz her şeyi yazın (alan, buton, kural, grafik, metin...)">' + esc(v) + "</textarea>" +
      '<span class="s">Notlar bu tarayıcıda saklanır. Üstteki “Taleplerim” ile hepsini tek metin olarak kopyalayıp bana gönderin.</span></section>';
  };
  document.addEventListener("input", function (e) {
    var k = e.target.getAttribute && e.target.getAttribute("data-note"); if (!k) return;
    notes[k] = { title: e.target.getAttribute("data-title"), text: e.target.value }; saveNotes();
  });
  document.getElementById("notesBtn").addEventListener("click", function () {
    var keys = filled();
    var txt = keys.map(function (k, i) { return (i + 1) + ". " + notes[k].title + "\n" + notes[k].text.trim(); }).join("\n\n");
    var m = DH.modal("<h3>Taleplerim</h3>" + (keys.length ? '<p class="hint">' + keys.length + " ekranda not var. Kopyalayıp sohbete yapıştırın.</p><pre id=\"notesTxt\" translate=\"no\">" + esc(txt) + "</pre>" :
      '<p class="lead">Henüz not yok. Her ekranın altındaki sarı kutuya yazdıklarınız burada toplanır.</p>') +
      '<div class="row">' + (keys.length ? '<button class="btn bad" id="clrN">Notları temizle</button><button class="btn pri" id="cpN">Kopyala</button>' : "") + '<button class="btn" data-close>Kapat</button></div>');
    var cp = m.querySelector("#cpN"); if (cp) cp.addEventListener("click", function () { DH.copyText(txt, m.querySelector("#notesTxt")); });
    var cl = m.querySelector("#clrN"); if (cl) cl.addEventListener("click", function () {
      cl.outerHTML = '<span class="hint" style="margin:0;align-self:center">' + esc(T("Tüm notlar silinsin mi?")) + '</span><button class="btn bad" id="clrY">' + esc(T("Evet, sil")) + "</button>";
      m.querySelector("#clrY").addEventListener("click", function () { notes = {}; saveNotes(); m.remove(); render(); DH.toast("Notlar silindi"); });
    });
  });

  // ============================================================ menü ve yönlendirme
  var MENU = [
    ["Genel", [["dash", "Gösterge paneli", "dash"], ["tasks", "Görevlerim", "inbox", 7], ["reports", "Raporlar", "chart"]]],
    ["İçerik", [["explorer", "Belge gezgini", "search"], ["cabinets", "Kabinetler", "cabinet"], ["evrak", "Gelen-giden evrak", "inbox2"], ["upload", "Belge yükle", "upload"], ["shares", "Paylaşımlar", "share"]]],
    ["Kalite (ISO 9001)", [["qpanel", "Kalite paneli", "quality", 1], ["qdocs", "Kontrollü dokümanlar", "book"], ["qcr", "Değişiklik talepleri", "request"], ["qack", "Okuma onayları", "ack"]]],
    ["Yapılandırma", [["doctypes", "Belge türleri ve indeksler", "tag"], ["cabtpl", "Kabinet şablonları", "grid"], ["repos", "Depolar ve sunucular", "server"]]],
    ["İş akışları", [["designer", "Akış tasarımcısı", "flow"], ["review", "Belge inceleme", "review"], ["flows", "Akış izleme", "monitor"]]],
    ["Yetkilendirme", [["org", "Organizasyon", "org"], ["roles", "Roller ve izinler", "shield"], ["users", "Kullanıcılar", "group"], ["effective", "Yetki analizi", "key"]]],
    ["Sistem", [["integ", "Entegrasyonlar", "plug"], ["audit", "Denetim günlüğü", "log"], ["trash", "Çöp kutusu", "trash"], ["config", "Ayarlar", "gear"]]]
  ];
  var PARENT = { doc: "explorer" };
  var MODE = "app";
  try { MODE = sessionStorage.getItem("dh-mode") || "app"; } catch (e) {}
  function route() { var h = (location.hash || "").replace(/^#/, ""); var i = h.indexOf("-"); var key = i > 0 ? h.slice(0, i) : h; var p = i > 0 ? h.slice(i + 1) : ""; if (!DH.screens[key]) { key = "dash"; p = ""; } return { key: key, p: p }; }
  DH.go = function (h) { if (location.hash === "#" + h) render(); else location.hash = h; };
  function buildNav(cur) {
    var act = PARENT[cur] || cur;
    document.getElementById("side").innerHTML = MENU.map(function (g) {
      return '<div class="grp">' + esc(g[0]) + "</div>" + g[1].map(function (it) {
        return '<button data-go="' + it[0] + '"' + (it[0] === act ? ' aria-current="page"' : "") + ' title="' + esc(it[1]) + '">' + DH.svgI(ICON[it[2]], 19) + '<span class="lbl">' + esc(it[1]) + "</span>" + (it[3] ? '<span class="badge">' + it[3] + "</span>" : "") + "</button>";
      }).join("");
    }).join("");
  }
  function render() {
    disposeCharts();
    document.querySelectorAll(".proto .modes button").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-mode") === MODE)); });
    var login = document.getElementById("loginView");
    document.getElementById("app").hidden = MODE === "login"; document.getElementById("shellbar").hidden = MODE === "login";
    login.hidden = MODE !== "login";
    resetDom(document.getElementById("topbar"));
    if (MODE === "login") { login.innerHTML = DH.screens.login.render(); translateDom(login); return; }
    var r = route(), s = DH.screens[r.key];
    buildNav(r.key); translateDom(document.getElementById("side"));
    var v = document.getElementById("view");
    v.innerHTML = s.render(r.p);
    translateDom(v);
    if (s.after) s.after(r.p);
    document.title = T("DocHub İçerik Yönetimi");
    updateNoteCount();
  }
  DH.render = render;
  DH.rerender = function (root) { translateDom(root); }; // ekran içi kısmi yenilemeler
  window.addEventListener("hashchange", function () { render(); window.scrollTo(0, 0); });
  document.addEventListener("click", function (e) {
    var g = e.target.closest("[data-go]"); if (g && e.target.tagName !== "INPUT") { e.preventDefault(); DH.go(g.getAttribute("data-go")); if (window.innerWidth <= 760) document.getElementById("side").classList.remove("open"); return; }
    var t = e.target.closest("[data-toast]"); if (t) { DH.toast(t.getAttribute("data-toast")); return; }
    var md = e.target.closest("[data-mode]"); if (md) { MODE = md.getAttribute("data-mode"); try { sessionStorage.setItem("dh-mode", MODE); } catch (er) {} render(); return; }
  });
  document.getElementById("menuBtn").addEventListener("click", function () { var s = document.getElementById("side"); if (window.innerWidth <= 760) s.classList.toggle("open"); else s.classList.toggle("collapsed"); setTimeout(function () { charts.forEach(function (c) { c.resize(); }); }, 50); });
  document.getElementById("gsearch").addEventListener("keydown", function (e) { if (e.key === "Enter") { DH.searchQ = e.target.value; DH.go("explorer"); } });
  document.getElementById("archBtn").addEventListener("click", function () { DH.arch(); });
  document.getElementById("featBtn").addEventListener("click", function () { DH.features(); });

  DH.start = function () { document.getElementById("shellLang").value = LANG; document.documentElement.lang = LANG === "uz" ? "uz-Latn" : LANG; render(); };
  // geliştirme yardımı: çevrilmemiş metinler
  DH.missList = function () { return Object.keys(DH.miss).sort(); };
  DH.allRoutes = function () { return MENU.reduce(function (a, g) { return a.concat(g[1].map(function (i) { return i[0]; })); }, []).concat(["doc-4756"]); };
})();
