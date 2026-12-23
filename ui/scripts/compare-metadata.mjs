// Gerçek servis $metadata'sını depodaki sahte servis metaverisiyle karşılaştırır (bekleyen kararlar B5,
// kontrol noktası C). Varlık kümeleri, varlık tipleri, özellikler (tip, uzunluk, ölçek, kesinlik),
// gezinme özellikleri ve eylem/işlevler karşılaştırılır. Ek bağımlılık yoktur.
//
// Kullanım (ui/ klasöründen):
//   node scripts/compare-metadata.mjs <gercek-metadata.xml> [sahte-metadata.xml] [--nullable]
// Sahte dosya verilmezse ui/*/webapp/localService/**/metadata.xml içinden aynı şema adlı (Namespace)
// dosyaların hepsiyle karşılaştırır. --nullable Nullable farklarını da yazar.
// Gerçek metaveri: tarayıcıda <servis adresi>/$metadata açılıp "farklı kaydet" ile alınır.
//
// Çıkış kodu: 0 fark yok (yalnız bilgi satırları olabilir), 1 sahte serviste olup gerçekte olmayan ya da
// tipi farklı alan var (ekranda boş sütun / hata riski), 2 kullanım hatası.
import { readFileSync, readdirSync, statSync, existsSync } from "node:fs";
import { join, dirname, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const UI = resolve(dirname(fileURLToPath(import.meta.url)), "..");

// ---------------------------------------------------------------- CSDL okuma (basit, bağımlılıksız)
function attrs(text) {
	const out = {};
	for (const m of text.matchAll(/([\w:.]+)\s*=\s*"([^"]*)"/g)) {
		out[m[1]] = m[2];
	}
	return out;
}

// Bağlı eylemler aynı adla birden çok tipe bağlanabilir: anahtar ad + bağlandığı tiptir.
function addOp(model, op) {
	const key = op.bound && op.params[0] ? `${op.name}(${op.params[0].Type})` : op.name;
	model.ops.set(key, op);
}

function parse(file) {
	const xml = readFileSync(file, "utf8").replace(/<!--[\s\S]*?-->/g, "");
	const model = { namespace: "", aliases: [], types: new Map(), sets: new Map(), ops: new Map() };
	const stack = [];
	let type = null;
	let op = null;
	for (const m of xml.matchAll(/<(\/?)([\w:.]+)([^>]*?)(\/?)>/g)) {
		const [, close, tag, rest, selfClose] = m;
		const a = attrs(rest);
		if (close) {
			stack.pop();
			if (tag === "EntityType" || tag === "ComplexType") {
				type = null;
			} else if ((tag === "Action" || tag === "Function") && op) {
				addOp(model, op);
				op = null;
			}
			continue;
		}
		const parent = stack[stack.length - 1];
		if (tag === "Schema") {
			if (!model.namespace) {
				model.namespace = a.Namespace || "";
			}
			model.aliases.push(a.Namespace, a.Alias);
		} else if (tag === "EntityType" || tag === "ComplexType") {
			type = { kind: tag, props: new Map(), navs: new Map(), keys: [] };
			model.types.set(a.Name, type);
		} else if (tag === "PropertyRef" && type) {
			type.keys.push(a.Name);
		} else if (tag === "Property" && type && (parent === "EntityType" || parent === "ComplexType")) {
			type.props.set(a.Name, a);
		} else if (tag === "NavigationProperty" && type) {
			type.navs.set(a.Name, a);
		} else if (tag === "EntitySet" && parent === "EntityContainer") {
			model.sets.set(a.Name, a.EntityType);
		} else if (tag === "Action" || tag === "Function") {
			op = { kind: tag, name: a.Name, bound: a.IsBound === "true", params: [] };
			if (selfClose) {
				addOp(model, op);
				op = null;
			}
		} else if (tag === "Parameter" && op) {
			op.params.push(a);
		}
		if (!selfClose) {
			stack.push(tag);
		}
	}
	return model;
}

// Tip adlarını yerel ada indirger: "com.sap...v0001.QDocType" ve "SAP__self.QDocType" → "QDocType".
function local(model, typeName) {
	if (!typeName) {
		return typeName;
	}
	let t = typeName;
	for (const p of model.aliases.filter(Boolean)) {
		t = t.split(`${p}.`).join("");
	}
	return t;
}

function opKey(model, key) {
	return local(model, key);
}

// ---------------------------------------------------------------- karşılaştırma
const FACETS = ["Type", "MaxLength", "Precision", "Scale"];

