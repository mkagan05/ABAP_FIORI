/* global QUnit */
sap.ui.define(["zdh/explorer/ext/controller/FacetFilters", "sap/ui/model/Filter"], function (FacetFilters, Filter) {
	"use strict";

	function paths(a) {
		return a.map(function (f) {
			return f.getPath() || { and: f.isAnd(), of: paths(f.getFilters()) };
		});
	}

	QUnit.module("Sayaç paneli süzgeçleri");

	QUnit.test("FacetCount'ta olmayan alanların süzgeçleri atılır, iç içe gruplar korunur", function (assert) {
		var a = FacetFilters.keep([
			new Filter("DocType", "EQ", "INVOICE"),
			new Filter("RepoId", "EQ", "Z1"),
			new Filter({ filters: [new Filter("Status", "EQ", "A"), new Filter("Title", "Contains", "x")], and: false }),
			new Filter({ filters: [new Filter("OrgId", "EQ", "1"), new Filter("RepoId", "EQ", "2")], and: true })
		]);
		assert.deepEqual(paths(a), ["DocType", { and: false, of: ["Status"] }]);
		assert.deepEqual(FacetFilters.keep(undefined), []);
	});
});
