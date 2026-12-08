// Hedef: SAP_UI 7.57 (UI5 1.108). Linter'ın UI5 2.0 manifest kuralları bu sürümde uygulanamaz.
// Test yardımcıları (sahte sunucu ara katmanı) Node kodudur, UI5 değildir.
export default {
	ignores: ["webapp/manifest.json", "test/middleware/**", "webapp/localService/**"]
};
