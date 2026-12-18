// Hedef: SAP_UI 7.57 (UI5 1.108). Linter'ın UI5 2.0 manifest kuralları bu sürümde uygulanamaz.
// test/middleware Node kodudur, UI5 değildir. index.html yalnız yerel geliştirme: 1.108 tireli öznitelikleri tanımaz.
export default {
	ignores: ["webapp/manifest.json", "test/middleware/**", "webapp/index.html"]
};
