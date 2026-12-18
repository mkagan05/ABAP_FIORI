sap.ui.define([], function () {
	"use strict";

	/**
	 * Sistem ekranları (Entegrasyonlar, Depolar ve sunucular, Denetim günlüğü, Çöp kutusu) için saf hesaplar
	 * (plan M7b Task 5). Metinler i18n anahtarı olarak döner; ekran çevirir.
	 */
	var GB = 1073741824;
	var STATE = { O: "Success", W: "Warning", F: "Error" };
	var CODES = ["V", "D", "U", "E", "F", "P", "!", "R", "O"];
	// Prototip: görüntüledi mavi, indirdi mor, yükledi camgöbeği, erişim reddi kırmızı. Kırmızı yalnız erişim reddinde.
	var CODE_COLORS = { V: "#0064D9", D: "#5D36FF", U: "#07838F", E: "#A93E00", F: "#256F3A", P: "#7B6A00",
		"!": "#AA0808", R: "#556B82", O: "#A9B4BE" };

	/**
	 * Denetim işlem türünün grafik rengi.
	 * @param {string} sCode işlem kodu
	 * @returns {string} renk
	 */
	function codeColor(sCode) {
		return CODE_COLORS[sCode] || CODE_COLORS.O;
	}
	var DAY_MS = 86400000;

	function pad(n) {
		return (n < 10 ? "0" : "") + n;
	}
	function ymd(d) {
		return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
	}
	function midnight(d) {
		return new Date(d.getFullYear(), d.getMonth(), d.getDate());
	}
	/** "YYYYMM" + n ay */
	function addMonths(sMonth, n) {
		var y = Number(sMonth.slice(0, 4)), m = Number(sMonth.slice(4, 6)) - 1 + n;
		y += Math.floor(m / 12);
		m = ((m % 12) + 12) % 12;
		return y + pad(m + 1);
	}

	/** @returns {{state: string, text: string}} ObjectStatus durumu ve i18n anahtarı */
	function serverState(o) {
		var s = (o && o.Status) || "";
		return { state: STATE[s] || "None", text: "sysStatus_" + s };
	}

	/** Sertifika bitişine kalan gün; 30 günden fazlaysa ya da tarih yoksa null (geçmişse eksi). */
	function certWarn(sDate, dToday) {
		if (!sDate) { return null; }
		var a = String(sDate).split("-");
		var d = new Date(Number(a[0]), Number(a[1]) - 1, Number(a[2]));
		var n = Math.round((d - midnight(dToday)) / DAY_MS);
		return n <= 30 ? n : null;
	}

	/**
	 * Depolama büyümesi: sunucu başına 12 ay gerçek (GB, ay sonu toplamı) + 6 ay tahmin (son 12 ayın ortalama
	 * aylık büyüme oranıyla). Ay sonu toplamı bugünkü toplamdan sonraki ayların yüklemeleri düşülerek bulunur.
	 * @param {object[]} aMonths RepoMonth satırları { ServerId, YearMonth, Bytes }
	 * @param {object[]} aServers { ServerId, Bytes } (bugünkü toplam)
	 * @param {string} sThisMonth "YYYYMM"
	 */
	function growthSeries(aMonths, aServers, sThisMonth) {
		var months = [];
		for (var i = -11; i <= 6; i++) { months.push(addMonths(sThisMonth, i)); }
		var series = (aServers || []).map(function (oSrv) {
			var add = months.slice(0, 12).map(function (sM) {
				return (aMonths || []).filter(function (r) { return r.ServerId === oSrv.ServerId && r.YearMonth === sM; })
					.reduce(function (s, r) { return s + Number(r.Bytes || 0); }, 0);
			});
			var cum = [];
			cum[11] = Number(oSrv.Bytes || 0);
			for (var m = 10; m >= 0; m--) { cum[m] = cum[m + 1] - add[m + 1]; }
			var rates = [];
			for (var k = 1; k < 12; k++) {
				if (cum[k - 1] > 0) { rates.push(add[k] / cum[k - 1]); }
			}
			var rate = rates.length ? rates.reduce(function (a, b) { return a + b; }, 0) / rates.length : 0;
			var real = cum.map(function (b) { return Math.round(b / GB); });
			var forecast = real.map(function () { return null; });
			forecast[11] = real[11];
			for (var f = 1; f <= 6; f++) { forecast.push(Math.round(cum[11] * Math.pow(1 + rate, f) / GB)); }
			return { name: oSrv.ServerId, real: real.concat([null, null, null, null, null, null]), forecast: forecast };
		});
		return { months: months, series: series };
	}

	/** İçerik sunucusu işlem hataları: son 30 gün (bugün dahil), okuma (get) ve yazma (create, delete). */
	function errorSeries(aLog, dToday) {
		var dEnd = midnight(dToday), days = [], read = [], write = [], idx = {};
		for (var i = 29; i >= 0; i--) {
			var d = new Date(dEnd.getTime() - i * DAY_MS);
			idx[ymd(d)] = days.length;
			days.push(pad(d.getDate()) + "." + pad(d.getMonth() + 1));
			read.push(0);
			write.push(0);
		}
		(aLog || []).forEach(function (r) {
			if (r.Code !== "CS" || r.Outcome !== "E") { return; }
			var n = idx[ymd(new Date(r.Ts))];
			if (n === undefined) { return; }
			var sOp = String(r.Op || "");
			if (sOp.indexOf("get") === 0) { read[n]++; } else if (/^(create|delete)/.test(sOp)) { write[n]++; }
		});
		return { days: days, read: read, write: write };
	}

	/** Seçilen günün (YYYY-MM-DD) olayları saat 07–19 dilimlerinde, koda göre. */
	function hourly(aEvents, sDay) {
		var hours = [], series = {};
		for (var h = 7; h <= 19; h++) { hours.push(pad(h) + ":00"); }
		CODES.forEach(function (c) { series[c] = hours.map(function () { return 0; }); });
		(aEvents || []).forEach(function (e) {
			var d = new Date(e.Ts);
			if (ymd(d) !== sDay || d.getHours() < 7 || d.getHours() > 19 || !series[e.Code]) { return; }
			series[e.Code][d.getHours() - 7]++;
		});
		return { hours: hours, series: series };
	}

	/** Çöp kutusunda kalan gün rengi. */
	function daysState(n) {
		if (n <= 0) { return "Error"; }
		return n <= 7 ? "Warning" : "None";
	}

	return {
		GB: GB, CODES: CODES, codeColor: codeColor, serverState: serverState, certWarn: certWarn, growthSeries: growthSeries,
		errorSeries: errorSeries, hourly: hourly, daysState: daysState, addMonths: addMonths, ymd: ymd
	};
});
