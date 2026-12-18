sap.ui.define([], function () {
	"use strict";

	/** Fonksiyon parametre türleri (ZC_DH_WfFuncParam Kind): FM I/E/C/T, sınıf I/O. */
	var IN_KINDS = ["I", "C", "T"];
	var OUT_KINDS = ["E", "C", "T", "O"];

	function fields(oParam) {
		try {
			var a = JSON.parse(oParam && oParam.Fields || "[]");
			return Array.isArray(a) ? a : [];
		} catch (e) {
			return [];
		}
	}

	/**
	 * SAP/kod adımı ve atama panelinin ekran biçimi (ZUI_DH_WF WfFuncParam satırlarından); kayıt biçimine
	 * FlowGraph.applyPanel döner. Eşleme satırları ekranda fields (yapı/tablo alanları, ComboBox) taşır.
	 * @namespace zdh.main.screens.designer.SysPanel
	 */
	var SysPanel = {
		/**
		 * Parametre listeleri: girdi (FM IMPORTING/CHANGING/TABLES, sınıf I), çıktı (FM EXPORTING/CHANGING/TABLES,
		 * sınıf O); her birinde key, text (ad · tür · tip), fields.
		 */
		params: function (aRows) {
			var map = function (a) {
				return a.map(function (r) {
					return { key: r.Param, text: r.Param + " · " + r.Kind + (r.Type ? " · " + r.Type : "") + (r.Optional ? "" : " *"),
						kind: r.Kind, optional: !!r.Optional, fields: fields(r).map(function (f) { return { key: f }; }) };
				});
			};
			return {
				"in": map((aRows || []).filter(function (r) { return IN_KINDS.indexOf(r.Kind) >= 0; })),
				out: map((aRows || []).filter(function (r) { return OUT_KINDS.indexOf(r.Kind) >= 0; }))
			};
		},

		/** Satırın parametresinin alanları (yapı ya da tablo). */
		fieldsOf: function (aParams, sParam) {
			var o = (aParams || []).filter(function (p) { return p.key === sParam; })[0];
			return o ? o.fields.slice() : [];
		},

		/** Eşlenmemiş zorunlu girdiler (doğrulayıcı 186: Kind I ve Optional değil). */
		missing: function (aRows, aIn) {
			var aMapped = (aIn || []).map(function (m) { return String(m.param || "").toUpperCase(); });
			return (aRows || []).filter(function (r) {
				return r.Kind === "I" && !r.Optional && aMapped.indexOf(r.Param) < 0;
			}).map(function (r) { return r.Param; });
		},

		/** Kayıtlı ayarların panel biçimi: atama satırları {text}, eşleme satırları alan listesiyle. */
		toPanel: function (sKind, oSet, oParams) {
			var o = JSON.parse(JSON.stringify(oSet || {}));
			if (sKind === "assign") {
				o.lines = (o.lines || []).map(function (s) { return { text: String(s) }; });
			}
			if (sKind === "sap" || sKind === "code") {
				var p = oParams || { "in": [], out: [] };
				o["in"] = (o["in"] || []).map(function (m) {
					return { param: m.param || "", field: m.field || "", row: m.row || 0, expr: m.expr || "",
						fields: SysPanel.fieldsOf(p["in"], m.param) };
				});
				o.out = (o.out || []).map(function (m) {
					return { param: m.param || "", field: m.field || "", row: m.row || 0, "var": m["var"] || "", count: !!m.count,
						fields: SysPanel.fieldsOf(p.out, m.param) };
				});
			}
			return o;
		},

		/** Parametre listesi gelince satırların alan listeleri yenilenir. */
		refreshFields: function (oSet, oParams) {
			(oSet["in"] || []).forEach(function (m) { m.fields = SysPanel.fieldsOf(oParams["in"], m.param); });
			(oSet.out || []).forEach(function (m) { m.fields = SysPanel.fieldsOf(oParams.out, m.param); });
		}
	};
	return SysPanel;
});
