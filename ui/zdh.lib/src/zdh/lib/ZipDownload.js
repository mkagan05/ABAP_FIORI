sap.ui.define(["sap/ui/thirdparty/jszip", "sap/ui/core/util/File"], function (JSZip, File) {
	"use strict";

	/**
	 * Toplu indirme (plan M7d Ruling 5): belgelerin içeriği tek tek okunur (her okuma sunucuda indirme günlüğü
	 * yazar), JSZip (2.x API) ile paketlenir ve tek dosya kaydedilir. Sınır aşılırsa hiçbir şey okunmaz.
	 * Okunamayan belge atlanır; adları pakete HATALAR.txt olarak eklenir.
	 */
	function unique(sName, mUsed) {
		var s = sName || "belge";
		if (!mUsed[s]) { mUsed[s] = 1; return s; }
		var i = s.lastIndexOf(".");
		var sBase = i > 0 ? s.slice(0, i) : s, sExt = i > 0 ? s.slice(i) : "";
		var n = 2;
		while (mUsed[sBase + " (" + n + ")" + sExt]) { n++; }
		var sNew = sBase + " (" + n + ")" + sExt;
		mUsed[sNew] = 1;
		return sNew;
	}

	function limitError(sReason) {
		var o = new Error(sReason === "count" ? "too many documents" : "total size too large");
		o.reason = sReason;
		return o;
	}

	return {
		/**
		 * @param {object} mOptions
		 * @param {object[]} mOptions.items [{name, url, size}] (size bayt)
		 * @param {int} mOptions.maxCount en çok belge (50)
		 * @param {int} mOptions.maxBytes en çok toplam bayt (200 MB)
		 * @param {string} mOptions.fileName kaydedilecek ad (".zip" ile)
		 * @param {function} [mOptions.fetch] test için fetch yerine geçen işlev
		 * @param {function} [mOptions.save] test için kaydetme işlevi (Blob, ad)
		 * @returns {Promise<{added: int, failed: int}>} sınır aşımında Error (reason "count" | "size") ile reddedilir
		 */
		run: function (mOptions) {
			var aItems = mOptions.items || [];
			var fnFetch = mOptions.fetch || window.fetch.bind(window);
			var fnSave = mOptions.save || function (oBlob, sName) {
				File.save(oBlob, sName.replace(/\.zip$/i, ""), "zip", "application/zip");
			};
			if (aItems.length > mOptions.maxCount) { return Promise.reject(limitError("count")); }
			var nBytes = aItems.reduce(function (n, o) { return n + (Number(o.size) || 0); }, 0);
			if (nBytes > mOptions.maxBytes) { return Promise.reject(limitError("size")); }
			var oZip = new JSZip(), mUsed = {}, aFailed = [], nAdded = 0;
			// Sırayla: aynı anda tek istek (indirme günlüğü sırası korunur, sunucu yorulmaz).
			return aItems.reduce(function (p, oItem) {
				return p.then(function () {
					return fnFetch(oItem.url, { credentials: "same-origin" }).then(function (oResp) {
						if (!oResp.ok) { throw new Error(String(oResp.status)); }
						return oResp.arrayBuffer();
					}).then(function (oBuf) {
						oZip.file(unique(oItem.name, mUsed), oBuf, { binary: true });
						nAdded++;
					}, function () {
						aFailed.push(oItem.name);
					});
				});
			}, Promise.resolve()).then(function () {
				if (aFailed.length) { oZip.file(unique("HATALAR.txt", mUsed), aFailed.join("\r\n") + "\r\n"); }
				fnSave(oZip.generate({ type: "blob", mimeType: "application/zip" }), mOptions.fileName);
				return { added: nAdded, failed: aFailed.length };
			});
		}
	};
});
