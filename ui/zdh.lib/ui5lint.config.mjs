// Hedef: SAP_UI 7.57 (UI5 1.108). Linter'ın UI5 2.0 geçiş kuralları (manifest sürüm 2, minUI5Version ≥ 1.136)
// bu sürümde uygulanamaz; manifest.json bu yüzden dışarıda tutulur. Diğer dosyalar tam denetlenir.
export default {
	ignores: ["src/zdh/lib/manifest.json", "src/zdh/lib/thirdparty/**"]
};
