/* global QUnit */
sap.ui.define(["zdh/main/screens/designer/TryResult"], function (TryResult) {
	"use strict";

	function row(iSeq, sKind, sName, sValue, sType) {
		return { Seq: iSeq, Kind: sKind, Name: sName, Value: sValue, MsgType: sType || "" };
	}

	QUnit.module("TryResult");

	QUnit.test("group: başarı, çıktılar, RETURN, değişkenler (Seq sırasıyla)", function (assert) {
		var o = TryResult.group([row(3, "R", "S", "Posted", "S"), row(1, "S", "BAPI_X", "", "S"), row(2, "O", "OBJ_KEY", "4711"),
			row(4, "V", "KEY", "4711")]);
		assert.strictEqual(o.ok, true);
		assert.equal(o.target, "BAPI_X");
		assert.equal(o.error, "");
		assert.deepEqual(o.varMap, { KEY: "4711" });
		assert.deepEqual(o.rows.map(function (r) { return r.kind + ":" + r.name + "=" + r.value; }),
			["O:OBJ_KEY=4711", "R:S=Posted", "V:KEY=4711"]);
		assert.equal(o.rows[1].state, "Success");
	});

	QUnit.test("group: hata satırları birleşir; S satırı yoksa başarısız", function (assert) {
		var o = TryResult.group([row(1, "S", "BAPI_X", "Bad", "E"), row(2, "E", "", "Bad", "E"), row(3, "R", "E", "Bad", "E")]);
		assert.strictEqual(o.ok, false);
		assert.equal(o.error, "Bad");
		assert.equal(o.rows[0].state, "Error");
		o = TryResult.group([row(1, "E", "", "Only an administrator can try a system step", "E")]);
		assert.strictEqual(o.ok, false);
		assert.equal(o.error, "Only an administrator can try a system step");
		assert.deepEqual(o.rows, []);
		assert.strictEqual(TryResult.group([]).ok, false);
	});

	QUnit.test("varsJson: boş değerler de gider, ad büyük harf; değişken yoksa boş", function (assert) {
		assert.equal(TryResult.varsJson([{ name: "tutar", value: "1" }, { name: "B", value: "" }]), "{\"TUTAR\":\"1\",\"B\":\"\"}");
		assert.equal(TryResult.varsJson([]), "");
	});

	QUnit.test("filters: Flow, Ver, Step ve Vars", function (assert) {
		var a = TryResult.filters("WF01", 4, "n7", "{\"A\":\"1\"}");
		assert.deepEqual(a.map(function (f) { return f.getPath() + "=" + f.getValue1(); }),
			["Flow=WF01", "Ver=4", "Step=n7", "Vars={\"A\":\"1\"}"]);
		assert.equal(TryResult.filters("WF01", 4, "n7", "").length, 3);
	});
});
