sap.ui.define([], function () {
	"use strict";

	var MIN = 60000, HOUR = 3600000, DAY = 86400000;
	var USER_KINDS = ["task", "parallel", "review"];

	function ms(v) {
		return v instanceof Date ? v.getTime() : v ? new Date(v).getTime() : NaN;
	}
	function dayStart(t) {
		var o = new Date(t);
		return new Date(o.getFullYear(), o.getMonth(), o.getDate()).getTime();
	}

	/**
	 * Görevlerim ekranının saf hesapları (prototip "tasks"). Biçimlendirme dışarıdan verilir:
	 * oFmt = { text(sKey, aArgs), time(oDate), date(oDate) }.
	 * @namespace zdh.main.screens.tasks.TaskModel
	 */
	var TaskModel = {
		/**
		 * SLA durumu (M2 Ruling 8): son tarih geçti → L; geçen süre %75 ya da fazlası → R; değilse O.
		 * @param {Date|string} vOpened açılış
		 * @param {Date|string} vDue son tarih (boşsa O)
		 * @param {Date} oNow şimdi
		 * @returns {string} O | R | L
		 */
		slaState: function (vOpened, vDue, oNow) {
			var iOpen = ms(vOpened), iDue = ms(vDue), iNow = ms(oNow);
			if (isNaN(iDue)) {
				return "O";
			}
			if (iDue < iNow) {
				return "L";
			}
			return iNow - iOpen >= 0.75 * (iDue - iOpen) ? "R" : "O";
		},

		/** "Bugün 17:00", "Yarın", tarih ya da "Gecikti"; son tarih yoksa boş. */
		dueText: function (vDue, oNow, oFmt) {
			var iDue = ms(vDue), iNow = ms(oNow);
			if (isNaN(iDue)) {
				return "";
			}
			if (iDue < iNow) {
				return oFmt.text("tkOverdue");
			}
			var iDays = Math.round((dayStart(iDue) - dayStart(iNow)) / DAY);
			if (iDays === 0) {
				return oFmt.text("tkDueToday", [oFmt.time(new Date(iDue))]);
			}
			return iDays === 1 ? oFmt.text("tkDueTomorrow") : oFmt.date(new Date(iDue));
		},

		/** Reddet (R) ve İade et (B) açıklama ister (spec Ek A). */
		needsNote: function (sDecision) {
			return sDecision === "R" || sDecision === "B";
		},

		/** Bekleme: "30 dk", "2 sa", "1 gün" (en az 1 dk). */
		ageText: function (vOpened, oNow, oFmt) {
			var iAge = Math.max(0, ms(oNow) - ms(vOpened));
			if (iAge < HOUR) {
				return oFmt.text("tkAgeMin", [Math.max(1, Math.floor(iAge / MIN))]);
			}
			if (iAge < DAY) {
				return oFmt.text("tkAgeHour", [Math.floor(iAge / HOUR)]);
			}
			return oFmt.text("tkAgeDay", [Math.floor(iAge / DAY)]);
		},

		/** Sol liste satırı: gecikmişse "Gecikti" (kırmızı), değilse öncelik (Yüksek turuncu). */
		listItem: function (oTask, oNow, oFmt) {
			var sSla = TaskModel.slaState(oTask.OpenedAt, oTask.DueAt, oNow);
			var bLate = sSla === "L";
			return {
				id: oTask.TaskId,
				title: oTask.StepName,
				doc: oTask.DocTitle,
				sla: sSla,
				pill: bLate ? oFmt.text("tkOverdue") : oFmt.text("tkPrio" + (oTask.Prio === "H" ? "H" : "N")),
				pillState: bLate ? "Error" : oTask.Prio === "H" ? "Warning" : "None",
				due: oTask.DueAt ? TaskModel.dueText(oTask.DueAt, oNow, oFmt) : "",
				age: TaskModel.ageText(oTask.OpenedAt, oNow, oFmt)
			};
		},

		/**
		 * Akış geçmişi: günlükteki olaylar (done; red/ret bad), bekleyen adım (current), grafikte
		 * kalan adımlar iade olmayan ilk kenar izlenerek (todo).
		 * @param {object[]} aLog WfLog satırları (LogNo, Event, StepId, UserName, Detail, At)
		 * @param {object} [oGraph] { steps:[{id,kind,name,sub}], edges:[{src,tgt,ret}] }
		 * @param {string} sCurrent bekleyen adım; boşsa örnek bitmiş
		 * @param {object} oFmt biçimlendirme
		 * @returns {object[]} { title, text, state }
		 */
		timeline: function (aLog, oGraph, sCurrent, oFmt) {
			var mStep = {};
			((oGraph && oGraph.steps) || []).forEach(function (s) { mStep[s.id] = s; });
			var name = function (sId) { return mStep[sId] ? mStep[sId].name : sId; };
			var aLogs = (aLog || []).slice().sort(function (a, b) { return a.LogNo - b.LogNo; });
			var aOut = [], sWaiting = "";
			aLogs.forEach(function (l) {
				var oAt = new Date(ms(l.At));
				switch (l.Event) {
					case "START":
						aOut.push({ title: name(l.StepId), text: l.UserName + " · " + oFmt.date(oAt) + " " + oFmt.time(oAt), state: "done" });
						break;
					case "DECIDE":
						// Arka uç ayrıntısı "<karar> <not>" (SLA otomatik onayında "A SLA").
						var sDetail = l.Detail || "", iSp = sDetail.indexOf(" ");
						var sDec = iSp < 0 ? sDetail : sDetail.slice(0, iSp), sNote = iSp < 0 ? "" : sDetail.slice(iSp + 1).trim();
						aOut.push({ title: name(l.StepId), text: l.UserName + " · " + oFmt.text("tkDec" + sDec) + (sNote ? " · " + sNote : ""),
							state: sDec === "R" ? "bad" : "done" });
						break;
					case "SKIP":
						aOut.push({ title: name(l.StepId), text: l.Detail ? oFmt.text("tkCond", [l.Detail]) : oFmt.text("tkSkipped"),
							state: "done" });
						break;
					case "FORWARD":
						// "<eski>><yeni>"
						aOut.push({ title: name(l.StepId), text: l.UserName + " · " + oFmt.text("tkForwardedTo", [String(l.Detail || "").split(">").pop()]),
							state: "done" });
						break;
					case "ESCALATE":
						// "<eylem> <yönetici>": n bildir, d yöneticiye devret, a otomatik onayla
						var aEsc = String(l.Detail || "").split(" ");
						aOut.push({ title: name(l.StepId), text: oFmt.text("tkEsc_" + (aEsc[0] || "n"), [aEsc[1] || ""]), state: "bad" });
						break;
					case "ERROR":
						aOut.push({ title: name(l.StepId), text: l.Detail || "", state: "bad" });
						break;
					case "END":
						aOut.push({ title: oFmt.text("tkEnded_" + (l.Detail || "C")), text: "", state: l.Detail === "C" ? "done" : "bad" });
						break;
					case "ASSIGN":
						if (l.StepId === sCurrent) {
							sWaiting = l.UserName;
						}
						break;
					default:
						break;
				}
			});
			if (!sCurrent) {
				return aOut;
			}
			aOut.push({ title: name(sCurrent), text: sWaiting ? oFmt.text("tkWaiting", [sWaiting]) : "", state: "current" });
			if (!oGraph) {
				return aOut;
			}
			var mSeen = {}, sId = sCurrent;
			mSeen[sId] = true;
			for (;;) {
				var oNext = (oGraph.edges || []).filter(function (e) { return e.src === sId && !e.ret; })[0];
				if (!oNext || mSeen[oNext.tgt]) {
					break;
				}
				sId = oNext.tgt;
				mSeen[sId] = true;
				aOut.push({ title: name(sId), text: mStep[sId] ? mStep[sId].sub || "" : "", state: "todo" });
			}
			return aOut;
		},

		/** Adım türü kullanıcı kararı ister mi (görev, paralel, inceleme). */
		isUserStep: function (sKind) {
			return USER_KINDS.indexOf(sKind) >= 0;
		}
	};
	return TaskModel;
});
