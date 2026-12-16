sap.ui.define([], function () {
	"use strict";

	/** 12 adım türü (prototip designer KIND): etiket anahtarı, simge, şekil, palet tonu. */
	var KINDS = {
		start: { textKey: "dsKindStart", icon: "sap-icon://media-play", shape: "circle", tone: "g" },
		end: { textKey: "dsKindEnd", icon: "sap-icon://stop", shape: "circle", tone: "n" },
		task: { textKey: "dsKindTask", icon: "sap-icon://employee", shape: "rect", tone: "" },
		parallel: { textKey: "dsKindParallel", icon: "sap-icon://split", shape: "rect", tone: "" },
		gateway: { textKey: "dsKindGateway", icon: "sap-icon://decision", shape: "diamond", tone: "w" },
		review: { textKey: "dsKindReview", icon: "sap-icon://inspection", shape: "rect", tone: "" },
		final: { textKey: "dsKindFinal", icon: "sap-icon://locked", shape: "rect", tone: "g" },
		esign: { textKey: "dsKindEsign", icon: "sap-icon://signature", shape: "rect", tone: "v", planned: true },
		sap: { textKey: "dsKindSap", icon: "sap-icon://sap-box", shape: "rect", tone: "" },
		mail: { textKey: "dsKindMail", icon: "sap-icon://email", shape: "rect", tone: "" },
		timer: { textKey: "dsKindTimer", icon: "sap-icon://fob-watch", shape: "rect", tone: "" },
		sub: { textKey: "dsKindSub", icon: "sap-icon://process", shape: "rect", tone: "" }
	};
	var SIZE = { circle: [44, 44], diamond: [68, 68], rect: [200, 56] };
	/** Türe özgü ayarlar (STEP.settings JSON) ve varsayılanları; prototip designer özellik paneli. */
	var SETTINGS = {
		task: { subst: true },
		parallel: { subst: true },
		review: { mode: "track", who: "", collab: "co", accept: "owner", rounds: 3, interim: true, compare: true, ext: false },
		final: { verNo: "major", stop: true, acceptAll: true, pdfa: true, lock: true, keep: true, sap: true, cabinet: "" },
		esign: { provider: "", format: "pades" },
		sap: { op: "inv", onError: "r" },
		start: { trigger: "up", manual: true },
		end: { docStatus: "a", notify: true }
	};
	var STEP = { id: "", kind: "task", name: "", sub: "", x: 0, y: 0, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "",
		decisions: "", form: "", settings: "" };

	var ASSIGNED = ["task", "parallel", "review"];
	var PANEL_KEYS = ["assign", "role", "user", "rule", "slaAct", "form"];

	function str(v) {
		return v === undefined || v === null ? "" : String(v);
	}
	function num(v) {
		var n = Number(v);
		return isNaN(n) ? 0 : n;
	}
	function half(s) {
		return FlowGraph.nodeBox(s).h / 2;
	}
	function halfW(s) {
		return FlowGraph.nodeBox(s).w / 2;
	}
	/** Sayıya çevrilebilir mi (boş değil, sonlu). */
	function asNum(s) {
		var t = str(s).trim();
		return t !== "" && isFinite(Number(t)) ? Number(t) : null;
	}
	function cmp(a, b) {
		var na = asNum(a), nb = asNum(b);
		if (na !== null && nb !== null) {
			return na === nb ? 0 : na < nb ? -1 : 1;
		}
		return str(a) === str(b) ? 0 : str(a) < str(b) ? -1 : 1;
	}

	/**
	 * Akış grafiği (ZCL_DH_WF_GRAPH JSON biçimi): okuma/yazma, çizim ölçüleri, düzenleme ve istemci simülasyonu.
	 * @namespace zdh.main.screens.designer.FlowGraph
	 */
	var FlowGraph = {
		KINDS: KINDS,

		/** JSON metninden grafik; eksik alanlar varsayılanla. */
		fromJson: function (sJson) {
			var o = sJson ? JSON.parse(sJson) : {};
			return {
				steps: (o.steps || []).map(function (s) {
					var r = {};
					Object.keys(STEP).forEach(function (k) {
						r[k] = typeof STEP[k] === "number" ? num(s[k]) : str(s[k] === undefined ? STEP[k] : s[k]);
					});
					return r;
				}),
				edges: (o.edges || []).map(function (e) {
					var c = e.cond || {};
					return { src: str(e.src), tgt: str(e.tgt), label: str(e.label), ret: !!e.ret,
						cond: { field: str(c.field), op: str(c.op), low: str(c.low), high: str(c.high) } };
				})
			};
		},

		toJson: function (oGraph) {
			return JSON.stringify({ steps: oGraph.steps, edges: oGraph.edges });
		},

		/** Adımın ayarları: türün varsayılanları üzerine kayıtlı JSON; bozuk JSON yok sayılır. */
		settings: function (oStep) {
			var o = {};
			try {
				o = oStep.settings ? JSON.parse(oStep.settings) : {};
			} catch (e) {
				o = {};
			}
			return Object.assign({}, SETTINGS[oStep.kind] || {}, o && typeof o === "object" ? o : {});
		},

		/** Paneldeki ayarlardan yalnız türün anahtarları (gizli alanların değerleri kaydedilmez). */
		pickSettings: function (sKind, oSet) {
			var o = {};
			Object.keys(SETTINGS[sKind] || {}).forEach(function (k) {
				if (oSet && oSet[k] !== undefined) {
					o[k] = oSet[k];
				}
			});
			return o;
		},

		/** Atanan isteyen türler: arka uç doğrulayıcısı (084) ve motor bunları görev gibi işler. */
		hasAssignee: function (sKind) {
			return ASSIGNED.indexOf(sKind) >= 0;
		},

		/**
		 * Özellik panelindeki değerleri adıma yazar.
		 * @param {object} o adım
		 * @param {object} p panel (name, sub, hasSla, sla, assign, role, user, rule, slaAct, form, decisions[], set)
		 */
		/**
		 * Kullanıcı kutusunun anahtarı: seçili anahtar yoksa yazılan değer (kod ya da ad) listeden çözülür.
		 * Listede yoksa yazılan değer SAP kullanıcı kodu sayılır (büyük harf). Kutu adları gösterdiği için
		 * "31200" yazınca anahtar boş kalıyordu ve adım atamasız kaydediliyordu.
		 * @param {Array<{Uname: string, Name: string}>} aUsers kullanıcılar
		 * @param {string} sKey seçili anahtar
		 * @param {string} sTyped kutuya yazılan değer
		 * @returns {string} kullanıcı kodu; boşsa ""
		 */
		userKey: function (aUsers, sKey, sTyped) {
			if (sKey) {
				return sKey;
			}
			var s = String(sTyped || "").trim();
			if (!s) {
				return "";
			}
			var sUp = s.toLocaleUpperCase("tr"), sLow = s.toLocaleLowerCase("tr");
			var oHit = (aUsers || []).filter(function (u) {
				return String(u.Uname || "").toUpperCase() === s.toUpperCase() ||
					String(u.Name || "").toLocaleLowerCase("tr") === sLow;
			})[0];
			return oHit ? oHit.Uname : sUp;
		},

		applyPanel: function (o, p) {
			var aDec = p.decisions || [];
			o.name = p.name;
			o.sub = p.sub;
			o.sla = p.hasSla ? Number(p.sla) || 0 : o.sla;
			if (this.hasAssignee(o.kind)) {
				PANEL_KEYS.forEach(function (s) { o[s] = p[s] || ""; });
				o.role = p.assign === "role" ? p.role || "" : "";
				o.user = p.assign === "user" ? p.user || "" : "";
				o.rule = o.kind === "parallel" ? p.rule || "all" : "";
				o.decisions = ["A", "R", "B"].filter(function (d) { return aDec.indexOf(d) >= 0; }).join("") || "A";
			}
			var oSet = this.pickSettings(o.kind, p.set);
			o.settings = Object.keys(oSet).length ? JSON.stringify(oSet) : "";
		},

		/**
		 * Açılacak akış: adresteki akış; yoksa açık olan (kaydedilmemiş çizim korunur); o da yoksa ilki.
		 * @returns {string} akış kimliği ya da ""
		 */
		pickFlow: function (sQuery, sOpen, aIds) {
			if (sQuery && aIds.indexOf(sQuery) >= 0) {
				return sQuery;
			}
			return sOpen && aIds.indexOf(sOpen) >= 0 ? sOpen : aIds[0] || "";
		},

		step: function (oGraph, sId) {
			return oGraph.steps.filter(function (s) { return s.id === sId; })[0];
		},

		/** Adımın kutusu: merkez ve boyut (daire 44, eşkenar dörtgen 68, dikdörtgen 200×56). */
		nodeBox: function (oStep) {
			var a = SIZE[(KINDS[oStep.kind] || KINDS.task).shape];
			return { x: oStep.x, y: oStep.y, w: a[0], h: a[1] };
		},

		/**
		 * Kenar çizgisi: ileri kenar alttan üste dik açılı; iade kenarı sol kenardan iOffset x'ine, oradan hedefin soluna.
		 * @returns {{d: string, lx: number, ly: number}} SVG yolu ve etiket konumu
		 */
		edgePath: function (a, b, bRet, iOffset) {
			if (bRet) {
				var off = iOffset || 40;
				return { d: "M" + (a.x - halfW(a)) + " " + a.y + " H" + off + " V" + b.y + " H" + (b.x - halfW(b)),
					lx: off + 6, ly: Math.round((a.y + b.y) / 2) };
			}
			var y1 = a.y + half(a), y2 = b.y - half(b), my = Math.round((y1 + y2) / 2);
			return {
				d: a.x === b.x ? "M" + a.x + " " + y1 + " V" + y2 : "M" + a.x + " " + y1 + " V" + my + " H" + b.x + " V" + y2,
				lx: Math.round((a.x + b.x) / 2) + (b.x > a.x ? 30 : -60), ly: my - 6
			};
		},

		/** Yeni adım: kimlik "n" + (en büyük sayı + 1). */
		addStep: function (oGraph, sKind, x, y, sName) {
			var iMax = 0;
			oGraph.steps.forEach(function (s) {
				var m = /(\d+)$/.exec(s.id);
				iMax = Math.max(iMax, m ? Number(m[1]) : 0);
			});
			var o = Object.assign({}, STEP, { id: "n" + (iMax + 1), kind: sKind, name: sName || "", x: Math.round(x), y: Math.round(y) });
			oGraph.steps.push(o);
			return o;
		},

		/** Kenar ekler; aynı kenar, kendine bağlantı ya da olmayan adım → null. */
		connect: function (oGraph, sSrc, sTgt) {
			if (sSrc === sTgt || !FlowGraph.step(oGraph, sSrc) || !FlowGraph.step(oGraph, sTgt) ||
				oGraph.edges.some(function (e) { return e.src === sSrc && e.tgt === sTgt; })) {
				return null;
			}
			var e = { src: sSrc, tgt: sTgt, label: "", ret: false, cond: { field: "", op: "", low: "", high: "" } };
			oGraph.edges.push(e);
			return e;
		},

		/** Adımı kenarlarıyla siler. */
		remove: function (oGraph, sId) {
			var n = oGraph.steps.length;
			oGraph.steps = oGraph.steps.filter(function (s) { return s.id !== sId; });
			oGraph.edges = oGraph.edges.filter(function (e) { return e.src !== sId && e.tgt !== sId; });
			return oGraph.steps.length < n;
		},

		/** ZCL_DH_WF_COND kuralları: boş alan doğru; eksik değer yanlış; iki taraf sayıysa sayısal. */
		evalCond: function (oCond, mValues) {
			if (!oCond || !oCond.field) {
				return true;
			}
			var v = (mValues || {})[oCond.field];
			if (v === undefined || v === null || str(v).trim() === "") {
				return false;
			}
			switch (oCond.op) {
				case "EQ": return cmp(v, oCond.low) === 0;
				case "NE": return cmp(v, oCond.low) !== 0;
				case "GT": return cmp(v, oCond.low) > 0;
				case "GE": return cmp(v, oCond.low) >= 0;
				case "LT": return cmp(v, oCond.low) < 0;
				case "LE": return cmp(v, oCond.low) <= 0;
				case "CP": return str(v).toLowerCase().indexOf(str(oCond.low).toLowerCase()) >= 0;
				case "BT": return cmp(v, oCond.low) >= 0 && cmp(v, oCond.high) <= 0;
				default: return false;
			}
		},

		/** Koşullarda kullanılan alanlar (DECISION simülasyonda onay sayılır). */
		condFields: function (oGraph) {
			var a = [];
			oGraph.edges.forEach(function (e) {
				var f = e.cond.field;
				if (f && f !== "DECISION" && a.indexOf(f) < 0) {
					a.push(f);
				}
			});
			return a;
		},

		/**
		 * Örnek değerlerle yol (Ruling 9): görevler onaylanır (iade kenarı atlanır), koşul kapısı tüm kenarlara bakar;
		 * koşulu sağlayan ilk kenar, yoksa koşulsuz kenar. Bir adıma ikinci kez gelinirse döngü olarak durur.
		 * @returns {{path: string[], hours: number, done: boolean, loop: string}} yol, SLA toplamı
		 */
		simulate: function (oGraph, mValues) {
			var mVal = Object.assign({ DECISION: "A" }, mValues);
			var oStep = oGraph.steps.filter(function (s) { return s.kind === "start"; })[0];
			var r = { path: [], hours: 0, done: false, loop: "" };
			while (oStep) {
				if (r.path.indexOf(oStep.id) >= 0) {
					r.loop = oStep.id;
					return r;
				}
				r.path.push(oStep.id);
				r.hours += num(oStep.sla);
				if (oStep.kind === "end") {
					r.done = true;
					return r;
				}
				var bGate = oStep.kind === "gateway";
				var aOut = oGraph.edges.filter(function (e) { return e.src === oStep.id && (bGate || !e.ret); });
				var oNext = aOut.filter(function (e) { return e.cond.field && FlowGraph.evalCond(e.cond, mVal); })[0] ||
					aOut.filter(function (e) { return !e.cond.field; })[0];
				oStep = oNext && FlowGraph.step(oGraph, oNext.tgt);
			}
			return r;
		}
	};
	return FlowGraph;
});
