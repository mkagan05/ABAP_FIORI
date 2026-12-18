"""M7a Görev 3: yetki analizi özel varlıkları (ZC_DH_EffAuth, ZC_DH_AuthStep) ve sorgu sağlayıcısı."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import ddls_xml, clas_xml, raw  # noqa: E402

A = "admin"

# (ad, etiket, açıklama, [(alan, tür, anahtar)]) — sahte servis metadata'sı da buradan üretilir.
CUSTOM = [
    ("ZC_DH_EffAuth", "DocHub effective authorization",
     "Etkin izin matrisi (plan M7a Ruling 4): kişi × belge türü × dokuz eylem; Uname süzgeci zorunlu.",
     [("Uname", "syuname", True), ("Doctype", "zdh_doctype", True), ("Action", "zdh_action", True),
      ("Allowed", "abap_boolean", False), ("Locked", "abap_boolean", False),
      # rolId:kapsam:orgId;… (geçerli atamalar)
      ("Sources", "abap.char(1000)", False)]),
    ("ZC_DH_AuthStep", "DocHub authorization explanation",
     "Yedi adımlı yetki açıklaması: Uname, Doctype, Action süzgeçleri; DocNo (belge kimliği ya da başlığı) isteğe bağlı.",
     [("Uname", "syuname", True), ("Doctype", "zdh_doctype", True), ("Action", "zdh_action", True),
      ("StepNo", "abap.int4", True), ("Outcome", "abap.char(1)", False), ("Detail", "abap.char(255)", False),
      ("Verdict", "abap.char(1)", False), ("DocNo", "abap.char(120)", False), ("DocId", "sysuuid_x16", False),
      ("DocTitle", "abap.char(120)", False), ("OrgId", "sysuuid_x16", False)]),
]


def _src(name, label, comment, fields):
    body = "\n".join(f"  {'key ' if k else '    '}{f:<9}: {t};" for f, t, k in fields)
    return (f"@EndUserText.label: '{label}'\n@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_AUTH'\n"
            f"// {comment}\ndefine custom entity {name}\n{{\n{body}\n}}\n")


OBJECTS = [(A, clas_xml("ZCL_DH_Q_AUTH", "DocHub authorization analysis queries", tests=True))]
for _n, _l, _c, _f in CUSTOM:
    OBJECTS += [(A, ddls_xml(_n, _l, "Q")), (A, raw(f"{_n.lower()}.ddls.asddls", _src(_n, _l, _c, _f)))]
