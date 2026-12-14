sap.ui.define([], function () {
	"use strict";

	// Yazar renkleri (prototip: Zeynep Koç, Murat Aydın, dış taraf); sonra döngü.
	var COLORS = ["#5D36FF", "#00A3A3", "#E9730C"];
	var STATE = { A: ["rvAccepted", "Success"], R: ["rvRejected", "Error"] };

	function esc(s) {
		return String(s === undefined || s === null ? "" : s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
			.replace(/"/g, "&quot;");
	}
	function split(sText) {
		var s = String(sText || ""), i = s.indexOf("\n");
		return i < 0 ? { title: "", body: s } : { title: s.slice(0, i), body: s.slice(i + 1) };
	}

	/**
	 * Belge inceleme ekranının saf yardımcıları (M4 Task 11).
	 * @namespace zdh.main.screens.review.ReviewModel
	 */
	var ReviewModel = {
		/**
		 * Adım çubuğu: grafikteki adımlar sırayla, başlangıç ve bitiş hariç; güncelden öncekiler tamam.
		 * @param {{steps:object[]}} oGraph akış grafiği
		 * @param {object[]} aLog akış günlüğü (güncel adım verilmezse son adım)
		 * @param {string} sCurrent güncel adım
		 * @returns {{label:string, state:string, no:number}[]} adımlar
		 */
		steps: function (oGraph, aLog, sCurrent) {
			if (!oGraph || !oGraph.steps) {
				return [];
			}
			var aSteps = oGraph.steps.filter(function (o) { return o.kind !== "start" && o.kind !== "end"; });
			var aIds = aSteps.map(function (o) { return o.id; });
			var sCur = sCurrent;
			if (!sCur) {
				(aLog || []).forEach(function (o) {
					if (aIds.indexOf(o.StepId) >= 0) {
						sCur = o.StepId;
					}
				});
			}
			var iCur = aIds.indexOf(sCur);
			return aSteps.map(function (o, i) {
				return { label: o.name, state: iCur < 0 || i > iCur ? "todo" : i === iCur ? "current" : "done", no: i + 1 };
			});
		},

		/**
		 * @param {object[]} aRows DocChange satırları (State: "" bekliyor, "A" kabul, "R" ret — ekranda kararlaştırılan)
		 * @param {function} fnText metin
		 * @param {function} fnDate tarih biçimi
		 * @returns {object[]} liste satırları
		 */
		changes: function (aRows, fnText, fnDate) {
			var aAuthors = [];
			return (aRows || []).map(function (o) {
				if (aAuthors.indexOf(o.Author) < 0) {
					aAuthors.push(o.Author);
				}
				var iColor = aAuthors.indexOf(o.Author) % COLORS.length;
				var aState = STATE[o.State] || ["", "None"];
				return {
					id: o.ChangeId, kind: o.Kind === "D" ? "del" : "ins", kindText: fnText(o.Kind === "D" ? "rvDel" : "rvIns"),
					author: o.Author, color: COLORS[iColor], colorIdx: iColor, text: o.Text, meta: o.ChangedAt ? fnDate(o.ChangedAt) : "",
					para: o.Para, pending: !o.State, stateText: aState[0] ? fnText(aState[0]) : "", state: aState[1]
				};
			});
		},

		/** @returns {number} bekleyen değişiklik sayısı */
		pending: function (aChanges) {
			return (aChanges || []).filter(function (o) { return o.pending; }).length;
		},

		/**
		 * Sürüm kartı: ilk sürüm Taslak, açık düzenleyicideki güncel sürüm Düzenleniyor, kilitli ana sürüm Nihai;
		 * nihai yoksa “Nihai (bekleniyor)” satırı eklenir.
		 * @returns {object[]} satırlar
		 */
		versions: function (aRows, bEditing, fnText, fnDate) {
			var aSorted = (aRows || []).slice().sort(function (a, b) { return a.VerNo - b.VerNo; });
			var bFinal = false, iMajor = 0;
			var aOut = aSorted.map(function (o, i) {
				var sLabel = o.VerLabel || "v" + o.VerNo;
				var m = /^v(\d+)\./.exec(sLabel);
				if (m) {
					iMajor = Math.max(iMajor, Number(m[1]));
				}
				var aState;
				if (o.IsLocked && !o.IsInterim) {
					bFinal = true;
					aState = ["rvVerFinal", "Success"];
				} else if (i === 0) {
					aState = ["rvVerDraft", "None"];
				} else if (o.IsCurrent && bEditing) {
					aState = ["rvVerEditing", "Warning"];
				} else {
					aState = ["rvVerInterim", "Information"];
				}
				return { verNo: o.VerNo, label: sLabel, author: o.UploadedByName || o.UploadedBy || "", note: o.Note || "",
					at: o.UploadedAt ? fnDate(o.UploadedAt) : "", stateText: fnText(aState[0]), state: aState[1] };
			});
			if (!bFinal) {
				aOut.push({ verNo: 0, label: "v" + (iMajor + 1) + ".0", author: "—", note: fnText("rvVerFinalNote"), at: "—",
					stateText: fnText("rvVerFinalPending"), state: "None" });
			}
			return aOut;
		},

		/**
		 * Sözleşme metni: bekleyen ekleme yazar renginde altı çizili, silme (kabul görünümünde yoktur) ardından gelen
		 * eklemenin önüne ya da paragrafın sonuna üstü çizili eklenir. bShow kapalıyken düz metin.
		 * @param {{ParaNo:number, Text:string}[]} aParas DocText satırları
		 * @param {object[]} aChanges changes() çıktısı
		 * @param {boolean} bShow değişiklikleri göster
		 * @returns {{para:number, title:string, html:string}[]} paragraflar
		 */
		docHtml: function (aParas, aChanges, bShow) {
			return (aParas || []).slice().sort(function (a, b) { return a.ParaNo - b.ParaNo; }).map(function (oPara) {
				var o = split(oPara.Text);
				if (!bShow) {
					return { para: oPara.ParaNo, title: o.title, html: esc(o.body) };
				}
				var aMine = (aChanges || []).filter(function (c) { return c.pending && c.para === oPara.ParaNo; });
				var aRanges = [], aDels = [], aTail = [], iFrom = 0;
				aMine.forEach(function (c) {
					if (c.kind === "del") {
						aDels.push(c);
						return;
					}
					var iAt = o.body.indexOf(c.text, iFrom);
					if (iAt < 0) {
						iAt = o.body.indexOf(c.text);
					}
					if (iAt < 0 || !c.text) {
						return;
					}
					aRanges.push({ start: iAt, end: iAt + c.text.length, change: c, dels: aDels });
					aDels = [];
					iFrom = iAt + c.text.length;
				});
				aTail = aDels;
				aRanges.sort(function (a, b) { return a.start - b.start; });
				var sHtml = "", iPos = 0;
				var del = function (c) { return "<span class=\"zdhRvDel\">" + esc(c.text) + "</span>"; };
				aRanges.forEach(function (r) {
					if (r.start < iPos) {
						return;
					}
					sHtml += esc(o.body.slice(iPos, r.start)) + r.dels.map(del).join("") +
						"<span class=\"zdhRvIns zdhRvA" + r.change.colorIdx + "\">" + esc(o.body.slice(r.start, r.end)) + "</span>";
					iPos = r.end;
				});
				sHtml += esc(o.body.slice(iPos)) + aTail.map(del).join("");
				return { para: oPara.ParaNo, title: o.title, html: sHtml };
			});
		},

		/** @returns {string} textDiff.words parçalarından HTML */
		diffHtml: function (aParts) {
			return (aParts || []).map(function (p) {
				return p.t === "=" ? esc(p.s) : "<span class=\"" + (p.t === "+" ? "zdhDiffIns" : "zdhDiffDel") + "\">" + esc(p.s) + "</span>";
			}).join(" ");
		},

		/** @returns {string[]} nihai sürüm kuralları (prototipteki beş madde) */
		finalRules: function (fnText) {
			return [1, 2, 3, 4, 5].map(function (i) { return fnText("rvRule" + i); });
		},

		/**
		 * Sunucu DocText'te tek sürümün paragraflarını döndürür: karşılaştırmadan önce okunacak sürümler.
		 * @param {Object<string, object[]>} mTexts sürüm no → okunmuş paragraflar
		 * @param {string[]} aKeys karşılaştırılacak sürüm numaraları (metin)
		 * @returns {int[]} henüz okunmamış sürümler, yinelenmeden
		 */
		missingTexts: function (mTexts, aKeys) {
			var aOut = [];
			(aKeys || []).forEach(function (sKey) {
				var iVer = Number(sKey);
				if (sKey !== "" && iVer > 0 && !(mTexts || {})[iVer] && aOut.indexOf(iVer) < 0) {
					aOut.push(iVer);
				}
			});
			return aOut;
		},

		/** Paragraf metni (başlık + gövde) karşılaştırma için tek satır. */
		plain: function (sText) {
			return String(sText || "").replace(/\s+/g, " ").trim();
		}
	};
	return ReviewModel;
});
