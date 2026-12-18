/* global QUnit */
sap.ui.define(["zdh/main/screens/shares/SharesModel"], function (SharesModel) {
	"use strict";

	function T(sKey, aArgs) {
		return sKey + (aArgs && aArgs.length ? "(" + aArgs.join("|") + ")" : "");
	}
	var NOW = new Date("2026-12-09T10:00:00Z");

	QUnit.module("SharesModel");

	QUnit.test("kpiTiles", function (assert) {
		var a = SharesModel.kpiTiles({ Active: 37, ExternalCount: 21, Expiring: 4, OpensWeek: 268, RecipientsWeek: 44, BlockedWeek: 3 }, T);
		assert.deepEqual(a.map(function (k) { return k.value; }), ["37", "4", "268", "3"]);
		assert.deepEqual(a.map(function (k) { return k.note; }), ["shExternal(21)", "shExtendReq(—)", "shRecipients(44)", "shBlockedNote"]);
		assert.deepEqual(a.map(function (k) { return k.tone; }), ["None", "Warning", "None", "Error"]);
		assert.deepEqual(SharesModel.kpiTiles(null, T).map(function (k) { return k.value; }), ["", "", "", ""], "veri yokken boş");
	});

	QUnit.test("rows status pill", function (assert) {
		var a = SharesModel.rows([
			{ ShareId: "1", TargetKind: "D", TargetId: "D1", DocTitle: "Fatura 2026-001", Kind: "E", Recipient: "legal@x.uz", Perm: "V",
				HasPassword: true, ExpiresAt: "2026-12-10T10:00:00Z", Views: 6, Status: "A", EffStatus: "A" },
			{ ShareId: "2", TargetKind: "D", TargetId: "D1", DocTitle: "Fatura 2026-001", Kind: "L", Recipient: "", Perm: "V",
				HasPassword: true, ExpiresAt: "2026-11-28T10:00:00Z", Views: 10, Status: "A", EffStatus: "E" },
			{ ShareId: "3", TargetKind: "D", TargetId: "D2", DocTitle: "Fatura 2026-002", Kind: "I", Recipient: "SIVANOV", Perm: "V",
				HasPassword: false, ExpiresAt: "2026-12-31T10:00:00Z", Views: 3, Status: "P", EffStatus: "P" },
			{ ShareId: "4", TargetKind: "F", TargetId: "F1", DocTitle: "SZL-2026-0141", Kind: "E", Recipient: "a@b.uz", Perm: "D",
				HasPassword: false, ExpiresAt: "2026-11-20T10:00:00Z", Views: 0, Status: "X", EffStatus: "X" },
			{ ShareId: "5", TargetKind: "D", TargetId: "D3", DocTitle: "S-17", Kind: "E", Recipient: "c@d.uz", Perm: "V",
				HasPassword: false, ExpiresAt: "2026-12-20T10:00:00Z", Views: 0, Status: "J", EffStatus: "J" }
		], T, { SIVANOV: "Sergey Ivanov" }, false);
		assert.deepEqual(a.map(function (r) { return r.statusText; }), ["shStA", "shStE", "shStP", "shStX", "shStJ"]);
		assert.deepEqual(a.map(function (r) { return r.statusState; }), ["Success", "None", "Warning", "Error", "Error"]);
		assert.deepEqual(a.map(function (r) { return r.canRevoke; }), [true, false, true, false, false], "yalnız Aktif ya da Onay bekliyor");
		assert.deepEqual(a.map(function (r) { return r.canDecide; }), [false, false, false, false, false], "yönetici değil");
		assert.equal(a[1].recipient, "shAnyone");
		assert.equal(a[2].recipient, "Sergey Ivanov");
		assert.equal(a[0].kindText, "shKindE");
		assert.equal(a[0].permText, "shPermV_X");
		assert.equal(a[2].permText, "shPermV_I");
		assert.equal(a[3].permText, "shPermD");
		assert.equal(a[3].target, "shFolder(SZL-2026-0141)");
		assert.ok(a[0].locked && !a[2].locked);
		assert.equal(a[0].docId, "D1");
		assert.equal(a[3].docId, "", "klasör belgeye gitmez");
		var b = SharesModel.rows([{ ShareId: "3", Kind: "I", Recipient: "X", Perm: "V", Status: "P", EffStatus: "P" }], T, {}, true);
		assert.ok(b[0].canDecide, "yönetici onay bekleyeni karara bağlar");
	});

	QUnit.test("openChart option stacked", function (assert) {
		var o = SharesModel.openChart([{ StatDate: "2026-12-02", Internal: 3, ExternalCount: 1 }, { StatDate: "2026-12-01", Internal: 5, ExternalCount: 2 }],
			T, function (s) { return s.slice(8); });
		assert.deepEqual(o.xAxis.data, ["01", "02"], "günler sıralı");
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["shInternal", "shExternal2"]);
		assert.deepEqual(o.series.map(function (s) { return s.data; }), [[5, 3], [2, 1]]);
		assert.equal(o.series[0].stack, o.series[1].stack, "yığılmış");
		assert.equal(o.series[1].itemStyle.color, SharesModel.VIOLET, "dış alıcı mor");
	});

	QUnit.test("rulesRows", function (assert) {
		var a = SharesModel.rulesRows({ MaxDays: 30, Domains: "*.uz,*.gov.uz", ExtMaxConf: 1, NoPwMaxConf: 0, ApproveConf: 1,
			LinksActive: true }, T);
		assert.deepEqual(a.map(function (r) { return r.label; }),
			["shRuleMaxDays", "shRuleNoPw", "shRuleBlocked(conf2)", "shRuleDomains", "shRuleApprove"]);
		assert.deepEqual(a.map(function (r) { return r.value; }),
			["shDays(30)", "shOnlyConf(conf0)", "shNoExternal", "*.uz, *.gov.uz", "shApproveFrom(conf1)"]);
		var b = SharesModel.rulesRows({ MaxDays: 7, Domains: "", ExtMaxConf: 4, NoPwMaxConf: 2, ApproveConf: 9, LinksActive: false }, T);
		assert.equal(b[0].value, "shLinksOff", "dış paylaşım kapalı ilk satır");
		assert.ok(b.some(function (r) { return r.value === "shAllDomains"; }));
		assert.ok(b.some(function (r) { return r.value === "shUpToConf(conf2)"; }));
		assert.notOk(b.some(function (r) { return r.label.indexOf("shRuleBlocked") === 0; }), "her seviye paylaşılabiliyorsa yok");
		assert.notOk(b.some(function (r) { return r.label === "shRuleApprove"; }), "onay gerekmiyorsa yok");
	});

	QUnit.test("notif text by kind (4 dil anahtarları)", function (assert) {
		var fnN = function (sKind, aParams) {
			return SharesModel.notifText({ Kind: sKind, Params: JSON.stringify(aParams) }, T);
		};
		assert.equal(fnN("TASK", ["Müdür onayı", "Fatura 1"]), "ntTASK(Müdür onayı|Fatura 1)");
		assert.equal(fnN("MENTION", ["Fatura 1", "Murat"]), "ntMENTION(Fatura 1|Murat)");
		assert.equal(fnN("SHARE_APPR", ["ASK", "Fatura 1", "a@b.uz", "MAYDIN"]), "ntSHARE_APPR_ASK(Fatura 1|a@b.uz|MAYDIN)");
		assert.equal(fnN("FOLLOW", ["COMMENT", "Fatura 1", "SIVANOV"]), "ntFOLLOW_COMMENT(Fatura 1|SIVANOV)");
		assert.equal(fnN("FOLLOW", ["FOLDER", "Fatura 1", "Faturalar"]), "ntFOLLOW_FOLDER(Fatura 1|Faturalar)");
		assert.equal(SharesModel.notifText({ Kind: "TASK", Params: "bozuk" }, T), "ntTASK", "bozuk parametre");
		assert.equal(fnN("REG", ["GLN-2026-004531", "Teslimat programı"]), "ntREG(GLN-2026-004531|Teslimat programı)");
		assert.equal(fnN("ACK", ["PR-SAT-003", "6"]), "ntACK(PR-SAT-003|6)");
		assert.equal(fnN("CR", ["DDT-2026-0010", "PR-KYS-001", "N"]), "ntCR(DDT-2026-0010|PR-KYS-001|N)");
		assert.equal(fnN("PURGE_REQ", ["ALICE", "Fatura 2026-031"]), "ntPURGE_REQ(ALICE|Fatura 2026-031)", "çöp: kalıcı silme isteği");
		assert.equal(fnN("TRASH_DUE", ["Fatura 2026-031"]), "ntTRASH_DUE(Fatura 2026-031)", "çöp: süre doldu");
		assert.equal(fnN("RET_DUE", ["Sözleşme 7"]), "ntRET_DUE(Sözleşme 7)", "saklama: 90 gün kala");
		var done = assert.async();
		var aKeys = SharesModel.NOTIF_KEYS;
		Promise.all(["", "_en", "_tr", "_ru", "_uz"].map(function (s) {
			return fetch(sap.ui.require.toUrl("zdh/main/i18n/i18n" + s + ".properties")).then(function (r) { return r.text(); });
		})).then(function (aFiles) {
			aFiles.forEach(function (sFile, i) {
				var aMissing = aKeys.filter(function (k) { return !new RegExp("^" + k + "=", "m").test(sFile); });
				assert.deepEqual(aMissing, [], "dosya " + i + " bildirim anahtarları");
			});
			done();
		});
	});

	QUnit.test("link target", function (assert) {
		assert.deepEqual(SharesModel.linkTarget("doc/00000000-0000-0000-0000-0000000000d1"),
			{ kind: "doc", id: "00000000-0000-0000-0000-0000000000d1" });
		assert.deepEqual(SharesModel.linkTarget("tasks?t=ABC"), { kind: "route", route: "tasks", query: { t: "ABC" } });
		assert.deepEqual(SharesModel.linkTarget("shares"), { kind: "route", route: "shares", query: null });
		assert.deepEqual(SharesModel.linkTarget("registry?id=0A1B"), { kind: "route", route: "registry", query: { id: "0A1B" } });
		assert.equal(SharesModel.linkTarget(""), null);
	});
});
