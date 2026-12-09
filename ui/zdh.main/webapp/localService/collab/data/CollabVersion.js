// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./CollabVersion.json"), ["UploadedAt"]) };
