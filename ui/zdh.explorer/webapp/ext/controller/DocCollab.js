sap.ui.define([
	"sap/ui/model/Filter",
	"zdh/lib/flowTimeline"
], function (Filter, flowTimeline) {
	"use strict";

	// ZCL_DH_DOC_TRACK=>events türleri: anahtar, simge, durum.
	var TRACK = {
		UPLOAD: ["trUPLOAD", "sap-icon://upload", "done"],
		VERSION: ["trVERSION", "sap-icon://history", "done"],
		INDEX: ["trINDEX", "sap-icon://edit", "done"],
		CO: ["trCO", "sap-icon://locked", "done"],
		CI: ["trCI", "sap-icon://unlocked", "done"],
		FLOW: ["trFLOW", "sap-icon://process", "done"],
		DECIDE: ["trDECIDE_A", "sap-icon://approvals", "done"],
		MAIL: ["trMAIL", "sap-icon://email", "done"],
		LINK: ["trLINK", "sap-icon://chain-link", "done"],
		OPEN: ["trOPEN", "sap-icon://show", "done"],
		COMMENT: ["trCOMMENT", "sap-icon://comment", "done"]
	};

	function lower(s) {
		return String(s || "").toLocaleLowerCase();
	}

	function rows(oModel, sPath, aFilters, mParams) {
		return oModel.bindList(sPath, null, null, aFilters || [], mParams).requestContexts(0, 500).then(function (a) {
			return a.map(function (c) { return c.getObject(); });
		}, function () {
			// Okuma yetkisi yoksa (ör. klasör ağacı yalnız yöneticide) bölüm boş kalır.
			return [];
		});
	}

	/**
	 * Belge detayı işbirliği bölümlerinin saf hesapları ve veri yükleme.
	 * oFmt = { text(sKey, aArgs), dateTime(oDate) }.
	 * @namespace zdh.explorer.ext.controller.DocCollab
	 */
	var DocCollab = {
		/**
		 * Metin işlevi: anahtar sırayla kaynaklarda aranır (uygulama i18n, ortak i18n, kütüphane iletileri);
		 * son kaynak anahtarın kendisini döndürebilir.
		 * @param {object[]} aBundles ResourceBundle benzerleri (getText)
		 * @returns {function(string, any[]=): string} metin işlevi
		 */
		textFrom: function (aBundles) {
			return function (sKey, aArgs) {
				for (var i = 0; i < aBundles.length - 1; i++) {
					var s = aBundles[i].getText(sKey, aArgs, true);
					if (s !== undefined) {
						return s;
					}
				}
				return aBundles.length ? aBundles[aBundles.length - 1].getText(sKey, aArgs) : sKey;
			};
		},

		/**
		 * Kabinet yolu "Kök / … / Klasör". Klasör ağacı okunamıyorsa yalnız klasörün adı.
		 * @param {object[]} aFolders {FolderId, ParentId}
		 * @param {object} mNames FolderId → ad
		 * @param {string} sLeafId belgenin klasörü
		 * @returns {string} yol
		 */
		cabinetPath: function (aFolders, mNames, sLeafId) {
			var mParent = {};
			(aFolders || []).forEach(function (f) { mParent[f.FolderId] = f.ParentId; });
			var aPath = [], mSeen = {}, sId = sLeafId;
			while (sId && !mSeen[sId]) {
				mSeen[sId] = true;
				aPath.unshift(mNames[sId] || sId);
				sId = mParent[sId];
			}
			return aPath.join(" / ");
		},

		/**
		 * Yorumdaki @bahsetmeler: "@Ad Soyad" ya da "@KULLANICI" (büyük/küçük harf duyarsız), tekrarsız.
		 * @param {string} sText yorum
		 * @param {object[]} aUsers {Uname, Name}
		 * @returns {string} virgülle ayrılmış kullanıcı adları
		 */
		mentions: function (sText, aUsers) {
			var aOut = [];
			var sLow = lower(sText);
			// Uzun adlar önce: "@Ali Veli" "@Ali"den önce eşleşir.
			var aCand = [];
			(aUsers || []).forEach(function (u) {
				aCand.push({ key: lower(u.Name), uname: u.Uname });
				aCand.push({ key: lower(u.Uname), uname: u.Uname });
			});
			aCand.sort(function (a, b) { return b.key.length - a.key.length; });
			var i = sLow.indexOf("@");
			while (i >= 0) {
				// e-posta içindeki @ bahsetme değildir
				var bWordStart = i === 0 || /\s/.test(sLow.charAt(i - 1));
				if (bWordStart) {
					var sRest = sLow.slice(i + 1);
					var oHit = aCand.filter(function (c) {
						return c.key && sRest.indexOf(c.key) === 0 && !/[\wçğıöşüа-яё]/i.test(sRest.charAt(c.key.length));
					})[0];
					if (oHit && aOut.indexOf(oHit.uname) < 0) {
						aOut.push(oHit.uname);
					}
				}
				i = sLow.indexOf("@", i + 1);
			}
			return aOut.join(",");
		},

		/**
		 * Takip satırları (prototip “Takip”): eskiden yeniye; adsız açılış dış alıcıdır ("e-posta · n kez").
		 * @param {object[]} aEvents DocTrack satırları
		 * @param {object} oFmt biçimlendirici
		 * @returns {object[]} {title, text, time, icon, state}
		 */
		trackRows: function (aEvents, oFmt) {
			return (aEvents || []).slice().sort(function (a, b) {
				return Date.parse(a.EventAt) - Date.parse(b.EventAt) || a.EventNo - b.EventNo;
			}).map(function (e) {
				var aDef = TRACK[e.Kind] || ["tr" + e.Kind, "sap-icon://activity-items", "done"];
				var sTitle = aDef[0], sText, sState = aDef[2];
				if (e.Kind === "OPEN" && !e.Uname) {
					sTitle = "trOPENEXT";
					sText = e.Detail + " · " + oFmt.text("trTimes", [e.OpenCount || 1]);
				} else {
					var sDetail = e.Detail || "";
					if (e.Kind === "DECIDE") {
						// "<karar> · <adım>"
						var sDec = sDetail.charAt(0);
						sTitle = "trDECIDE_" + sDec;
						sState = sDec === "R" ? "bad" : "done";
						sDetail = sDetail.slice(1).replace(/^\s*·?\s*/, "");
					}
					sText = [e.UserName || e.Uname, sDetail].filter(Boolean).join(" · ");
				}
				return { title: oFmt.text(sTitle), text: sText, time: oFmt.dateTime(new Date(e.EventAt)), icon: aDef[1], state: sState };
			});
		},

		/**
		 * Bölümlerin verisini okur.
		 * @param {object} m {collab, main, wf: ODataModel; docId: string; fmt: biçimlendirici}
		 * @returns {Promise<object>} doc modeli içeriği
		 */
		load: function (m) {
			var fDoc = [new Filter("DocId", "EQ", m.docId)];
			var oCollab = m.collab;
			return Promise.all([
				rows(oCollab, "/Comment", fDoc, { $orderby: "CreatedAt" }),
				rows(oCollab, "/Tag", fDoc, { $orderby: "Tag" }),
				rows(oCollab, "/Favorite", fDoc),
				rows(oCollab, "/DocRelated", fDoc),
				rows(oCollab, "/DocTrack", fDoc),
				rows(oCollab, "/DocTrackSummary", fDoc),
				rows(oCollab, "/DocAccess", fDoc),
				rows(oCollab, "/DocAccessLog", fDoc, { $orderby: "Ts desc" }),
				m.main ? rows(m.main, "/DocFolder", fDoc) : Promise.resolve([]),
				m.wf ? rows(m.wf, "/FlowInstance", fDoc, { $orderby: "StartedAt desc" }) : Promise.resolve([])
			]).then(function (a) {
				var oDoc = {
					docId: m.docId,
					comments: a[0],
					tags: a[1],
					favorite: a[2].length > 0,
					related: a[3],
					track: DocCollab.trackRows(a[4], m.fmt),
					summary: a[5][0] || null,
					access: a[6],
					accessLog: a[7],
					cabinet: a[8][0] ? a[8][0].FolderText || "" : "",
					flow: [],
					flowName: ""
				};
				var aWait = [];
				if (a[8][0] && m.main) {
					// Klasör ağacı yalnız yöneticide okunur (ZC_DH_Folder DCL); okunamazsa klasör adı kalır.
					var sLeaf = a[8][0].FolderId;
					aWait.push(Promise.all([rows(m.main, "/Folder", null, { $select: "FolderId,ParentId" }),
						rows(m.main, "/FolderName")]).then(function (b) {
						var mNames = {};
						b[1].forEach(function (n) { mNames[n.FolderId] = n.Text; });
						mNames[sLeaf] = mNames[sLeaf] || oDoc.cabinet;
						oDoc.cabinet = DocCollab.cabinetPath(b[0], mNames, sLeaf);
					}));
				}
				var oInst = a[9][0];
				if (oInst && m.wf) {
					oDoc.flowName = oInst.FlowName;
					aWait.push(rows(m.wf, "/WfLog", [new Filter("InstId", "EQ", oInst.InstId)], { $orderby: "LogNo" }).then(function (aLog) {
						oDoc.flow = flowTimeline.build(aLog, null, oInst.Status === "R" ? oInst.StepId : "", m.fmt);
					}));
				}
				return Promise.all(aWait).then(function () {
					return oDoc;
				});
			});
		}
	};
	return DocCollab;
});
