sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/format/DateFormat"
], function (NumberFormat, DateFormat) {
	"use strict";

	// Ek A durum renkleri; X = süresi geçti (StatusShown).
	var STATE = { H: "info", W: "warn", A: "good", C: "neutral", X: "bad", P: "warn", S: "good", D: "neutral" };
	var DATE = DateFormat.getDateInstance({ style: "medium" });
	// Sunucu: mükerrer içerik için gerekçe gerekli (ZCX_DH 033).
	var DUP_REASON = "ZDH/033";

	function int(n) {
		var v = Number(n);
		return NumberFormat.getIntegerInstance({ groupingEnabled: true }).format(isNaN(v) ? 0 : v);
	}
	function date(s) {
		return s ? DATE.format(new Date(String(s).slice(0, 10) + "T00:00:00"), false) : "";
	}
	function last(aLog, sEvent) {
		var a = (aLog || []).filter(function (l) { return l.Event === sEvent; });
		return a.length ? a[a.length - 1] : null;
	}
	function step(sTitle, sSub, bDone, bCurrent) {
		return { title: sTitle, sub: sSub || "", state: bDone ? "done" : (bCurrent ? "current" : "todo") };
	}

	/**
	 * Gelen-giden evrak ekranının saf hesapları (prototip "evrak", plan M5 Ruling 12). fnText(sKey, aArgs) i18n metni verir.
	 * @namespace zdh.main.screens.registry.RegistryModel
	 */
	var RegistryModel = {
		/** Liste okuması: en yeni kayıtlar önce; 1000 satırdan sonrası kesilir (kararlar M5). */
		LIST_PATH: "Registry?$orderby=CreatedAt%20desc&$top=1000",

		/**
		 * Evraka eklenen dosyanın ZEV_IN/ZEV_OUT belgesi: createWithFile eyleminin düz gövdesi.
		 * conf_level NUMC(1) olduğundan OData'da Edm.String'dir: sayı gönderilirse Gateway 400 döner.
		 * @param {object} oForm evrak formu (Dir, Party, ExtNo, Subject, Rtype, RefNo, OrgId, ConfLevel)
		 * @param {{name: string, type: string}} oFile dosya
		 * @param {string} sContent base64 içerik
		 * @param {string} [sReason] mükerrer gerekçesi
		 * @returns {object} createWithFile eylem gövdesi (ZA_DH_NewDoc; derin oluşturma yok)
		 */
		docPayload: function (oForm, oFile, sContent, sReason) {
			var bIn = oForm.Dir !== "O";
			var aIndex = (bIn ? [["SENDER", oForm.Party], ["EXTNO", oForm.ExtNo], ["SUBJ", oForm.Subject], ["RTYPE", oForm.Rtype]]
				: [["RCPT", oForm.Party], ["SUBJ", oForm.Subject], ["REFNO", oForm.RefNo]]).filter(function (a) {
				return a[1];
			}).map(function (a) { return { field: a[0], value: a[1] }; });
			var oBody = {
				Doctype: bIn ? "ZEV_IN" : "ZEV_OUT",
				Title: oForm.Subject || oFile.name,
				ConfLevel: String(Number(oForm.ConfLevel) || 0),
				// Gateway V4 (7.57) eylem parametrelerinin hepsini zorunlu sayar: boş Status sunucuda A olur.
				Status: "",
				FileName: oFile.name,
				Mime: oFile.type || "application/octet-stream",
				Content: sContent,
				DupReason: sReason || "",
				IndexJson: JSON.stringify(aIndex),
				BoType: "",
				BoKey: ""
			};
			// Boş GUID gönderilmez (Gateway 400 verir); birim boşsa sunucu varsayılanı.
			if (oForm.OrgId) { oBody.OrgId = oForm.OrgId; }
			return oBody;
		},

		/**
		 * Belgeyi yükler; sunucu mükerrer gerekçesi isterse (ZDH/033) kullanıcıya sorar ve gerekçeyle bir kez daha dener.
		 * Vazgeçilirse sunucunun ilk hatası kalır.
		 * @param {function(string): Promise<object>} fnPost gerekçeyle yükleme
		 * @param {function(): Promise<string|null>} fnAsk gerekçe sorusu (vazgeçilirse null)
		 * @returns {Promise<object>} oluşturulan belge
		 */
		postWithReason: function (fnPost, fnAsk) {
			return fnPost("").catch(function (oError) {
				if (!oError || oError.code !== DUP_REASON) { throw oError; }
				return fnAsk().then(function (sReason) {
					if (!sReason) { throw oError; }
					return fnPost(sReason);
				});
			});
		},

		/** Bildirimden açılan kayıt listede yoksa (1000 sınırı) sona eklenir. @returns {object[]} */
		withEntry: function (aRegs, oReg) {
			if (!oReg || aRegs.some(function (r) { return r.RegId === oReg.RegId; })) {
				return aRegs;
			}
			return aRegs.concat([oReg]);
		},

		/** @returns {string} good|warn|bad|info|neutral */
		statusState: function (sStatusShown) {
			return STATE[sStatusShown] || "neutral";
		},

		/**
		 * Tablo satırları. Sekme in/out/all; taslaklar (tarihsiz) üstte, sonra kayıt tarihi ve numara azalan.
		 * @returns {object[]} satırlar
		 */
		rows: function (aRegs, sTab, fnText) {
			var sDir = sTab === "out" ? "O" : (sTab === "in" ? "I" : "");
			return (aRegs || []).filter(function (r) {
				return !sDir || r.Dir === sDir;
			}).sort(function (a, b) {
				var sA = a.RegDate || "9999", sB = b.RegDate || "9999";
				if (sA !== sB) { return sA < sB ? 1 : -1; }
				return (a.RegNo || "") < (b.RegNo || "") ? 1 : ((a.RegNo || "") > (b.RegNo || "") ? -1 : 0);
			}).map(function (r) {
				var iConf = Number(r.ConfLevel) || 0;
				return {
					id: r.RegId,
					dir: r.Dir,
					no: r.RegNo || fnText("rgDraftNo"),
					date: date(r.RegDate),
					party: r.Party || "",
					subj: r.Subject || "",
					typeText: r.Rtype ? fnText("rgType" + r.Rtype) : "",
					chText: r.Channel ? fnText("rgCh" + r.Channel) : "",
					orgPath: r.OrgPath || "",
					due: r.DueDate ? date(r.DueDate) : "—",
					statusText: fnText("rgSt" + (r.StatusShown || r.Status)),
					state: RegistryModel.statusState(r.StatusShown || r.Status),
					conf: iConf,
					confPill: iConf >= 2 ? fnText("conf" + iConf) : ""
				};
			});
		},

		/**
		 * Havale ve cevap zaman çizelgesi: gelen için prototipin 5 adımı, giden için Taslak, Onay, Gönderildi.
		 * @param {function} fnDate tarih biçimleyici
		 * @returns {object[]} {title, sub, state: done|current|todo}
		 */
		timeline: function (oReg, aLog, fnText, fnDate) {
			var s = oReg.Status;
			if (oReg.Dir === "O") {
				return [
					step(fnText("rgTlDraft"), "", s !== "D", s === "D"),
					step(fnText("rgTlApproval"), "", s === "S", s === "P"),
					step(fnText("rgTlSent"), oReg.RegNo || "", s === "S", false)
				];
			}
			var oR = last(aLog, "R"), oH = last(aLog, "H"), oA = last(aLog, "A");
			var bReg = s !== "D", bDone = s === "A" || s === "C";
			return [
				step(fnText("rgTlRegistered"),
					oR ? [oR.UserName, oR.OrgPath, fnDate(oR.Ts)].filter(Boolean).join(" · ") : "", bReg, !bReg),
				step(fnText("rgTlRouted"),
					[oReg.OrgPath || (oH && oH.OrgPath), oReg.RespName || (oH && oH.RespName)].filter(Boolean).join(" · "), bReg, false),
				step(fnText("rgTlReplying"), fnText("rgTlDue", [oReg.DueDate ? fnDate(oReg.DueDate) : "—"]), bDone,
					s === "H" || s === "W"),
				step(fnText("rgTlAnswered"), oA ? oA.Note : "", bDone, false),
				step(fnText("rgTlClosed"), "", s === "C", false)
			];
		},

		/** Dört KPI (Ruling 12): bugün gelen, cevap bekleyen, süresi geçen, bu ay giden. */
		kpis: function (oKpi, fnText) {
			var o = oKpi || {}, b = !!oKpi;
			return [
				{ key: "TODAY", label: fnText("rgKpiToday"), value: b ? int(o.TodayIn) : "",
					note: b ? fnText("rgKpiYesterday", [int(o.YesterdayIn)]) : "", state: "neutral" },
				{ key: "WAITING", label: fnText("rgKpiWaiting"), value: b ? int(o.Waiting) : "",
					note: b ? fnText("rgKpiDueWeek", [int(o.DueThisWeek)]) : "", state: "warn" },
				{ key: "OVERDUE", label: fnText("rgKpiOverdue"), value: b ? int(o.Overdue) : "",
					note: b ? fnText("rgKpiOldest", [int(o.OldestOverdueDays)]) : "", state: "bad" },
				{ key: "MONTHOUT", label: fnText("rgKpiMonthOut"), value: b ? int(o.MonthOut) : "",
					note: b ? fnText("rgKpiPending", [int(o.PendingOut)]) : "", state: "neutral" }
			];
		},

		/** Cevap süresi seçenekleri (ZDH_REG_DUE_RULE). */
		dueOptions: function (fnText) {
			return ["", "W3", "W10", "D30"].map(function (k) {
				return { key: k, text: fnText("rgDue" + (k || "None")) };
			});
		},

		/** Form başlangıcı; gelen: Resmî yazı, Kargo, 10 iş günü, Kuruma özel (conf1). */
		formDefaults: function (sDir, oToday) {
			var bIn = sDir !== "O";
			var sYear = String((oToday || new Date()).getFullYear());
			return {
				Dir: bIn ? "I" : "O",
				Party: "",
				ExtNo: "",
				Subject: "",
				Rtype: bIn ? "RY" : "",
				Channel: bIn ? "K" : "",
				OrgId: "",
				Resp: "",
				ConfLevel: "1",
				DueRule: bIn ? "W10" : "",
				RefId: null,
				RefNo: "",
				previewNo: (bIn ? "GLN-" : "GDN-") + sYear + "-……",
				printLabel: bIn
			};
		}
	};
	return RegistryModel;
});
