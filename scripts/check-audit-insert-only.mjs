// ZDH_AUDIT ve ZDH_ACCESS_LOG yalnız eklenebilir: UPDATE/DELETE/MODIFY yasak.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const bad = /\b(UPDATE|DELETE|MODIFY)\s+(FROM\s+)?zdh_(audit|access_log)\b/i;
let errors = 0;
const walk = (d) => readdirSync(d).forEach((f) => {
  const p = join(d, f);
  if (statSync(p).isDirectory()) return walk(p);
  if (!p.endsWith(".abap")) return;
  readFileSync(p, "utf8").split("\n").forEach((line, i) => {
    if (bad.test(line) && !line.trimStart().startsWith("*")) {
      console.error(`${p}:${i + 1}: ZDH_AUDIT/ZDH_ACCESS_LOG yalnız INSERT ile yazılabilir`);
      errors++;
    }
  });
});
walk("abap/src");
process.exit(errors ? 1 : 0);
