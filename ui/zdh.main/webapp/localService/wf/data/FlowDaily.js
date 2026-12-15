// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows } = require("./_common");
const rows = require("./FlowDaily.json");
module.exports = { getInitialDataSet: () => shiftRows(rows, ["StatDate"], true) };
