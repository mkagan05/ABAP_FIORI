/* FLP sandbox yapılandırması (yalnız yerel test) */
window["sap-ushell-config"] = {
	defaultRenderer: "fiori2",
	applications: {
		"DocHubAdmin-manage": {
			title: "DocHub Configuration",
			additionalInformation: "SAPUI5.Component=zdh.admin",
			applicationType: "URL",
			url: "../"
		},
		"DocHubUserPref-manage": {
			title: "My language",
			additionalInformation: "SAPUI5.Component=zdh.admin",
			applicationType: "URL",
			url: "../"
		}
	}
};
