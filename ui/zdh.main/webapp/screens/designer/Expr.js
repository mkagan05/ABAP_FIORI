sap.ui.define([], function () {
	"use strict";

	/*
	 * ZCL_DH_WF_EXPR'in istemci kopyası: aynı dil, öncelik, fonksiyonlar ve sınırlar. Yalnız tasarımcının "Dene"
	 * düğmesi ve simülasyonu içindir; güvenlik ya da asıl değerlendirme arka uçtadır.
	 * Öncelik (düşükten yükseğe): OR, AND, NOT, = <> < <= > >= (zincirlenmez), &, + -, * /, tekli -, ().
	 * Değer: { kind: "S"|"N"|"D"|"B", value } (N sayı, B mantıksal, S/D metin; D YYYYMMDD).
	 * Hata: Error; msgno (178 sözdizimi/tip, 179 değişken, 181 sıfıra bölme, 182 sınır, 192 tip, 193 fonksiyon),
	 * args (ileti değişkenleri) ve position (1 tabanlı konum; bilinmiyorsa 0).
	 */
	var MAX_LEN = 1000, MAX_DEPTH = 20;
	var RESERVED = ["DOC", "IDX", "TRUE", "FALSE", "NULL", "AND", "OR", "NOT"];
	var DOC_FIELDS = ["DOCTYPE", "SECTOR", "UNIT", "DECISION", "TITLE", "BOTYPE", "BOKEY"];
	var OPS = { 1: ["OR"], 2: ["AND"], 4: ["=", "<>", "<", "<=", ">", ">="], 5: ["&"], 6: ["+", "-"], 7: ["*", "/"] };
	var ARITY = { TODAY: 0, NOW: 0, UPPER: 1, LOWER: 1, TRIM: 1, LEN: 1, NUM: 1, STR: 1, ISEMPTY: 1,
		CONTAINS: 2, STARTS: 2, ADDDAYS: 2, ROUND: 2, SUBSTR: 3, IF: 3 };
	var NUM_RE = /^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/;

	function ExprError(sNo, aArgs, iPos) {
		var e = new Error("DocHub " + sNo + ": " + (aArgs || []).join(" "));
		e.msgno = sNo;
		e.args = aArgs || [];
		e.position = iPos || 0;
		return e;
	}
	function syntaxError(oTok) {
		return ExprError("178", [String(oTok.pos), oTok.kind === "E" ? "END" : oTok.text], oTok.pos);
	}
	function typeError(iPos, sWhat) {
		return ExprError("178", [String(iPos), sWhat], iPos);
	}
	function arity(sName) {
		return Object.prototype.hasOwnProperty.call(ARITY, sName) ? ARITY[sName] : -1;
	}

	/** Üstel gösterimi düz ondalığa çevirir (ABAP plain_number). */
	function plain(n) {
		var s = String(Number(Number(n).toPrecision(15)));
		var bNeg = s.charAt(0) === "-";
		if (bNeg) {
			s = s.slice(1);
		}
		var a = s.toUpperCase().split("E"), iExp = a[1] ? Number(a[1]) : 0;
		var b = a[0].split("."), sInt = b[0], sFrac = b[1] || "", sDig = sInt + sFrac;
		var iPoint = sInt.length + iExp;
		if (iPoint <= 0) {
			sInt = "0";
			sFrac = new Array(1 - iPoint).join("0") + sDig;
		} else if (iPoint >= sDig.length) {
			sInt = sDig + new Array(iPoint - sDig.length + 1).join("0");
			sFrac = "";
		} else {
			sInt = sDig.slice(0, iPoint);
			sFrac = sDig.slice(iPoint);
		}
		sInt = sInt.replace(/^0+/, "") || "0";
		sFrac = sFrac.replace(/0+$/, "");
		var r = sFrac ? sInt + "." + sFrac : sInt;
		return bNeg && r !== "0" ? "-" + r : r;
	}

	function toText(v) {
		switch (v.kind) {
			case "N": return plain(v.value);
			case "B": return v.value ? "TRUE" : "FALSE";
			default: return v.value === undefined || v.value === null ? "" : String(v.value);
		}
	}
	/** Sayıya dönüşür mü (B hiçbir zaman, boş metin değil). @returns {number|null} */
	function toNumber(v) {
		if (v.kind === "N") {
			return v.value;
		}
		if (v.kind === "B") {
			return null;
		}
		var s = String(v.value || "").trim();
		return s && NUM_RE.test(s) ? Number(s) : null;
	}
	function asNumber(v, iPos, sWhat) {
		var n = toNumber(v);
		if (n === null || !isFinite(n)) {
			throw typeError(iPos, sWhat);
		}
		return n;
	}
	function asInt(v, iPos, sWhat) {
		return Math.trunc(asNumber(v, iPos, sWhat));
	}
	function asBool(v, iPos, sWhat) {
		if (v.kind !== "B") {
			throw typeError(iPos, sWhat);
		}
		return v.value;
	}
	/** YYYYMMDD geçerli tarih mi; geçerliyse UTC Date. */
	function date(s) {
		if (!/^\d{8}$/.test(s)) {
			return null;
		}
		var y = Number(s.slice(0, 4)), m = Number(s.slice(4, 6)), d = Number(s.slice(6, 8));
		var o = new Date(Date.UTC(2000, m - 1, d));
		o.setUTCFullYear(y);
		return y >= 1 && o.getUTCFullYear() === y && o.getUTCMonth() === m - 1 && o.getUTCDate() === d ? o : null;
	}
	function ymd(o) {
		var p = function (n, l) { return String(n).padStart(l, "0"); };
		return p(o.getUTCFullYear(), 4) + p(o.getUTCMonth() + 1, 2) + p(o.getUTCDate(), 2);
	}
	function asDate(v, iPos, sWhat) {
		var o = date(toText(v).trim().replace(/\s+/g, " "));
		if (!o) {
			throw typeError(iPos, sWhat);
		}
		return o;
	}
	function round(x, iDec, iPos) {
		// Yarım yukarı (sıfırdan uzağa), ABAP round( ) gibi; üs gösterimiyle 1.005 gibi değerler doğru yuvarlanır.
		var s = x < 0 ? -1 : 1, a = Math.abs(x);
		var r = String(a).indexOf("e") >= 0 ? Math.round(a * Math.pow(10, iDec)) / Math.pow(10, iDec) :
			Number(Math.round(Number(a + "e" + iDec)) + "e" + -iDec);
		if (!isFinite(r)) {
			throw typeError(iPos, "ROUND");
		}
		return s * r;
	}
	function compare(a, b, sOp) {
		var na = toNumber(a), nb = toNumber(b), x, y;
		if (na !== null && nb !== null) {
			x = na;
			y = nb;
		} else {
			x = toText(a).toUpperCase();
			y = toText(b).toUpperCase();
		}
		switch (sOp) {
			case "=": return x === y;
			case "<>": return x !== y;
			case "<": return x < y;
			case "<=": return x <= y;
			case ">": return x > y;
			default: return x >= y;
		}
	}

	function tokenize(s) {
		var aTok = [], i = 0, n = s.length, j, c, sNext, t;
		var isDigit = function (ch) { return ch >= "0" && ch <= "9"; };
		var isLetter = function (ch) { return /^[A-Z]$/.test(ch.toUpperCase()); };
		var isWord = function (ch) { return /^[A-Z0-9_]$/.test(ch.toUpperCase()); };
		while (i < n) {
			c = s.charAt(i);
			sNext = s.charAt(i + 1);
			if (" \t\n\r".indexOf(c) >= 0) {
				i++;
				continue;
			}
			t = { kind: "", text: "", pos: i + 1 };
			j = i + 1;
			if (isDigit(c)) {
				while (j < n && isDigit(s.charAt(j))) {
					j++;
				}
				if (j + 1 < n && s.charAt(j) === "." && isDigit(s.charAt(j + 1))) {
					j++;
					while (j < n && isDigit(s.charAt(j))) {
						j++;
					}
				}
				t.kind = "N";
				t.text = s.slice(i, j);
			} else if (c === "'") {
				t.kind = "S";
				for (;;) {
					if (j >= n) {
						throw syntaxError({ kind: "S", text: "'", pos: i + 1 });
					}
					var ch = s.charAt(j++);
					if (ch !== "'") {
						t.text += ch;
					} else if (j < n && s.charAt(j) === "'") {
						t.text += "'";
						j++;
					} else {
						break;
					}
				}
			} else if (isLetter(c)) {
				while (j < n && isWord(s.charAt(j))) {
					j++;
				}
				if (j + 1 < n && s.charAt(j) === "." && isWord(s.charAt(j + 1))) {
					j++;
					while (j < n && isWord(s.charAt(j))) {
						j++;
					}
				}
				t.kind = "I";
				t.text = s.slice(i, j).toUpperCase();
			} else if ((c === "<" && (sNext === ">" || sNext === "=")) || (c === ">" && sNext === "=")) {
				t.kind = "O";
				t.text = c + sNext;
				j++;
			} else if ("+-*/&=<>(),".indexOf(c) >= 0) {
				t.kind = "O";
				t.text = c;
			} else {
				throw syntaxError({ kind: "O", text: c, pos: i + 1 });
			}
			aTok.push(t);
			i = j;
		}
		aTok.push({ kind: "E", text: "", pos: n + 1 });
		return aTok;
	}

	/** Özyinelemeli iniş ayrıştırıcı; düğümler { kind, name, val, pos, kids }. */
	function Parser(sExpr) {
		if (sExpr.length > MAX_LEN) {
			throw ExprError("182");
		}
		this.tok = tokenize(sExpr);
		this.i = 0;
		this.depth = 0;
		this.nodes = [];
		this.root = this.bin(1);
		if (this.peek().kind !== "E") {
			throw syntaxError(this.peek());
		}
	}
	Parser.prototype = {
		peek: function () {
			return this.tok[this.i];
		},
		add: function (o) {
			this.nodes.push(o);
			return o;
		},
		enter: function () {
			if (++this.depth > MAX_DEPTH) {
				throw ExprError("182");
			}
		},
		accept: function (s) {
			var t = this.peek();
			if (t.kind === "O" && t.text === s) {
				this.i++;
				return true;
			}
			return false;
		},
		expect: function (s) {
			if (!this.accept(s)) {
				throw syntaxError(this.peek());
			}
		},
		next: function (iLevel) {
			if (iLevel + 1 === 3) {
				return this.not();
			}
			return iLevel + 1 === 8 ? this.unary() : this.bin(iLevel + 1);
		},
		bin: function (iLevel) {
			var aOps = OPS[iLevel], r = this.next(iLevel);
			for (;;) {
				var t = this.peek();
				if ((t.kind !== "O" && t.kind !== "I") || aOps.indexOf(t.text) < 0) {
					return r;
				}
				this.i++;
				r = this.add({ kind: "B", name: t.text, pos: t.pos, kids: [r, this.next(iLevel)] });
				if (iLevel === 4) {
					return r;
				}
			}
		},
		not: function () {
			var aPos = [];
			while (this.peek().kind === "I" && this.peek().text === "NOT") {
				aPos.push(this.peek().pos);
				this.i++;
			}
			var r = this.bin(4), that = this;
			aPos.forEach(function (p) { r = that.add({ kind: "T", name: "NOT", pos: p, kids: [r] }); });
			return r;
		},
		unary: function () {
			var aPos = [];
			while (this.peek().kind === "O" && this.peek().text === "-") {
				aPos.push(this.peek().pos);
				this.i++;
			}
			var r = this.primary(), that = this;
			aPos.forEach(function (p) { r = that.add({ kind: "U", name: "-", pos: p, kids: [r] }); });
			return r;
		},
		primary: function () {
			var t = this.peek(), r;
			switch (t.kind) {
				case "N":
					this.i++;
					return this.add({ kind: "L", pos: t.pos, val: { kind: "N", value: Number(t.text) } });
				case "S":
					this.i++;
					return this.add({ kind: "L", pos: t.pos, val: { kind: "S", value: t.text } });
				case "I":
					this.i++;
					return this.name(t);
				case "O":
					if (t.text !== "(") {
						throw syntaxError(t);
					}
					this.i++;
					this.enter();
					r = this.bin(1);
					this.expect(")");
					this.depth--;
					return r;
				default:
					throw syntaxError(t);
			}
		},
		name: function (t) {
			var o = { pos: t.pos, kids: [] };
			if (t.text === "TRUE" || t.text === "FALSE") {
				o.kind = "L";
				o.val = { kind: "B", value: t.text === "TRUE" };
				return this.add(o);
			}
			if (t.text === "NULL") {
				o.kind = "L";
				o.val = { kind: "S", value: "" };
				return this.add(o);
			}
			if (["AND", "OR", "NOT", "DOC", "IDX"].indexOf(t.text) >= 0) {
				throw syntaxError(t);
			}
			if (this.peek().kind === "O" && this.peek().text === "(") {
				this.i++;
				this.enter();
				o.kind = "F";
				o.name = t.text;
				if (!this.accept(")")) {
					do {
						o.kids.push(this.bin(1));
					} while (this.accept(","));
					this.expect(")");
				}
				this.depth--;
				var n = arity(o.name);
				if (n >= 0 && o.kids.length !== n) {
					throw typeError(t.pos, t.text);
				}
			} else if (t.text.indexOf(".") >= 0) {
				var a = t.text.split("."), sHead = a[0];
				if (sHead === "DOC" && DOC_FIELDS.indexOf(a[1]) >= 0) {
					o.kind = "D";
				} else if (sHead === "IDX") {
					o.kind = "X";
				} else {
					throw syntaxError(t);
				}
				o.name = a[1];
			} else {
				o.kind = "V";
				o.name = t.text;
			}
			return this.add(o);
		}
	};

	function evalNode(o, oEnv) {
		var arg = function (i) { return evalNode(o.kids[i], oEnv); };
		switch (o.kind) {
			case "L": return o.val;
			case "V": return oEnv.getVar(o.name, o.pos);
			case "D": return oEnv.doc(o.name);
			case "X": return oEnv.idx(o.name);
			case "U": return { kind: "N", value: 0 - asNumber(arg(0), o.pos, "-") };
			case "T": return { kind: "B", value: !asBool(arg(0), o.pos, "NOT") };
			case "B": return binary(o, arg);
			default: return call(o, arg, oEnv);
		}
	}

	function binary(o, arg) {
		var a = arg(0);
		if (o.name === "AND" || o.name === "OR") {
			var bLeft = asBool(a, o.pos, o.name);
			if ((o.name === "AND" && !bLeft) || (o.name === "OR" && bLeft)) {
				return { kind: "B", value: bLeft };
			}
			return { kind: "B", value: asBool(arg(1), o.pos, o.name) };
		}
		var b = arg(1);
		if (o.name === "&") {
			return { kind: "S", value: toText(a) + toText(b) };
		}
		if (OPS[4].indexOf(o.name) >= 0) {
			return { kind: "B", value: compare(a, b, o.name) };
		}
		var x = asNumber(a, o.pos, o.name), y = asNumber(b, o.pos, o.name), r;
		if (o.name === "/" && y === 0) {
			throw ExprError("181", [], o.pos);
		}
		switch (o.name) {
			case "+": r = x + y; break;
			case "-": r = x - y; break;
			case "*": r = x * y; break;
			default: r = x / y;
		}
		if (!isFinite(r)) {
			throw typeError(o.pos, o.name);
		}
		return { kind: "N", value: r };
	}

	function call(o, arg, oEnv) {
		var p = o.pos, f = o.name, s, v, n;
		switch (f) {
			case "IF":
				return arg(asBool(arg(0), p, f) ? 1 : 2);
			case "UPPER": return { kind: "S", value: toText(arg(0)).toUpperCase() };
			case "LOWER": return { kind: "S", value: toText(arg(0)).toLowerCase() };
			case "TRIM": return { kind: "S", value: toText(arg(0)).replace(/^ +| +$/g, "") };
			case "LEN": return { kind: "N", value: toText(arg(0)).length };
			case "SUBSTR":
				s = toText(arg(0));
				var iOff = Math.max(asInt(arg(1), p, f) - 1, 0), iCnt = asInt(arg(2), p, f);
				return { kind: "S", value: iOff < s.length && iCnt > 0 ? s.substr(iOff, iCnt) : "" };
			case "CONTAINS":
			case "STARTS":
				s = toText(arg(0)).toUpperCase();
				var sSub = toText(arg(1)).toUpperCase();
				return { kind: "B", value: !sSub || (f === "CONTAINS" ? s.indexOf(sSub) >= 0 : s.indexOf(sSub) === 0) };
			case "TODAY":
			case "NOW":
				var oNow = oEnv.now();
				var sTime = [oNow.getUTCHours(), oNow.getUTCMinutes(), oNow.getUTCSeconds()].map(function (x) {
					return String(x).padStart(2, "0");
				}).join("");
				return f === "TODAY" ? { kind: "D", value: ymd(oNow) } : { kind: "S", value: ymd(oNow) + sTime };
			case "ADDDAYS":
				var oDate = asDate(arg(0), p, f);
				n = asInt(arg(1), p, f);
				oDate.setUTCDate(oDate.getUTCDate() + n);
				if (isNaN(oDate.getTime()) || oDate.getUTCFullYear() < 1 || oDate.getUTCFullYear() > 9999) {
					throw typeError(p, f);
				}
				return { kind: "D", value: ymd(oDate) };
			case "NUM": return { kind: "N", value: asNumber(arg(0), p, f) };
			case "STR": return { kind: "S", value: toText(arg(0)) };
			case "ISEMPTY":
				v = arg(0);
				return { kind: "B", value: v.kind !== "N" && v.kind !== "B" && String(v.value || "").trim() === "" };
			case "ROUND":
				var x = asNumber(arg(0), p, f);
				return { kind: "N", value: round(x, asInt(arg(1), p, f), p) };
			default:
				throw ExprError("193", [f], p);
		}
	}

	/** Tipli değişken değeri (ZCL_DH_WF_VARS get_var): boş NULL (S), bozuk sayı metin kalır. */
	function typed(sType, sText) {
		var s = sText === undefined || sText === null ? "" : String(sText);
		if (!s) {
			return { kind: "S", value: "" };
		}
		switch (sType) {
			case "N": return NUM_RE.test(s.trim()) ? { kind: "N", value: Number(s) } : { kind: "S", value: s };
			case "D": return { kind: "D", value: s };
			case "B": return { kind: "B", value: s.toUpperCase() === "TRUE" };
			default: return { kind: "S", value: s };
		}
	}

	/**
	 * @namespace zdh.main.screens.designer.Expr
	 */
	var Expr = {
		MAX_LEN: MAX_LEN,
		MAX_DEPTH: MAX_DEPTH,
		RESERVED: RESERVED,

		/**
		 * Ortam: değişken tanımları (defs [{name,type}]), saklanan değerler (vars {AD: metin}),
		 * belge/indeks alanları (values {ALAN: metin}; DOC.X ve IDX.X aynı yerden okunur), now (Date).
		 * @returns {object} getVar/doc/idx/now/set
		 */
		env: function (o) {
			o = o || {};
			var mDef = {}, mVar = Object.assign({}, o.vars || {}), mVal = o.values || {};
			(o.defs || []).forEach(function (d) { mDef[String(d.name || "").toUpperCase()] = d.type || "S"; });
			var field = function (f) {
				var v = mVal[f];
				return { kind: "S", value: v === undefined || v === null ? "" : String(v).trim() };
			};
			return {
				vars: mVar,
				getVar: function (sName, iPos) {
					if (!Object.prototype.hasOwnProperty.call(mDef, sName)) {
						throw ExprError("179", [sName], iPos);
					}
					return typed(mDef[sName], mVar[sName]);
				},
				/** Atama: tipine göre saklar; 179 tanımsız, 192 uymayan değer. */
				set: function (sName, oVal) {
					var s = String(sName || "").trim().toUpperCase();
					if (!Object.prototype.hasOwnProperty.call(mDef, s)) {
						throw ExprError("179", [s]);
					}
					mVar[s] = Expr.store(s, mDef[s], oVal);
				},
				doc: field,
				idx: field,
				now: function () { return o.now || new Date(); }
			};
		},

		/**
		 * İfadeyi değerlendirir.
		 * @param {string} sExpr ifade
		 * @param {object} [oEnv] Expr.env( ) ya da onun girdisi
		 * @returns {{kind: string, value: *}} değer
		 * @throws {Error} msgno, args, position
		 */
		evaluate: function (sExpr, oEnv) {
			var oParser = new Parser(String(sExpr || ""));
			var oBad = oParser.nodes.filter(function (n) { return n.kind === "F" && arity(n.name) < 0; })[0];
			if (oBad) {
				throw ExprError("193", [oBad.name], oBad.pos);
			}
			return evalNode(oParser.root, oEnv && typeof oEnv.getVar === "function" ? oEnv : Expr.env(oEnv));
		},

		/** Mantıksal sonuç; B değilse 178. */
		evaluateBool: function (sExpr, oEnv) {
			var v = Expr.evaluate(sExpr, oEnv);
			return asBool(v, 1, toText(v));
		},

		/**
		 * Değerlendirmeden denetim (ZCL_DH_WF_EXPR check_msgs): sözdizimi, bilinmeyen değişken ve fonksiyon.
		 * @param {string} sExpr ifade
		 * @param {string[]} aVars tanımlı değişken adları
		 * @returns {Error[]} hatalar
		 */
		check: function (sExpr, aVars) {
			var oParser;
			try {
				oParser = new Parser(String(sExpr || ""));
			} catch (e) {
				return [e];
			}
			var aNames = (aVars || []).map(function (s) { return String(s).trim().toUpperCase(); }), aErr = [], aSeen = [];
			oParser.nodes.forEach(function (n) {
				var e = n.kind === "V" && aNames.indexOf(n.name) < 0 ? ExprError("179", [n.name], n.pos) :
					n.kind === "F" && arity(n.name) < 0 ? ExprError("193", [n.name], n.pos) : null;
				if (e && aSeen.indexOf(e.msgno + n.name) < 0) {
					aSeen.push(e.msgno + n.name);
					aErr.push(e);
				}
			});
			return aErr;
		},

		/** İfadenin başvurduğu değişkenler, belge ve indeks alanları (ayrıştırılamazsa boş). */
		refs: function (sExpr) {
			var r = { vars: [], doc: [], idx: [] }, oParser;
			try {
				oParser = new Parser(String(sExpr || ""));
			} catch (e) {
				return r;
			}
			var add = function (a, s) {
				if (a.indexOf(s) < 0) {
					a.push(s);
				}
			};
			oParser.nodes.forEach(function (n) {
				if (n.kind === "V") {
					add(r.vars, n.name);
				} else if (n.kind === "D") {
					add(r.doc, n.name);
				} else if (n.kind === "X") {
					add(r.idx, n.name);
				}
			});
			return r;
		},

		/** N: düz ondalık; B: TRUE/FALSE; S/D: olduğu gibi. */
		toText: toText,

		/**
		 * Değişken tipinin saklama biçimi (ZCL_DH_WF_VARS to_stored); boş değer (NULL) her tipe yazılır.
		 * @throws {Error} 192
		 */
		store: function (sName, sType, oVal) {
			var sAll = toText(oVal), s = sAll.trim(), r = "";
			if (sType === "S" || !sType) {
				return sAll;
			}
			if (!s) {
				return "";
			}
			if (sType === "N") {
				r = oVal.kind === "N" ? s : oVal.kind === "S" && NUM_RE.test(s) ? plain(Number(s)) : "";
			} else if (sType === "B") {
				r = oVal.kind === "B" || (oVal.kind === "S" && /^(TRUE|FALSE)$/i.test(s)) ? s.toUpperCase() : "";
			} else if (sType === "D") {
				r = (oVal.kind === "D" || oVal.kind === "S") && date(s) ? s : "";
			}
			if (!r) {
				throw ExprError("192", [sName, s]);
			}
			return r;
		},

		/** Değişken adı kuralı: ^[A-Z][A-Z0-9_]{0,29}$, ayrılmış adlar hariç. */
		isVarName: function (s) {
			return /^[A-Z][A-Z0-9_]{0,29}$/.test(s) && RESERVED.indexOf(s) < 0;
		}
	};
	return Expr;
});
