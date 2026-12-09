// Sahte servisler (ui/*/webapp/localService/**/metadata.xml) gerçek servis tanımından fazlasını sunmasın:
// sahtede var olup .srvdsrv'de açılmayan küme yerelde çalışır, sistemde 404 verir (M2 incelemesi: UserName).
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  if (f === "node_modules") { return; }
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : files.push(p);
});
walk("abap/src");
walk("ui");
const srvd = new Map(files.filter((p) => p.endsWith(".srvd.srvdsrv")).map((p) => {
  const s = readFileSync(p, "utf8");
  const name = /define\s+service\s+(\w+)/i.exec(s)[1].toLowerCase();
  return [name, new Set([...s.matchAll(/expose\s+\w+\s+as\s+(\w+)/gi)].map((m) => m[1]))];
}));
let errors = 0;
for (const p of files.filter((f) => /\/localService\/.*metadata\.xml$/.test(f))) {
  const x = readFileSync(p, "utf8");
  const ns = /Namespace="com\.sap\.gateway\.srvd\.(\w+)\.v\d+"/.exec(x);
  if (!ns || !srvd.has(ns[1])) { continue; }
  const exposed = srvd.get(ns[1]);
  for (const m of x.matchAll(/<EntitySet Name="(\w+)"/g)) {
    if (!exposed.has(m[1])) {
      console.error(`${p}: EntitySet ${m[1]} ${ns[1].toUpperCase()} servis tanımında açılmamış`);
      errors++;
    }
  }
}
if (errors) { process.exit(1); }
console.log("check-mock-services: sahte servisler servis tanımlarıyla uyumlu");
