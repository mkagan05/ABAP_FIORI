sap.ui.define([
	"./SysBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"zdh/lib/chartOptions",
	"zdh/lib/echartsTheme",
	"./SysModel"
], function (SysBase, JSONModel, MessageToast, chartOptions, echartsTheme, SysModel) {
	"use strict";

	var FILTER_CODES = ["V", "D", "U", "E", "F", "P", "!", "R"];
	var CHANNELS = ["F", "G", "A", "B"];
	var MAX_ROWS = 5000, ACCESS_ROWS = 200;

	/**
	 * Denetim günlüğü (prototip "audit"): seçilen günün olayları (AuditEvent = ZDH_AUDIT ∪ erişim günlüğü ∪ akış
	 * kararları), kişi / işlem / kanal / belge süzgeci, saat bazında grafik, Excel. İkinci sekme ham erişim günlüğü
	 * (AccessLog, son kayıtlar). Kayıtlar salt okunur.
	 */
	return SysBase.extend("zdh.main.screens.system.Audit", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, accessBusy: false, tab: "events", rows: [], access: [], users: [],
				codes: [], channels: [], chart: null, chartHint: "",
				filter: { user: "", code: "", channel: "", day: SysModel.ymd(new Date()), doc: "" } });
			this.getView().setModel(this._oState, "sys");
			this._aDay = [];
			this._mUser = {};
			this._route("audit", this._onRoute);
		},

		_onRoute: function (oEvent) {
			var q = oEvent.getParameter("arguments")["?query"] || {};
			var f = this._oState.getProperty("/filter");
			this._oState.setProperty("/filter", {
				user: q.user ? String(q.user).toUpperCase() : f.user, code: f.code, channel: f.channel,
				day: /^\d{4}-\d{2}-\d{2}$/.test(q.day || "") ? q.day : f.day, doc: q.doc !== undefined ? String(q.doc) : f.doc
			});
			this._options();
			return Promise.all([this._loadUsers(), this._loadDay()]).then(this._apply.bind(this)).then(function () {
				return this._oState.getProperty("/tab") === "access" ? this._loadAccess() : undefined;
			}.bind(this));
		},

		_options: function () {
			var that = this, sAll = this._text("sysAll");
			this._oState.setProperty("/codes", [{ key: "", text: sAll }].concat(FILTER_CODES.map(function (c) {
				return { key: c, text: that._text("adCode_" + c) };
			})));
			this._oState.setProperty("/channels", [{ key: "", text: sAll }].concat(CHANNELS.map(function (c) {
				return { key: c, text: that._text("adChannel_" + c) };
			})));
		},

		_loadUsers: function () {
			var that = this;
			if (this._pUsers) { return this._pUsers; }
			this._pUsers = this._all("User?$select=Uname,Name&$top=5000&$filter=" + encodeURIComponent("IsActiveEntity eq true"))
				.catch(function () { return []; }).then(function (a) {
					a.forEach(function (u) { that._mUser[u.Uname] = u.Name || u.Uname; });
					that._oState.setProperty("/users", [{ key: "", text: that._text("sysAll") }].concat(a.map(function (u) {
						return { key: u.Uname, text: u.Name || u.Uname };
					}).sort(function (x, y) { return x.text.localeCompare(y.text); })));
				});
			return this._pUsers;
		},

		/** Seçilen günün (yerel saat) olayları, en yeni önce. */
		_loadDay: function () {
			var that = this, sDay = this._oState.getProperty("/filter/day") || SysModel.ymd(new Date());
			var a = sDay.split("-"), dFrom = new Date(Number(a[0]), Number(a[1]) - 1, Number(a[2]));
			var dTo = new Date(dFrom.getFullYear(), dFrom.getMonth(), dFrom.getDate() + 1);
			this._oState.setProperty("/busy", true);
			return this._all("AuditEvent?$orderby=" + encodeURIComponent("Ts desc") + "&$top=" + MAX_ROWS + "&$filter=" +
				encodeURIComponent("Ts ge " + dFrom.toISOString() + " and Ts lt " + dTo.toISOString())).then(function (aRows) {
				that._aDay = aRows;
				that._oState.setProperty("/busy", false);
			}).catch(function (oError) {
				that._aDay = [];
				that._fail(oError);
			});
		},

		_userName: function (sUname) {
			return this._mUser[sUname] || sUname || "";
		},
		_channel: function (s) {
			var sKey = "adChannel_" + s, sText = this._text(sKey);
			return s && sText !== sKey ? sText : (s || "—");
		},

		/** İstemci süzgeci: kişi ve işlem ve kanal eşit; belge no hedefte (büyük/küçük harf duyarsız) geçer. */
		_apply: function () {
			var that = this, f = this._oState.getProperty("/filter"), sDoc = String(f.doc || "").trim().toLowerCase();
			var aRows = this._aDay.filter(function (o) {
				return (!f.user || o.Uname === f.user) && (!f.code || o.Code === f.code) && (!f.channel || o.Channel === f.channel) &&
					(!sDoc || String(o.Target || "").toLowerCase().indexOf(sDoc) >= 0 ||
						String(o.ObjId || "").toLowerCase() === sDoc);
			});
			this._oState.setProperty("/rows", aRows.map(function (o) {
				var sKey = "adCode_" + o.Code, sText = that._text(sKey);
				return Object.assign({}, o, {
					time: that._time(o.Ts), user: that._userName(o.Uname),
					codeText: sText === sKey ? o.Action : (o.Code === "O" ? o.Action : sText),
					codeState: o.Code === "!" ? "Error" : "None", channel: that._channel(o.Channel), ip: o.Ip || "—"
				});
			}));
			this._chart(aRows, f.day);
		},

		_chart: function (aRows, sDay) {
			var that = this, o = SysModel.hourly(aRows, sDay);
			var aSeries = SysModel.CODES.filter(function (c) {
				return o.series[c].some(function (n) { return n > 0; });
			}).map(function (c) {
				return { name: that._text("adCode_" + c), data: o.series[c], color: c === "!" ? echartsTheme.colors.bad : undefined };
			});
			this._oState.setProperty("/chart", chartOptions.stackedBar(o.hours, aSeries));
			this._oState.setProperty("/chartHint", this._text("adChartHint", [this._date(sDay)]));
		},

		onFilter: function () {
			this._apply();
			if (this._oState.getProperty("/tab") === "access") { this._loadAccess(); }
		},

		onDate: function () {
			return this._loadDay().then(this._apply.bind(this));
		},

		onTab: function (oEvent) {
			if (oEvent.getParameter("key") === "access") {
				return this._loadAccess();
			}
			return undefined;
		},

		/** Ham erişim günlüğü: son kayıtlar (kişi süzgeciyle), belge başlıklarıyla. */
		_loadAccess: function () {
			var that = this, sUser = this._oState.getProperty("/filter/user");
			var sFilter = sUser ? "&$filter=" + encodeURIComponent("Uname eq '" + sUser.replace(/'/g, "''") + "'") : "";
			this._oState.setProperty("/accessBusy", true);
			return this._all("AccessLog?$orderby=" + encodeURIComponent("Ts desc") + "&$top=" + ACCESS_ROWS + sFilter)
				.then(function (aRows) {
					var aIds = aRows.map(function (o) { return o.DocId; }).filter(function (s, i, a) { return s && a.indexOf(s) === i; });
					var pTitles = aIds.length ? that._all("Document?$select=DocId,Title&$top=" + aIds.length + "&$filter=" +
						encodeURIComponent(aIds.slice(0, 50).map(function (s) { return "DocId eq " + s; }).join(" or ")))
						.catch(function () { return []; }) : Promise.resolve([]);
					return pTitles.then(function (aDocs) {
						var mTitle = {};
						aDocs.forEach(function (d) { mTitle[d.DocId] = d.Title; });
						that._oState.setProperty("/access", aRows.map(function (o) {
							return Object.assign({}, o, {
								time: that._dateTime(o.Ts), user: that._userName(o.Uname), doc: mTitle[o.DocId] || o.DocId || "",
								action: o.Action, channel: that._channel(o.Channel), ip: o.Ip || "—"
							});
						}));
						that._oState.setProperty("/accessBusy", false);
					});
				}).catch(function (oError) {
					that._oState.setProperty("/accessBusy", false);
					that._fail(oError);
				});
		},

		onExcel: function () {
			var that = this, bAccess = this._oState.getProperty("/tab") === "access";
			var aCols = bAccess ? [["time", "intColTime"], ["user", "adPerson"], ["doc", "adColDoc"], ["VerNo", "adColVer"],
				["action", "adCode"], ["channel", "adChannel"], ["ip", "adColIp"]] :
				[["time", "intColTime"], ["user", "adPerson"], ["codeText", "adCode"], ["Target", "adColTarget"],
					["channel", "adChannel"], ["ip", "adColIp"]];
			var aRows = this._oState.getProperty(bAccess ? "/access" : "/rows");
			sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
				var oSheet = new Spreadsheet({
					workbook: { columns: aCols.map(function (c) { return { label: that._text(c[1]), property: c[0] }; }) },
					dataSource: aRows,
					fileName: (bAccess ? "AccessLog_" : "Audit_") + that._oState.getProperty("/filter/day") + ".xlsx",
					worker: false
				});
				oSheet.build().then(function () {
					MessageToast.show(that._text("adExcelDone"));
				}).finally(function () {
					oSheet.destroy();
				});
			});
		}
	});
});
