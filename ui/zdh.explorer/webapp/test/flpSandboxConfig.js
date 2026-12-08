/* FLP sandbox yapılandırması (yalnız yerel test) */
window["sap-ushell-config"] = {
	defaultRenderer: "fiori2",
	applications: {
		"DocHubDocument-search": {
			title: "Document Explorer",
			additionalInformation: "SAPUI5.Component=zdh.explorer",
			applicationType: "URL",
			url: "../"
		},
		"DocHubDocument-display": {
			title: "Document",
			additionalInformation: "SAPUI5.Component=zdh.explorer",
			applicationType: "URL",
			url: "../"
		}
	}
};