function compare(real, mock, { nullable }) {
	const diff = { error: [], info: [] };
	const realSets = new Map([...real.sets].map(([n, t]) => [n, local(real, t)]));
	const mockSets = new Map([...mock.sets].map(([n, t]) => [n, local(mock, t)]));

	for (const [set, mockType] of mockSets) {
		if (!realSets.has(set)) {
			diff.error.push(`Küme yok: ${set} (sahte serviste var, gerçekte yok)`);
			continue;
		}
		const realType = realSets.get(set);
		const rt = real.types.get(realType);
		const mt = mock.types.get(mockType);
		if (!rt || !mt) {
			diff.error.push(`Tip okunamadı: ${set} (${realType} / ${mockType})`);
			continue;
		}
		const rk = rt.keys.join(","), mk = mt.keys.join(",");
		if (rk !== mk) {
			diff.error.push(`${set}: anahtar farklı — gerçek [${rk}], sahte [${mk}]`);
		}
		for (const [name, mp] of mt.props) {
			const rp = rt.props.get(name);
			if (!rp) {
				diff.error.push(`${set}.${name}: gerçek serviste yok (ekranda boş sütun)`);
				continue;
			}
			const facets = nullable ? [...FACETS, "Nullable"] : FACETS;
			for (const f of facets) {
				const rv = f === "Nullable" ? rp[f] || "true" : rp[f];
				const mv = f === "Nullable" ? mp[f] || "true" : mp[f];
				if ((rv || "") !== (mv || "")) {
					const line = `${set}.${name}: ${f} gerçek=${rv ?? "—"} sahte=${mv ?? "—"}`;
					(f === "Type" ? diff.error : diff.info).push(line);
				}
			}
		}
		for (const name of rt.props.keys()) {
			if (!mt.props.has(name)) {
				diff.info.push(`${set}.${name}: yalnız gerçek serviste (sahteye eklenebilir)`);
			}
		}
		for (const [name, mn] of mt.navs) {
			const rn = rt.navs.get(name);
			if (!rn) {
				diff.error.push(`${set}/${name}: gezinme özelliği gerçek serviste yok`);
			} else if (local(real, rn.Type) !== local(mock, mn.Type)) {
				diff.error.push(`${set}/${name}: hedef farklı — gerçek ${local(real, rn.Type)}, sahte ${local(mock, mn.Type)}`);
			}
		}
	}
	for (const set of realSets.keys()) {
		if (!mockSets.has(set)) {
			diff.info.push(`Küme yalnız gerçek serviste: ${set}`);
		}
	}

	const realOps = new Map([...real.ops].map(([k, o]) => [opKey(real, k), o]));
	for (const [k, mo] of mock.ops) {
		const key = opKey(mock, k);
		const ro = realOps.get(key);
		if (!ro) {
			diff.error.push(`${mo.kind === "Function" ? "İşlev" : "Eylem"} yok: ${key}`);
			continue;
		}
		for (const mp of mo.params.slice(mo.bound ? 1 : 0)) {
			const rp = ro.params.find((p) => p.Name === mp.Name);
			if (!rp) {
				diff.error.push(`${key}: parametre ${mp.Name} gerçek serviste yok`);
			} else if (local(real, rp.Type) !== local(mock, mp.Type)) {
				diff.error.push(`${key}: parametre ${mp.Name} tipi gerçek=${local(real, rp.Type)} sahte=${local(mock, mp.Type)}`);
			}
		}
	}
	for (const key of realOps.keys()) {
		if (![...mock.ops.keys()].some((k) => opKey(mock, k) === key)) {
			diff.info.push(`Eylem/işlev yalnız gerçek serviste: ${key}`);
		}
	}
	return diff;
}

// ---------------------------------------------------------------- sahte dosyaları bulma
function findMocks(dir, out = []) {
	for (const name of readdirSync(dir)) {
		if (name === "node_modules" || name.startsWith(".")) {
			continue;
		}
		const p = join(dir, name);
		if (statSync(p).isDirectory()) {
			findMocks(p, out);
		} else if (name === "metadata.xml" && p.includes(`${join("webapp", "localService")}`)) {
			out.push(p);
		}
	}
	return out;
}

// ---------------------------------------------------------------- ana akış
const args = process.argv.slice(2);
const nullable = args.includes("--nullable");
const files = args.filter((a) => !a.startsWith("--"));
if (files.length < 1 || !existsSync(files[0])) {
	console.error("Kullanım: node scripts/compare-metadata.mjs <gercek-metadata.xml> [sahte-metadata.xml] [--nullable]");
	process.exit(2);
}
const real = parse(files[0]);
let mocks = files.slice(1);
if (mocks.length === 0) {
	mocks = findMocks(UI).filter((f) => parse(f).namespace === real.namespace);
	if (mocks.length === 0) {
		console.error(`Şema ${real.namespace || "(boş)"} için sahte metaveri bulunamadı. Sahte dosyayı ikinci argüman olarak verin.`);
		process.exit(2);
	}
}

let errors = 0;
for (const file of mocks) {
	const diff = compare(real, parse(file), { nullable });
	console.log(`\n=== ${real.namespace} ↔ ${relative(process.cwd(), file)}`);
	for (const line of diff.error) {
		console.log(`  FARK  ${line}`);
	}
	for (const line of diff.info) {
		console.log(`  bilgi ${line}`);
	}
	if (diff.error.length === 0) {
		console.log("  Sahte servisin kullandığı her şey gerçek serviste aynı tiple var.");
	}
	errors += diff.error.length;
}
console.log(`\nToplam ${errors} fark.`);
process.exit(errors > 0 ? 1 : 0);
