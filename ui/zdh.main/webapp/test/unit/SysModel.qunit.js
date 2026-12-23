/* global QUnit */
sap.ui.define(["zdh/main/screens/system/SysModel"], function (SysModel) {
	"use strict";

	var GB = 1073741824;

	QUnit.module("SysModel");

	QUnit.test("serverState O/W/F/boş", function (assert) {
		assert.deepEqual(SysModel.serverState({ Status: "O" }), { state: "Success", text: "sysStatus_O" });
		assert.deepEqual(SysModel.serverState({ Status: "W" }), { state: "Warning", text: "sysStatus_W" });
		assert.deepEqual(SysModel.serverState({ Status: "F" }), { state: "Error", text: "sysStatus_F" });
		assert.deepEqual(SysModel.serverState({ Status: "" }), { state: "None", text: "sysStatus_" });
		assert.deepEqual(SysModel.serverState(null), { state: "None", text: "sysStatus_" });
	});

	QUnit.test("certWarn 21 gün; 30 gün üstü ve boş null", function (assert) {
		var dToday = new Date(2026, 11, 3);
		assert.equal(SysModel.certWarn("2026-12-24", dToday), 21);
		assert.strictEqual(SysModel.certWarn("2027-09-18", dToday), null);
		assert.strictEqual(SysModel.certWarn(null, dToday), null);
		assert.equal(SysModel.certWarn("2026-12-01", dToday), -2, "süresi geçmiş: eksi gün");
	});

	QUnit.test("growthSeries: 12 ay gerçek + 6 ay kesikli tahmin", function (assert) {
		// Sunucunun bugünkü toplamı 120 GB; son 12 ayda her ay 1 GB yüklenmiş.
		var aMonths = [];
		for (var m = 1; m <= 12; m++) {
			aMonths.push({ ServerId: "S1", YearMonth: "2026" + (m < 10 ? "0" : "") + m, Bytes: GB });
		}
		var o = SysModel.growthSeries(aMonths, [{ ServerId: "S1", Bytes: 120 * GB }], "202612");
		assert.equal(o.months.length, 18);
		assert.equal(o.months[0], "202601");
		assert.equal(o.months[17], "202706");
		var s = o.series[0];
		assert.equal(s.name, "S1");
		assert.equal(s.real[11], 120);
		assert.equal(s.real[0], 109);
		assert.strictEqual(s.real[12], null);
		assert.strictEqual(s.forecast[10], null);
		assert.equal(s.forecast[11], 120, "tahmin son gerçek noktadan başlar");
		assert.ok(s.forecast[17] > 120 && s.forecast[17] < 128, "ortalama aylık büyümeyle 6 ay: " + s.forecast[17]);
	});

	QUnit.test("errorSeries: son 30 gün okuma / yazma hatası", function (assert) {
		var dToday = new Date(2026, 11, 11);
		var aLog = [
			{ Ts: "2026-12-11T08:00:00Z", Code: "CS", Op: "get · Z1", Outcome: "E" },
			{ Ts: "2026-12-11T09:00:00Z", Code: "CS", Op: "get · Z1", Outcome: "E" },
			{ Ts: "2026-12-10T09:00:00Z", Code: "CS", Op: "create · Z4", Outcome: "E" },
			{ Ts: "2026-12-10T09:00:00Z", Code: "CS", Op: "delete · Z4", Outcome: "E" },
			{ Ts: "2026-12-10T10:00:00Z", Code: "CS", Op: "get · Z1", Outcome: "S" },
			{ Ts: "2026-12-10T10:00:00Z", Code: "MAIL", Op: "Görev", Outcome: "E" },
			{ Ts: "2026-10-01T10:00:00Z", Code: "CS", Op: "get · Z1", Outcome: "E" }
		];
		var o = SysModel.errorSeries(aLog, dToday);
		assert.equal(o.days.length, 30);
		assert.equal(o.days[29], "11.12");
		assert.equal(o.read[29], 2);
		assert.equal(o.write[28], 2);
		assert.equal(o.read.reduce(function (a, b) { return a + b; }, 0), 2, "eski ve başarılı satırlar sayılmaz");
	});

	QUnit.test("hourly: 07–19 saat dilimleri, yalnız seçilen gün", function (assert) {
		var aEvents = [
			{ Ts: new Date(2026, 11, 3, 9, 15).toISOString(), Code: "V" },
			{ Ts: new Date(2026, 11, 3, 9, 40).toISOString(), Code: "V" },
			{ Ts: new Date(2026, 11, 3, 10, 5).toISOString(), Code: "D" },
			{ Ts: new Date(2026, 11, 3, 22, 5).toISOString(), Code: "D" },
			{ Ts: new Date(2026, 11, 2, 9, 5).toISOString(), Code: "V" }
		];
		var o = SysModel.hourly(aEvents, "2026-12-03");
		assert.equal(o.hours.length, 13);
		assert.equal(o.hours[0], "07:00");
		assert.equal(o.series.V[2], 2);
		assert.equal(o.series.D[3], 1);
		assert.equal(o.series.D.reduce(function (a, b) { return a + b; }, 0), 1, "19:00 sonrası dışarıda");
	});

	QUnit.test("daysState: kalan gün rengi", function (assert) {
		assert.equal(SysModel.daysState(0), "Error");
		assert.equal(SysModel.daysState(5), "Warning");
		assert.equal(SysModel.daysState(25), "None");
	});
	QUnit.test("codeColor işlem türüne sabit, ayırt edilir renk verir", function (assert) {
		assert.deepEqual(["V", "D", "U", "!"].map(SysModel.codeColor), ["#0064D9", "#5D36FF", "#07838F", "#AA0808"],
			"prototipteki renkler");
		var aAll = SysModel.CODES.map(SysModel.codeColor);
		assert.equal(new Set(aAll).size, SysModel.CODES.length, "hepsi farklı: " + aAll.join(" "));
		assert.equal(aAll.filter(function (c) { return c === "#AA0808"; }).length, 1, "kırmızı yalnız erişim reddi");
	});
});
