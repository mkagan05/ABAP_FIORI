// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(shiftRows(require("./DocGrant.json"), ["GrantedAt"]), ["ValidTo"], true) };
