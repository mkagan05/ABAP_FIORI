sap.ui.define(["sap/ui/model/Filter", "sap/ui/model/FilterOperator"], function (Filter, FilterOperator) {
	"use strict";

	/** ZC_DH_WfTry Kind → bölüm anahtarı (i18n dsTrySec_*). S özet ve E hata satırları tabloya girmez. */
	var SECTIONS = { O: "O", R: "R", V: "V" };
	var STATE = { E: "Error", A: "Error", W: "Warning", S: "Success", I: "Information" };

	function str(v) {
		return v === undefined || v === null ? "" : String(v);
	}

	/**
	 * SAP/kod adımı deneme sonucu (ZUI_DH_WF WfTry satırları): süzgeç ve ekran biçimi. Değerler yalnız
	 * ekranda gösterilir, saklanmaz.
	 * @namespace zdh.main.screens.designer.TryResult
	 */
	var TryResult = {
		/** Değişken başlangıç değerleri JSON'u ({"AD":"değer"}); değişken yoksa "". */
		varsJson: function (aVars) {
			var m = {};
			(aVars || []).forEach(function (v) {
				var s = str(v.name).trim().toUpperCase();
				if (s) {
					m[s] = str(v.value);
				}
			});
			return Object.keys(m).length ? JSON.stringify(m) : "";
		},

		/** WfTry süzgeci: Flow, Ver, Step tek EQ; Vars doluysa. */
		filters: function (sFlow, iVer, sStep, sVars) {
			var a = [new Filter("Flow", FilterOperator.EQ, sFlow), new Filter("Ver", FilterOperator.EQ, iVer),
				new Filter("Step", FilterOperator.EQ, sStep)];
			if (sVars) {
				a.push(new Filter("Vars", FilterOperator.EQ, sVars));
			}
			return a;
		},

		/**
		 * Satırlar (Seq sırasıyla) → { ok, target, error, rows: [{kind, name, value, state}], varMap }.
		 * ok yalnız S satırı başarılıysa; E satırlarının metinleri error'da birleşir.
		 */
		group: function (aRows) {
			var o = { ok: false, target: "", error: "", rows: [], varMap: {} }, aErr = [];
			(aRows || []).slice().sort(function (a, b) { return a.Seq - b.Seq; }).forEach(function (r) {
				switch (r.Kind) {
					case "S":
						o.ok = r.MsgType === "S";
						o.target = str(r.Name);
						break;
					case "E":
						if (aErr.indexOf(str(r.Value)) < 0) {
							aErr.push(str(r.Value));
						}
						break;
					default:
						if (SECTIONS[r.Kind]) {
							o.rows.push({ kind: r.Kind, name: str(r.Name), value: str(r.Value),
								state: r.Kind === "R" ? STATE[r.MsgType] || "None" : "None" });
							if (r.Kind === "V") {
								o.varMap[str(r.Name)] = str(r.Value);
							}
						}
				}
			});
			o.error = aErr.join("\n");
			if (aErr.length) {
				o.ok = false;
			}
			return o;
		}
	};
	return TryResult;
});
