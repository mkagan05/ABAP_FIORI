sap.ui.define(["./Expr"], function (Expr) {
	"use strict";

	/** 14 adım türü (prototip designer KIND): etiket anahtarı, simge, şekil, palet tonu. */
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
		code: { textKey: "dsKindCode", icon: "sap-icon://syntax", shape: "rect", tone: "" },
		assign: { textKey: "dsKindAssign", icon: "sap-icon://edit-outside", shape: "rect", tone: "" },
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
		sap: { func: "", "in": [], out: [], returnVar: "", commit: "auto", retry: 0, waitMin: 5, onError: "stop", rerun: false },
		code: { "class": "", "in": [], out: [], commit: "none", retry: 0, waitMin: 5, onError: "stop", rerun: false },
		assign: { lines: [] },
		start: { trigger: "up", manual: true },
		end: { docStatus: "a", notify: true }
	};
	var STEP = { id: "", kind: "task", name: "", sub: "", x: 0, y: 0, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "",
		decisions: "", form: "", settings: "" };

	var VAR = { name: "", type: "S", init: "", descr: "" };
	var VAR_TYPES = ["S", "N", "D", "B"];
	/** Çalışmayan, motorun atlayıp geçmişe yazdığı türler. */
	var SKIPPED_KINDS = ["mail", "timer", "sub"];
	var SYS_KINDS = ["sap", "code"];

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

	function emptyCond() {
		return { field: "", op: "", low: "", high: "", expr: "" };
	}
	function isCond(c) {
		return !!(c && (c.field || String(c.expr || "").trim()));
	}
	/** Eşleme satırı: boş anahtarlar yazılmaz; count satırında alan/satır yoktur (ZCL_DH_WF_ENGINE ty_sys_map). */
	function cleanMap(o, bOut) {
		var r = { param: str(o.param).trim().toUpperCase() };
		if (bOut && o.count) {
			r.count = true;
		} else {
			if (str(o.field).trim()) {
				r.field = str(o.field).trim().toUpperCase();
			}
			if (num(o.row) > 0) {
				r.row = Math.floor(num(o.row));
			}
		}
		if (bOut) {
			r["var"] = str(o["var"]).trim().toUpperCase();
		} else {
			r.expr = str(o.expr);
		}
		return r;
	}

	/**
	 * Akış grafiği (ZCL_DH_WF_GRAPH JSON biçimi): okuma/yazma, çizim ölçüleri, düzenleme ve istemci simülasyonu.
	 * @namespace zdh.main.screens.designer.FlowGraph
	 */
	var FlowGraph = {
		KINDS: KINDS,
		SKIPPED_KINDS: SKIPPED_KINDS,
		VAR_TYPES: VAR_TYPES,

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
					return { src: str(e.src), tgt: str(e.tgt), label: str(e.label), ret: !!e.ret, err: !!e.err,
						cond: { field: str(c.field), op: str(c.op), low: str(c.low), high: str(c.high), expr: str(c.expr) } };
				}),
				vars: (o.vars || []).map(function (v) {
					return FlowGraph.cleanVar(v);
				})
			};
		},

		/** Değişken tanımı: yalnız name, type, init, descr (ekran alanları yazılmaz). */
		cleanVar: function (v) {
			var r = {};
			Object.keys(VAR).forEach(function (k) {
				r[k] = str(v[k] === undefined || v[k] === null || v[k] === "" ? VAR[k] : v[k]);
			});
			r.name = r.name.trim().toUpperCase();
			return r;
		},

		toJson: function (oGraph) {
			return JSON.stringify({ steps: oGraph.steps, edges: oGraph.edges, vars: (oGraph.vars || []).map(FlowGraph.cleanVar) });
		},

		/**
		 * Değişken tanımlarının sorunları, satır başına: "" yok, "name" ad kuralı ya da ayrılmış ad, "dup" yinelenen ad,
		 * "type" bilinmeyen tip.
		 */
		varIssues: function (aVars) {
			var aSeen = [];
			return (aVars || []).map(function (v) {
				var s = str(v.name).trim().toUpperCase();
				var sIssue = !Expr.isVarName(s) ? "name" : aSeen.indexOf(s) >= 0 ? "dup" : VAR_TYPES.indexOf(v.type) < 0 ? "type" : "";
				aSeen.push(s);
				return sIssue;
			});
		},

		/** SAP (fonksiyonu dolu) ya da kod adımı: yayını yalnız yönetici yapar (ileti 188). */
		needsAdmin: function (oGraph) {
			return oGraph.steps.some(function (s) {
				return s.kind === "code" || (s.kind === "sap" && !!str(FlowGraph.settings(s).func).trim());
			});
		},

		/** Çalıştırılan sistem adımı mı (fonksiyonsuz SAP adımı atlanır). */
		isSystemStep: function (oStep) {
			return oStep.kind === "code" || (oStep.kind === "sap" && !!str(FlowGraph.settings(oStep).func).trim());
		},

		/**
		 * Kayıtlı ayarların eski değerleri (motor settings_sys ile aynı): onError "r" → retry 3 (verilmemişse) + "wait",
		 * "s" → "stop"; kaldırılan "op" silinir. Yalnız verilen anahtarlar döner.
		 */
		normalizeSettings: function (sKind, o) {
			var r = Object.assign({}, o);
			if (SYS_KINDS.indexOf(sKind) >= 0) {
				delete r.op;
				if (r.onError === "r") {
					r.retry = num(r.retry) || 3;
					r.onError = "wait";
				} else if (r.onError === "s") {
					r.onError = "stop";
				}
			}
			return r;
		},

		/** Adımın ayarları: türün varsayılanları üzerine kayıtlı JSON; bozuk JSON yok sayılır. */
		settings: function (oStep) {
			var o = {};
			try {
				o = oStep.settings ? JSON.parse(oStep.settings) : {};
			} catch (e) {
				o = {};
			}
			var oDef = JSON.parse(JSON.stringify(SETTINGS[oStep.kind] || {}));
			return Object.assign(oDef, this.normalizeSettings(oStep.kind, o && typeof o === "object" ? o : {}));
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
			if (o.kind === "assign") {
				oSet.lines = (oSet.lines || []).map(function (x) { return typeof x === "string" ? x : str(x && x.text); })
					.filter(function (x) { return x.trim() !== ""; });
			}
			if (SYS_KINDS.indexOf(o.kind) >= 0) {
				oSet[o.kind === "sap" ? "func" : "class"] = str(oSet[o.kind === "sap" ? "func" : "class"]).trim().toUpperCase();
				if (o.kind === "sap") {
					oSet.returnVar = str(oSet.returnVar).trim().toUpperCase();
				}
				oSet["in"] = (oSet["in"] || []).filter(function (m) { return str(m.param).trim(); }).map(function (m) { return cleanMap(m, false); });
				oSet.out = (oSet.out || []).filter(function (m) { return str(m.param).trim(); }).map(function (m) { return cleanMap(m, true); });
				oSet.retry = Math.max(0, Math.min(5, Math.floor(num(oSet.retry))));
				oSet.waitMin = Math.max(1, Math.floor(num(oSet.waitMin)) || 5);
				oSet.rerun = !!oSet.rerun;
			}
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
			var e = { src: sSrc, tgt: sTgt, label: "", ret: false, err: false, cond: emptyCond() };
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

		/**
		 * ZCL_DH_WF_COND kuralları: ifade doluysa yalnız o (hata ya da mantıksal olmayan sonuç yanlış); boş alan doğru;
		 * eksik değer yanlış; iki taraf sayıysa sayısal.
		 * @param {object} [oEnv] ifade ortamı (Expr.env); verilmezse mValues'tan kurulur
		 */
		evalCond: function (oCond, mValues, oEnv) {
			if (oCond && str(oCond.expr).trim()) {
				try {
					return Expr.evaluateBool(oCond.expr, oEnv || Expr.env({ values: mValues }));
				} catch (e) {
					return false;
				}
			}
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

		/** Koşullarda kullanılan alanlar; ifadelerde DOC.X ve IDX.X (DECISION simülasyonda onay sayılır). */
		condFields: function (oGraph) {
			var a = [];
			var add = function (f) {
				if (f && f !== "DECISION" && a.indexOf(f) < 0) {
					a.push(f);
				}
			};
			oGraph.edges.forEach(function (e) {
				if (str(e.cond.expr).trim()) {
					var r = Expr.refs(e.cond.expr);
					r.doc.concat(r.idx).forEach(add);
				} else {
					add(e.cond.field);
				}
			});
			return a;
		},

		/**
		 * Dene/simülasyon penceresinin değişken satırları. Pencerede girilen eski değer, tanımdaki başlangıç
		 * değeri değişmedikçe korunur; değiştiyse yeni başlangıç değeri gelir.
		 * @param {object[]} aVars değişken tanımları
		 * @param {Array<{name: string, value: string, init: string}>} aOld pencerenin önceki satırları
		 * @returns {Array<{name: string, value: string, init: string}>} satırlar
		 */
		startValues: function (aVars, aOld) {
			return (aVars || []).map(function (v) {
				var sInit = str(v.init);
				var o = (aOld || []).filter(function (x) { return x.name === v.name && x.init === sInit; })[0];
				return { name: v.name, value: o ? o.value : sInit, init: sInit };
			});
		},

		/** Başlangıç değerleri: tanımın INIT'i tipe göre; uymayan INIT boş (ZCL_DH_WF_VARS init). */
		initVars: function (oGraph, mOver) {
			var m = {};
			(oGraph.vars || []).forEach(function (v) {
				var d = FlowGraph.cleanVar(v), s = mOver && mOver[d.name] !== undefined ? mOver[d.name] : d.init;
				try {
					m[d.name] = Expr.store(d.name, d.type, { kind: "S", value: str(s) });
				} catch (e) {
					m[d.name] = "";
				}
			});
			return m;
		},

		/** Grafiğin ifade ortamı: değişkenler (tanım ve değer), belge/indeks alanları. */
		env: function (oGraph, mValues, mVars) {
			return Expr.env({ defs: (oGraph.vars || []).map(FlowGraph.cleanVar), vars: mVars || this.initVars(oGraph), values: mValues });
		},

		/**
		 * Atama satırı "AD = ifade" (motor parse_assign): ilk "=" ayırır; ad kuralı 180.
		 * @returns {{name: string, expr: string}} satır
		 * @throws {Error} 178 "=" yok, 180 geçersiz ad
		 */
		parseAssign: function (sLine) {
			var i = str(sLine).indexOf("=");
			if (i < 0) {
				var e = new Error("178");
				e.msgno = "178";
				e.args = ["1", str(sLine)];
				throw e;
			}
			var sName = sLine.slice(0, i).trim().toUpperCase();
			if (!/^[A-Z][A-Z0-9_]{0,29}$/.test(sName)) {
				var e2 = new Error("180");
				e2.msgno = "180";
				e2.args = [sName];
				throw e2;
			}
			return { name: sName, expr: sLine.slice(i + 1) };
		},

		/**
		 * Örnek değerlerle yol (Ruling 9): görevler onaylanır (iade kenarı atlanır), koşul kapısı tüm kenarlara bakar;
		 * koşulu sağlayan ilk kenar, yoksa koşulsuz kenar ("Değilse"). Hata kenarları yalnız sistem adımı hatasında.
		 * Atama satırları değerlendirilir (hata örneği durdurur). SAP/kod adımları çağrılmaz: oOpt.sys "err" ise
		 * hata varsayılır (onError "branch" hata kenarına gider, diğerleri durur; "wait" örneğin beklediğini bildirir),
		 * yoksa başarı. Bir adıma ikinci kez gelinirse döngü olarak durur.
		 * @param {object} [oOpt] vars: başlangıç değerleri (ad → metin), sys: "ok" | "err"
		 * @returns {{path: string[], hours: number, done: boolean, loop: string, failed: string, error: Error,
		 *   vars: object, sys: object[], sysError: string, wait: boolean}} yol, SLA toplamı, son değişken değerleri,
		 *   sistem adımı sonuçları ({id, ok, error})
		 */
		simulate: function (oGraph, mValues, oOpt) {
			oOpt = oOpt || {};
			return new Sim(oGraph, mValues, oOpt).run(function () {
				return { ok: oOpt.sys !== "err" };
			});
		},

		/**
		 * simulate gibi; oOpt.call verilirse SAP/kod adımları gerçekten çağrılır (WfTry, geri alınır):
		 * call(oStep, mVars) → Promise<{ok, error, vars}>. Dönen değişkenler (saklama biçimi) sonraki koşul ve
		 * adımlarda kullanılır; reddedilen çağrı adımın hatasıdır. call yoksa sonuç simulate ile aynıdır.
		 * @returns {Promise<object>} simulate sonucu
		 */
		simulateAsync: function (oGraph, mValues, oOpt) {
			oOpt = oOpt || {};
			var fnSys = oOpt.call ? function (oStep, mVars) {
				return Promise.resolve().then(function () {
					return oOpt.call(oStep, mVars);
				}).catch(function (e) {
					return { ok: false, error: e && e.message || String(e) };
				});
			} : function () {
				return { ok: oOpt.sys !== "err" };
			};
			try {
				return Promise.resolve(new Sim(oGraph, mValues, oOpt).run(fnSys));
			} catch (e) {
				return Promise.reject(e);
			}
		}
	};

	/**
	 * Simülasyon durumu: run( ) sistem adımında fnSys'in sonucu Promise ise orada durur, sonuç gelince kaldığı
	 * yerden sürer (adıma giriş — yol, SLA, atama — yinelenmez).
	 */
	function Sim(oGraph, mValues, oOpt) {
		this.g = oGraph;
		this.mVal = Object.assign({ DECISION: "A" }, mValues);
		this.env = FlowGraph.env(oGraph, this.mVal, FlowGraph.initVars(oGraph, oOpt.vars));
		this.step = oGraph.steps.filter(function (s) { return s.kind === "start"; })[0];
		this.entered = false;
		this.res = undefined;
		this.r = { path: [], hours: 0, done: false, loop: "", failed: "", error: null, vars: this.env.vars, sys: [], sysError: "", wait: false };
	}

	Sim.prototype.run = function (fnSys) {
		var r = this.r, oEnv = this.env, g = this.g, that = this;
		while (this.step) {
			var oStep = this.step;
			if (!this.entered) {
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
				if (oStep.kind === "assign") {
					try {
						FlowGraph.settings(oStep).lines.forEach(function (sLine) {
							if (str(sLine).trim()) {
								var a = FlowGraph.parseAssign(sLine);
								oEnv.set(a.name, Expr.evaluate(a.expr, oEnv));
							}
						});
					} catch (e) {
						r.failed = oStep.id;
						r.error = e;
						return r;
					}
				}
				this.entered = true;
			}
			var bErr = false;
			if (FlowGraph.isSystemStep(oStep)) {
				var oRes = this.res !== undefined ? this.res : fnSys(oStep, Object.assign({}, oEnv.vars));
				if (oRes && typeof oRes.then === "function") {
					return oRes.then(function (x) {
						that.res = x || { ok: false };
						return that.run(fnSys);
					});
				}
				this.res = undefined;
				oRes = oRes || { ok: false };
				// Motor gibi: hata da olsa dönen değerler (adım öncesi + returnVar) geçerlidir; yalnız tanımlı değişkenler.
				Object.keys(oRes.vars || {}).forEach(function (k) {
					if (Object.prototype.hasOwnProperty.call(oEnv.vars, k)) {
						oEnv.vars[k] = str(oRes.vars[k]);
					}
				});
				bErr = oRes.ok === false;
				r.sys.push({ id: oStep.id, ok: !bErr, error: bErr ? str(oRes.error) : "" });
			}
			var sId = oStep.id, bGate = oStep.kind === "gateway", oNext;
			if (bErr) {
				var sOnError = FlowGraph.settings(oStep).onError;
				oNext = sOnError === "branch" && g.edges.filter(function (e) { return e.src === sId && e.err; })[0];
				if (!oNext) {
					r.failed = sId;
					r.sysError = r.sys[r.sys.length - 1].error;
					r.wait = sOnError === "wait";
					return r;
				}
			} else {
				var aOut = g.edges.filter(function (e) { return e.src === sId && !e.err && (bGate || !e.ret); });
				oNext = aOut.filter(function (e) { return isCond(e.cond) && FlowGraph.evalCond(e.cond, that.mVal, oEnv); })[0] ||
					aOut.filter(function (e) { return !isCond(e.cond); })[0];
			}
			this.step = oNext && FlowGraph.step(g, oNext.tgt);
			this.entered = false;
		}
		return r;
	};
	return FlowGraph;
});
