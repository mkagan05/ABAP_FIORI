sap.ui.define([], function () {
	"use strict";

	function ms(v) {
		return v instanceof Date ? v.getTime() : v ? new Date(v).getTime() : NaN;
	}

	/**
	 * Akış geçmişi zaman çizelgesi satırları (Görevlerim ve belge detayı ortak).
	 * oFmt = { text(sKey, aArgs), time(oDate), date(oDate) }; anahtarlar tk* (zdh.lib iletileri).
	 * @namespace zdh.lib.flowTimeline
	 */
	return {
		/**
		 * @param {object[]} aLog akış günlüğü (LogNo, Event, StepId, StepName, UserName, Detail, At)
		 * @param {object} [oGraph] {steps, edges}; yoksa gelecek adımlar listelenmez
		 * @param {string} [sCurrent] etkin adım
		 * @param {object} oFmt biçimlendirici
		 * @returns {object[]} {title, text, state: done|bad|current|todo}
		 */
		build: function (aLog, oGraph, sCurrent, oFmt) {
			var mStep = {};
			((oGraph && oGraph.steps) || []).forEach(function (s) { mStep[s.id] = s; });
			// Grafik yoksa (belge detayı) adım adı günlükten gelir (StepName).
			var mLogName = {};
			(aLog || []).forEach(function (l) {
				if (l.StepId && l.StepName) {
					mLogName[l.StepId] = l.StepName;
				}
			});
			var name = function (sId) { return mStep[sId] ? mStep[sId].name : mLogName[sId] || sId; };
			var aLogs = (aLog || []).slice().sort(function (a, b) { return a.LogNo - b.LogNo; });
			var aOut = [], sWaiting = "", sFinalWait = "";
			aLogs.forEach(function (l) {
				var oAt = new Date(ms(l.LoggedAt));
				switch (l.Event) {
					case "START":
						aOut.push({ title: name(l.StepId) || oFmt.text("tkStarted"), text: l.UserName + " · " + oFmt.date(oAt) + " " + oFmt.time(oAt), state: "done" });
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
					case "WAIT":
						// Nihai adım ZDH_FINAL_JOB'u bekler: açık görev yok, örnek sürüyor.
						sFinalWait = l.StepId;
						break;
					case "RESUME":
						sFinalWait = "";
						aOut.push({ title: name(l.StepId), text: oFmt.text("tkFinalDone"), state: "done" });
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
			if (!sCurrent && sFinalWait) {
				aOut.push({ title: name(sFinalWait), text: oFmt.text("tkFinalWait"), state: "current" });
				return aOut;
			}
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
		}
	};
});
