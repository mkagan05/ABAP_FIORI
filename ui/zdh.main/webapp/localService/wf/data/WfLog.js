// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows } = require("./_common");
const rows = require("./WfLog.json");
module.exports = { getInitialDataSet: () => shiftRows(rows, ["LoggedAt"]) };
