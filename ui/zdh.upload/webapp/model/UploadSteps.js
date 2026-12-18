sap.ui.define([], function () {
	"use strict";

	/**
	 * Belge yükle adım göstergesi (plan M7d Ruling 13): kullanıcının ilerlemesini izler, adımlar sırasız işaretlenir.
	 * Dosya: dosya seçilince; Belge türü ve indeks: zorunlular doluysa; SAP bağlantısı: nesne anahtarı girildiyse ya da
	 * tür SAP nesnesizse; Akış ve erişim: hiç "tamam" olmaz (her zaman açık). Geçerli adım, tamamlanmamış ilk adımdır.
	 */
	return {
		/**
		 * @param {{files: number, requiredOk: boolean, needsSap: boolean, objKey: string}} o form durumu
		 * @returns {{key: string, done: boolean, current: boolean}[]} file, index, sap, flow
		 */
		state: function (o) {
			var aSteps = [
				{ key: "file", done: Number(o.files) > 0 },
				{ key: "index", done: !!o.requiredOk },
				{ key: "sap", done: !o.needsSap || !!String(o.objKey || "").trim() },
				{ key: "flow", done: false }
			];
			var bFound = false;
			aSteps.forEach(function (s) {
				s.current = !bFound && !s.done;
				bFound = bFound || s.current;
			});
			return aSteps;
		}
	};
});
