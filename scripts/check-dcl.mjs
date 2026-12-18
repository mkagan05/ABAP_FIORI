// Serviste açılan her CDS varlığı ya #MANDATORY + DCL ile korunur ya da aşağıdaki listede
// gerekçesiyle durur. Yeni bir varlık açıldığında bilinçli karar zorunlu olsun.
import { readdirSync, readFileSync, statSync, existsSync } from "node:fs";
import { join, dirname } from "node:path";
// Herkese açık yapılandırma ve metinler: yükleme/arama ekranları türleri, alanları, seçim
// listelerini ve adları okumak zorunda; yazma yetkisi davranışta (ZDH_APP 02) denetlenir.
// ZC_DH_Flow: akış tanımları (ad, belge türleri, sürüm) belge ekranında "Akış başlat" için okunur;
// tasarım eylemleri yalnız yönetici (ZBP_R_DH_FLOW).
const PUBLIC_CONFIG = new Set([
  "ZC_DH_Flow",
  // Kullanıcı adı ve tam adı: görev devri ve vekâlet seçiminde herkes görür (SU01 adres verisi, yetki dışı).
  "ZI_DH_WfUserVH",
  "ZC_DH_DocType", "ZC_DH_DocTypeField", "ZC_DH_DocTypeDupKey", "ZC_DH_DocTypeTx", "ZC_DH_DocTypeFieldTx",
  "ZC_DH_CabinetTpl", "ZC_DH_CabinetLevel", "ZC_DH_Org", "ZC_DH_OrgTx", "ZC_DH_Role", "ZC_DH_RolePerm",
  "ZC_DH_RoleTx", "ZC_DH_ValueList", "ZC_DH_ValueListValue", "ZC_DH_ValueListTx", "ZC_DH_Repo",
  "ZC_DH_Config", "ZI_DH_DocTypeText", "ZI_DH_FieldText", "ZI_DH_FolderText", "ZI_DH_OrgText",
  "ZI_DH_RoleText", "ZI_DH_VListText", "ZI_DH_UserLang",
  // Rol tanımının parçaları (M7a): rol ve izinleri gibi yapılandırma; yazma yalnız yöneticiye (davranış yetkisi).
  "ZC_DH_RoleApp", "ZC_DH_FieldRule",
  // Kabinet şablonu adı ve açıklaması (M7c): şablon ve düzeyleri gibi yapılandırma; yazma yalnız yöneticiye.
  "ZC_DH_CabinetTplTx",
  // Giden yazı şablonu (M8): gizli bilgi değil, her evrak kaydeden okur; yazma yalnız yöneticiye (davranış yetkisi).
  "ZC_DH_LetterTpl",
  // Akış izin listeleri (SAP fonksiyonu, kod sınıfı): tasarımcı adım seçiminde okur; ad ve açıklama gizli değil.
  // Bakım yalnız yöneticiye (ZBP_R_DH_WFFUNC / ZBP_R_DH_WFACTION genel yetki).
  "ZC_DH_WfFunc", "ZC_DH_WfAction",
]);
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : files.push(p);
});
walk("abap/src");
const byName = (suffix) => new Map(files.filter((p) => p.endsWith(suffix))
  .map((p) => [p.split("/").pop().split(".")[0], p]));
const ddls = byName(".ddls.asddls");
const dcls = byName(".dcls.asdcls");
let errors = 0;
for (const srvd of files.filter((p) => p.endsWith(".srvd.srvdsrv"))) {
  for (const [, name] of readFileSync(srvd, "utf8").matchAll(/expose\s+(\w+)/g)) {
    const src = ddls.get(name.toLowerCase());
    if (!src) continue;                                   // özel (sınıf tabanlı) varlıklar
    const text = readFileSync(src, "utf8");
    const check = (text.match(/authorizationCheck:\s*#(\w+)/) || [])[1];
    if (!check) continue;                                 // custom entity: sorgu sınıfı süzer
    if (PUBLIC_CONFIG.has(name)) continue;
    if (check !== "MANDATORY" || !dcls.has(name.toLowerCase())) {
      console.error(`${srvd}: ${name} #${check}; DCL ile korunmalı ya da PUBLIC_CONFIG'e gerekçeyle eklenmeli`);
      errors++;
    }
  }
}
process.exit(errors ? 1 : 0);
