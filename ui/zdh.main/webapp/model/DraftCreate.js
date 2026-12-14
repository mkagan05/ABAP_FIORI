sap.ui.define(["./EntityKey"], function (EntityKey) {
	"use strict";

	/**
	 * Taslaklı iş nesnesinde "üst kayıt + alt satırlar" oluşturma.
	 * OData derin oluşturmayı (üst ve alt tek POST) RAP 7.57 desteklemez; bu yüzden üst taslak, alt satırlar
	 * ve etkinleştirme ayrı isteklerdir. Herhangi bir adım reddedilirse taslak atılır, ilk hata döner.
	 * @namespace
	 */
	return {
		/**
		 * @param {zdh.lib.ODataHttp} oHttp servis istemcisi
		 * @param {string} sSet varlık kümesi (ör. "Role")
		 * @param {object} oParent üst kaydın gövdesi (alt satır içermez)
		 * @param {function(object):Object<string,(string|number)>} fnKeys taslak yanıtı → anahtar (IsActiveEntity hariç)
		 * @param {Object<string,object[]>} [mChildren] gezinme adı → eklenecek satırlar (ör. { _RoleTx: [...] })
		 * @returns {Promise<object>} etkinleşen kayıt
		 */
		create: function (oHttp, sSet, oParent, fnKeys, mChildren) {
			return oHttp.post(sSet, oParent).then(function (oDraft) {
				var sDraft = EntityKey.path(sSet, Object.assign({}, fnKeys(oDraft || {}), { IsActiveEntity: false }));
				var pRows = Promise.resolve();
				Object.keys(mChildren || {}).forEach(function (sNav) {
					(mChildren[sNav] || []).forEach(function (oRow) {
						pRows = pRows.then(function () { return oHttp.post(sDraft + "/" + sNav, oRow); });
					});
				});
				return pRows.then(function () {
					return oHttp.draftActivate(sDraft);
				}).catch(function (oError) {
					return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
				});
			});
		}
	};
});
