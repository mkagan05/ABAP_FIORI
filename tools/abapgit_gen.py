"""abapGit XML üretici (DDIC, mesaj sınıfı, sınıf/arayüz başlıkları).

Kullanım: python3 tools/abapgit_gen.py  → tools/spec/*.py içindeki OBJECTS listesini okur
ve abap/src/<folder>/ altına abapGit dosyalarını yazar. Üretilen dosyalar commitlenir.
"""
import importlib.util
import pathlib
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "abap" / "src"
LANG_SAP = {"tr": "T", "ru": "R"}


def _wrap(serializer: str, body: str) -> str:
    return (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        f'<abapGit version="v1.0.0" serializer="{serializer}" serializer_version="v1.0.0">\n'
        ' <asx:abap xmlns:asx="http://www.sap.com/abapxml" version="1.0">\n'
        "  <asx:values>\n"
        f"{body}"
        "  </asx:values>\n"
        " </asx:abap>\n"
        "</abapGit>\n"
    )


def _el(tag: str, value, ind: int) -> str:
    if value is None or value == "":
        return ""
    return f'{" " * ind}<{tag}>{escape(str(value))}</{tag}>\n'


def _n(v: int, w: int = 6) -> str:
    return str(v).zfill(w)


# --- built-in DDIC types: name -> (DATATYPE, INTTYPE, intlen(leng), default leng)
BUILTIN = {
    "CHAR": ("CHAR", "C", lambda l: 2 * l),
    "NUMC": ("NUMC", "N", lambda l: 2 * l),
    "STRING": ("STRG", "g", lambda l: 8),
    "RAWSTRING": ("RSTR", "y", lambda l: 8),
    "INT4": ("INT4", "X", lambda l: 4),
    "INT8": ("INT8", "8", lambda l: 8),
    "DATS": ("DATS", "D", lambda l: 16),
    "DEC": ("DEC", "P", lambda l: l // 2 + 1),
    "RAW": ("RAW", "X", lambda l: l),
    "INT1": ("INT1", "b", lambda l: 1),
}
DEFAULT_LEN = {"STRING": 0, "RAWSTRING": 0, "INT4": 10, "INT8": 19, "DATS": 8, "INT1": 3}


def doma(name, text, dtype, length, values=None, lowercase=False, decimals=0):
    body = "   <DD01V>\n"
    body += _el("DOMNAME", name, 4) + _el("DDLANGUAGE", "E", 4)
    body += _el("DATATYPE", BUILTIN[dtype][0], 4) + _el("LENG", _n(length), 4)
    body += _el("OUTPUTLEN", _n(length), 4)
    if decimals:
        body += _el("DECIMALS", _n(decimals), 4)
    if lowercase:
        body += _el("LOWERCASE", "X", 4)
    if values:
        body += _el("VALEXI", "X", 4)
    body += _el("DDTEXT", text, 4) + _el("DOMMASTER", "E", 4)
    body += "   </DD01V>\n"
    if values:
        body += "   <DD07V_TAB>\n"
        for i, (v, t) in enumerate(values, 1):
            body += "    <DD07V>\n" + _el("DOMNAME", name, 5) + _el("VALPOS", _n(i, 4), 5)
            body += _el("DDLANGUAGE", "E", 5) + _el("DOMVALUE_L", v, 5) + _el("DDTEXT", t, 5)
            body += "    </DD07V>\n"
        body += "   </DD07V_TAB>\n"
    return f"{name.lower()}.doma.xml", _wrap("LCL_OBJECT_DOMA", body)


def dtel(name, text, domain=None, dtype=None, length=0, decimals=0):
    s, m, l_ = text[:10], text[:20], text[:40]
    body = "   <DD04V>\n" + _el("ROLLNAME", name, 4) + _el("DDLANGUAGE", "E", 4)
    if domain:
        body += _el("DOMNAME", domain, 4)
    body += _el("HEADLEN", "55", 4) + _el("SCRLEN1", "10", 4) + _el("SCRLEN2", "20", 4) + _el("SCRLEN3", "40", 4)
    body += _el("DDTEXT", text, 4) + _el("REPTEXT", text[:55], 4)
    body += _el("SCRTEXT_S", s, 4) + _el("SCRTEXT_M", m, 4) + _el("SCRTEXT_L", l_, 4)
    body += _el("DTELMASTER", "E", 4)
    if domain:
        body += _el("REFKIND", "D", 4)
    else:
        dt, it, il = BUILTIN[dtype]
        ln = length or DEFAULT_LEN.get(dtype, 0)
        body += _el("DATATYPE", dt, 4) + _el("LENG", _n(ln), 4) + _el("OUTPUTLEN", _n(ln), 4)
        if decimals:
            body += _el("DECIMALS", _n(decimals), 4)
    body += "   </DD04V>\n"
    return f"{name.lower()}.dtel.xml", _wrap("LCL_OBJECT_DTEL", body)


# Draft kök tablolarının etag/zaman damgası sütunları (RAP: total etag + etag master).
DRAFT_ETAG = [("LOCAL_LAST_CHANGED", "ABP_LOCINST_LASTCHANGE_TSTMPL", False),
              ("LAST_CHANGED", "ABP_LASTCHANGE_TSTMPL", False)]
DRAFT_ADMIN = (".INCLUDE", "SYCH_BDL_DRAFT_ADMIN_INC", False)
TABLES = {}  # tablo adı → alan listesi (draft tablosu üretimi için)


def tabl(name, text, fields, indexes=None):
    """fields: list of (fieldname, type, key?) ; type = data element name or 'CHAR(30)' / 'STRING' ...
    (".INCLUDE", yapı, False) → %ADMIN grubuyla yapı dahil etme (draft yönetim alanları)."""
    TABLES[name.upper()] = list(fields)
    body = "   <DD02V>\n" + _el("TABNAME", name, 4) + _el("DDLANGUAGE", "E", 4)
    body += _el("TABCLASS", "TRANSP", 4) + _el("CLIDEP", "X", 4) + _el("DDTEXT", text, 4)
    body += _el("MASTERLANG", "E", 4) + _el("CONTFLAG", "A", 4) + _el("EXCLASS", "1", 4)
    body += "   </DD02V>\n   <DD09L>\n" + _el("TABNAME", name, 4) + _el("AS4LOCAL", "A", 4)
    body += _el("TABKAT", "0", 4) + _el("TABART", "APPL1", 4) + _el("BUFALLOW", "N", 4)
    body += "   </DD09L>\n   <DD03P_TABLE>\n"
    for fname, ftype, key in fields:
        if fname == ".INCLUDE":
            body += "    <DD03P>\n" + _el("FIELDNAME", ".INCLUDE", 5) + _el("ADMINFIELD", "0", 5)
            body += _el("PRECFIELD", ftype.upper(), 5) + _el("MASK", "      S", 5)
            body += _el("DDTEXT", "Standard Include for Draft Administration (BDL Syntax Check)", 5)
            body += _el("COMPTYPE", "S", 5) + _el("GROUPNAME", "%ADMIN", 5) + "    </DD03P>\n"
            continue
        body += "    <DD03P>\n" + _el("FIELDNAME", fname.upper(), 5)
        if key:
            body += _el("KEYFLAG", "X", 5)
        if "(" in ftype or ftype in BUILTIN:
            base = ftype.split("(")[0]
            args = ftype[len(base) + 1:-1].split(",") if "(" in ftype else []
            ln = int(args[0]) if args else DEFAULT_LEN.get(base, 0)
            dec = int(args[1]) if len(args) > 1 else 0
            dt, it, il = BUILTIN[base]
            body += _el("ADMINFIELD", "0", 5) + _el("INTTYPE", it, 5) + _el("INTLEN", _n(il(ln)), 5)
            if key:
                body += _el("NOTNULL", "X", 5)
            body += _el("DATATYPE", dt, 5) + _el("LENG", _n(ln), 5)
            if dec:
                body += _el("DECIMALS", _n(dec), 5)
            body += _el("MASK", f"  {dt}", 5)
        else:
            body += _el("ROLLNAME", ftype.upper(), 5) + _el("ADMINFIELD", "0", 5)
            if key:
                body += _el("NOTNULL", "X", 5)
            body += _el("COMPTYPE", "E", 5)
        body += "    </DD03P>\n"
    body += "   </DD03P_TABLE>\n"
    if indexes:
        body += "   <DD12V>\n"
        for iname, _ in indexes:
            body += "    <DD12V>\n" + _el("SQLTAB", name, 5) + _el("INDEXNAME", iname, 5)
            body += _el("AS4LOCAL", "A", 5) + _el("DDLANGUAGE", "E", 5) + _el("DDTEXT", f"{name} {iname}", 5)
            body += "    </DD12V>\n"
        body += "   </DD12V>\n   <DD17V>\n"
        for iname, cols in indexes:
            for pos, col in enumerate(cols, 1):
                body += "    <DD17V>\n" + _el("SQLTAB", name, 5) + _el("INDEXNAME", iname, 5)
                body += _el("POSITION", _n(pos, 4), 5) + _el("AS4LOCAL", "A", 5) + _el("FIELDNAME", col.upper(), 5)
                body += "    </DD17V>\n"
        body += "   </DD17V>\n"
    return f"{name.lower()}.tabl.xml", _wrap("LCL_OBJECT_TABL", body)


def msag(name, text, messages):
    """messages: list of (no, en, tr, ru)"""
    body = "   <T100A>\n" + _el("ARBGB", name, 4) + _el("MASTERLANG", "E", 4) + _el("STEXT", text, 4) + "   </T100A>\n"
    body += "   <T100>\n"
    for no, en, *_ in messages:
        body += "    <T100>\n" + _el("SPRSL", "E", 5) + _el("ARBGB", name, 5) + _el("MSGNR", no, 5) + _el("TEXT", en, 5) + "    </T100>\n"
    body += "   </T100>\n   <T100_TEXTS>\n"
    for no, _en, tr, ru in messages:
        for lang, t in (("T", tr), ("R", ru)):
            body += "    <item>\n" + _el("SPRSL", lang, 5) + _el("MSGNR", no, 5) + _el("TEXT", t, 5) + "    </item>\n"
    body += "   </T100_TEXTS>\n"
    return f"{name.lower()}.msag.xml", _wrap("LCL_OBJECT_MSAG", body)


def enqu(name, text, table, fields, mode="E"):
    """Kilit nesnesi (ENQU): tek tablo; fields = [(alan, veri öğesi)] kilit argümanları (anahtar alanlar).
    SAP etkinleştirmede ENQUEUE_<name> / DEQUEUE_<name> fonksiyonlarını üretir."""
    body = "   <DD25V>\n" + _el("VIEWNAME", name, 4) + _el("AGGTYPE", "E", 4) + _el("ROOTTAB", table, 4)
    body += _el("DDLANGUAGE", "E", 4) + _el("DDTEXT", text, 4) + "   </DD25V>\n"
    body += "   <DD26E_TABLE>\n    <DD26E>\n" + _el("VIEWNAME", name, 5) + _el("TABNAME", table, 5)
    body += _el("TABPOS", "0001", 5) + _el("FORTABNAME", table, 5) + _el("ENQMODE", mode, 5)
    body += "    </DD26E>\n   </DD26E_TABLE>\n   <DD27P_TABLE>\n"
    for pos, (fname, rollname) in enumerate(fields, 1):
        body += "    <DD27P>\n" + _el("VIEWNAME", name, 5) + _el("OBJPOS", _n(pos, 4), 5)
        body += _el("VIEWFIELD", fname, 5) + _el("TABNAME", table, 5) + _el("FIELDNAME", fname, 5)
        body += _el("KEYFLAG", "X", 5) + _el("ROLLNAME", rollname, 5) + _el("ENQMODE", mode, 5)
        body += "    </DD27P>\n"
    body += "   </DD27P_TABLE>\n"
    return f"{name.lower()}.enqu.xml", _wrap("LCL_OBJECT_ENQU", body)


def clas_xml(name, text, category="00", tests=False):
    body = "   <VSEOCLASS>\n" + _el("CLSNAME", name, 4) + _el("LANGU", "E", 4) + _el("DESCRIPT", text, 4)
    if category != "00":
        body += _el("CATEGORY", category, 4)
    body += _el("STATE", "1", 4) + _el("CLSCCINCL", "X", 4) + _el("FIXPT", "X", 4) + _el("UNICODE", "X", 4)
    if tests:
        body += _el("WITH_UNIT_TESTS", "X", 4)
    body += "   </VSEOCLASS>\n"
    return f"{name.lower()}.clas.xml", _wrap("LCL_OBJECT_CLAS", body)


def intf_xml(name, text):
    body = "   <VSEOINTERF>\n" + _el("CLSNAME", name, 4) + _el("LANGU", "E", 4) + _el("DESCRIPT", text, 4)
    body += _el("EXPOSURE", "2", 4) + _el("STATE", "1", 4) + _el("UNICODE", "X", 4) + "   </VSEOINTERF>\n"
    return f"{name.lower()}.intf.xml", _wrap("LCL_OBJECT_INTF", body)


def ddls_xml(name, text, source_type="W"):
    """CDS kaynağı ayrı dosyadadır (<name>.ddls.asddls); bu yalnız başlık. W = view entity."""
    body = "   <DDLS>\n" + _el("DDLNAME", name.upper(), 4) + _el("DDLANGUAGE", "E", 4)
    body += _el("DDTEXT", text, 4) + _el("SOURCE_TYPE", source_type, 4) + "   </DDLS>\n"
    return f"{name.lower()}.ddls.xml", _wrap("LCL_OBJECT_DDLS", body)


def dcls_xml(name, text=""):
    """DCL kaynağı ayrı dosyadadır (<name>.dcls.asdcls)."""
    body = "   <DCLS>\n" + _el("DCLNAME", name.upper(), 4) + _el("DDLANGUAGE", "E", 4)
    body += _el("DDTEXT", text, 4) + "   </DCLS>\n"
    return f"{name.lower()}.dcls.xml", _wrap("LCL_OBJECT_DCLS", body)


def _aff_meta(tag, name, objtype, text):
    """BDEF/DDLX/SRVD gibi ADT nesnelerinin ortak başlığı."""
    return (f"   <{tag}>\n" + _el("NAME", name.upper(), 4) + _el("TYPE", objtype, 4)
            + _el("DESCRIPTION", text, 4) + _el("DESCRIPTION_TEXT_LIMIT", "60", 4)
            + _el("LANGUAGE", "EN", 4)
            # abapGit SRVD okuyucusu MASTER_LANGUAGE ister (yoksa "XML must contain MASTER_LANGUAGE").
            + (_el("MASTER_LANGUAGE", "EN", 4) if tag == "SRVD" else "") + f"   </{tag}>\n")


def bdef_xml(name, text):
    """Davranış tanımı; kaynak <name>.bdef.asbdef."""
    return f"{name.lower()}.bdef.xml", _wrap("LCL_OBJECT_BDEF", _aff_meta("BDEF", name, "BDEF/BDO", text))


def ddlx_xml(name, text):
    """Metadata uzantısı; kaynak <name>.ddlx.asddlxs."""
    # abapGit DDLX okuyucusu CL_DDLX_WB_OBJECT_DATA=>TY_OBJECT_DATA bekler: üst bilgi METADATA alt düğümünde
    # (düz yazılınca "The description is missing").
    meta = ("   <DDLX>\n    <METADATA>\n" + _el("NAME", name.upper(), 5) + _el("TYPE", "DDLX/EX", 5)
            + _el("DESCRIPTION", text, 5) + _el("DESCRIPTION_TEXT_LIMIT", "60", 5)
            + _el("LANGUAGE", "EN", 5) + "    </METADATA>\n   </DDLX>\n")
    return f"{name.lower()}.ddlx.xml", _wrap("LCL_OBJECT_DDLX", meta)


def suso(name, text, fields, actvts, oclss="AAAB"):
    """Yetki nesnesi. fields: en çok 10 alan adı; actvts: ACTVT değerleri."""
    body = "   <TOBJ>\n" + _el("OBJCT", name, 4)
    for i, f in enumerate(fields, 1):
        body += _el(f"FIEL{i}", f, 4)
    body += _el("OCLSS", oclss, 4) + "   </TOBJ>\n"
    body += "   <TOBJT>\n" + _el("LANGU", "E", 4) + _el("OBJECT", name, 4) + _el("TTEXT", text, 4) + "   </TOBJT>\n"
    body += "   <TOBJVORFLG>\n" + _el("OBJCT", name, 4) + "   </TOBJVORFLG>\n"
    body += "   <TACTZ>\n"
    for a in actvts:
        body += "    <TACTZ>\n" + _el("BROBJ", name, 5) + _el("ACTVT", a, 5) + "    </TACTZ>\n"
    body += "   </TACTZ>\n"
    return f"{name.lower()}.suso.xml", _wrap("LCL_OBJECT_SUSO", body)


def prog_xml(name, text, selection_texts=None):
    """Çalıştırılabilir rapor (SUBC 1). selection_texts: [(parametre, metin)]"""
    body = "   <PROGDIR>\n" + _el("NAME", name, 4) + _el("SUBC", "1", 4) + _el("RLOAD", "E", 4)
    body += _el("FIXPT", "X", 4) + _el("UCCHECK", "X", 4) + "   </PROGDIR>\n   <TPOOL>\n"
    body += "    <item>\n" + _el("ID", "R", 5) + _el("ENTRY", text, 5) + _el("LENGTH", str(len(text)), 5) + "    </item>\n"
    for key, t in selection_texts or []:
        body += "    <item>\n" + _el("ID", "S", 5) + _el("KEY", key, 5) + _el("ENTRY", "        " + t, 5)
        body += _el("LENGTH", str(8 + len(t)), 5) + "    </item>\n"
    body += "   </TPOOL>\n"
    return f"{name.lower()}.prog.xml", _wrap("LCL_OBJECT_PROG", body)


def srvb_xml(name, srvd, text):
    """Servis bağlaması: OData V4 - UI (BIND_TYPE_CATEGORY yazılmaz = 0, UI). Yayınlanmamış gelir."""
    return f"{name.lower()}.srvb.xml", _wrap("LCL_OBJECT_SRVB", (
        "   <SRVB>\n"
        "    <METADATA>\n"
        f"     <NAME>{name}</NAME>\n"
        "     <TYPE>SRVB/SVB</TYPE>\n"
        f"     <DESCRIPTION>{escape(text)}</DESCRIPTION>\n"
        "     <LANGUAGE>EN</LANGUAGE>\n"
        "     <MASTER_LANGUAGE>EN</MASTER_LANGUAGE>\n"
        "    </METADATA>\n"
        "    <CONTENT>\n"
        "     <BIND_TYPE_IMPL>\n"
        f"      <NAME>{name}</NAME>\n"
        "     </BIND_TYPE_IMPL>\n"
        "     <BIND_TYPE>ODATA</BIND_TYPE>\n"
        "     <BIND_TYPE_VERSION>V4</BIND_TYPE_VERSION>\n"
        "     <SERVICES>\n"
        "      <item>\n"
        f"       <SERVICE_NAME>{srvd}</SERVICE_NAME>\n"
        "       <SERVICE_CONTENT>\n"
        "        <item>\n"
        "         <SERVICE_VERSION>0001</SERVICE_VERSION>\n"
        "         <RELEASE_STATE>NOT_RELEASED</RELEASE_STATE>\n"
        "         <SRVD_REF>\n"
        f"          <URI>/sap/bc/adt/ddic/srvd/sources/{srvd.lower()}</URI>\n"
        "          <TYPE>SRVD/SRV</TYPE>\n"
        f"          <NAME>{srvd}</NAME>\n"
        "         </SRVD_REF>\n"
        "         <BIND_TYPE_DATA>\n"
        "          <CONTENT>\n"
        "           <ENCODING>base64</ENCODING>\n"
        "          </CONTENT>\n"
        "         </BIND_TYPE_DATA>\n"
        "        </item>\n"
        "       </SERVICE_CONTENT>\n"
        "      </item>\n"
        "     </SERVICES>\n"
        "    </CONTENT>\n"
        "    <CONTRACT>C1</CONTRACT>\n"
        "    <RELEASE_SUPPORTED>true</RELEASE_SUPPORTED>\n"
        "    <PUBLISHED>false</PUBLISHED>\n"
        "    <BINDING_CREATED>true</BINDING_CREATED>\n"
        "   </SRVB>\n"))


def raw(fname, content):
    """Elle yazılmış kaynak (ör. .ddls.asddls) — generator yalnız taşır."""
    return fname, content


from abap_wrap import wrap_text  # noqa: E402  (aynı klasör)


def main():
    for spec in sorted((ROOT / "tools" / "spec").glob("*.py")):
        mod_spec = importlib.util.spec_from_file_location(spec.stem, spec)
        mod = importlib.util.module_from_spec(mod_spec)
        mod_spec.loader.exec_module(mod)
        for folder, (fname, content) in mod.OBJECTS:
            out = SRC / folder / fname
            out.parent.mkdir(parents=True, exist_ok=True)
            if fname.endswith(".abap"):
                content = wrap_text(content)
            out.write_text(content, encoding="utf-8")
            print(out.relative_to(ROOT))


if __name__ == "__main__":
    main()
