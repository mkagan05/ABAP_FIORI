"""Yönetim uygulaması (ui/zdh.admin) için sahte OData V4 $metadata üretir.

Kaynak: tools/spec/t16_admin.py (aynı Ent tanımları DDLX'i de üretir), bu yüzden sahte servisteki
UI ek açıklamaları (LineItem, Identification, Facets, SelectionFields, HeaderInfo, ValueList) gerçek
servisle aynı kurallardan gelir. Tipler tablo tanımı okunmadan ad kurallarıyla tahmin edilir; gerçek
$metadata ile karşılaştırma checkpoint C'dedir.

Çalıştırma: python3 tools/mock_admin_csdl.py
"""
import importlib.util
import re
import pathlib
from xml.sax.saxutils import escape

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "ui" / "zdh.admin" / "webapp" / "localService" / "metadata.xml"
NS = "com.sap.gateway.srvd.zui_dh_main.v0001"

GUID = {"OrgId", "ParentId", "RoleId", "TplId", "FolderId", "DefaultFolder", "DocId", "LogId", "ObjId", "RuleId"}
BOOL = {"Active", "Kvkk", "Required", "Searchable", "Facet", "InclSub", "Inherit", "Locked", "Allowed",
        # M7c belge türü ve şablon
        "HoldAllowed", "MuteAssign", "MuteSla", "NotifRet90", "DynAuth", "SapMatch"}
# ConfLevel/ConfDefault burada yok: conf_level NUMC(1) olduğundan OData'da Edm.String'dir (NUM1 dışında).
NUM1 = {"ConfLevel", "ConfDefault"}
INT = {"Flen", "Seq", "RetentionMonths", "VerNo", "Value", "StepNo", "ItemCount",
       # M7b sistem ekranları
       "Ms", "LastMs", "DiskPct", "Sort", "Docs", "Doctypes", "DaysLeft", "Ok", "Warn", "Fail",
       # M7c
       "MaxMb", "MaxVersions", "FolderCount", "IssueLevel"}
INT64 = {"Bytes"}
DEC = {"Growth"}
TS = {"Ts", "LocalLastChanged", "LastChanged", "LockedAt", "LastTestAt", "TrashedAt", "PublishedAt"}
DATE = {"ValidFrom", "ValidTo", "LastLogon", "CertTo"}
# Eylem parametreleri ve sonuçları (abstract entity → alanlar)
ABSTRACT = {"ZA_DH_LockReason": ["Reason"], "ZA_DH_Count": ["ItemCount"],
            "ZA_DH_TestSum": ["Ok", "Warn", "Fail"], "ZA_DH_TestResult": ["Outcome", "Ms", "Message"],
            # M7c
            "ZA_DH_SapObj": ["SapObj", "Doctype"], "ZA_DH_FieldSug": ["Fieldname", "Ftype", "Flen", "SapSrc"],
            "ZA_DH_TplIssue": ["IssueLevel", "Message"]}

# Yalnız okunur günlükler (t16_admin.py'deki döngüyle aynı alanlar)
LOGS = [
    ("Audit", ["LogId", "Ts", "Uname", "ObjType", "ObjId", "Action", "Detail"]),
    ("AccessLog", ["LogId", "Ts", "Uname", "DocId", "VerNo", "Action", "Channel", "Ip"]),
    ("IntLog", ["LogId", "Ts", "Code", "Op", "Ms", "Outcome", "Msg", "ServerId"]),
    ("AuditEvent", ["LogId", "Ts", "Uname", "Code", "Action", "ObjType", "ObjId", "Target", "Channel", "Ip"]),
]
# Salt okunur özel varlıklar (ZCL_DH_Q_SYS): ad, anahtarlar, alanlar
QUERIES = [
    ("RepoStat", ["RepoId"], ["RepoId", "Descr", "ServerId", "SecMode", "ServerStatus", "Docs", "Bytes", "Growth", "Doctypes"]),
    ("RepoMonth", ["ServerId", "YearMonth"], ["ServerId", "YearMonth", "Bytes"]),
    ("Trash", ["DocId"], ["DocId", "Title", "Doctype", "TrashedBy", "TrashedAt", "DaysLeft"]),
]


def edm(name, entity=""):
    # CabinetLevel.Doctypes virgüllü tür listesi (STRING); RepoStat.Doctypes sayım.
    if entity == "CabinetLevel" and name == "Doctypes":
        return 'Type="Edm.String"'
    if name in NUM1:
        return 'Type="Edm.String" MaxLength="1"'
    if name in GUID:
        return 'Type="Edm.Guid"'
    if name in BOOL:
        return 'Type="Edm.Boolean"'
    if name in INT:
        return 'Type="Edm.Int32"'
    if name in INT64:
        return 'Type="Edm.Int64"'
    if name in DEC:
        return 'Type="Edm.Decimal" Precision="10" Scale="2"'
    if name in TS:
        return 'Type="Edm.DateTimeOffset" Precision="7"'
    if name in DATE:
        return 'Type="Edm.Date"'
    return 'Type="Edm.String" MaxLength="255"'


CUSTOM = []   # özel varlıklar (t24 CUSTOM)
ADMIN_BOS = []


def load_spec():
    # t16 draft tablolarını üretirken önceki spec'lerin tablo tanımlarına bakar: hepsi sırayla yüklenir.
    admin = None
    for path in sorted((ROOT / "tools" / "spec").glob("*.py")):
        spec = importlib.util.spec_from_file_location(path.stem, path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        if hasattr(mod, "EXPOSE") and hasattr(mod, "BOS"):
            admin = mod   # yönetim BO'larını tanımlayan spec (t16)
        if hasattr(mod, "CUSTOM"):
            CUSTOM.extend(mod.CUSTOM)
        if hasattr(mod, "ADMIN_BOS"):
            ADMIN_BOS.extend(mod.ADMIN_BOS)   # başka spec'lerde tanımlı yönetim BO'ları (M8: MailRule)
    return admin


DRAFT_PROPS = ('<Property Name="HasActiveEntity" Type="Edm.Boolean" Nullable="false"/>'
               '<Property Name="HasDraftEntity" Type="Edm.Boolean" Nullable="false"/>')


def draft_navs(tname):
    return (f'<NavigationProperty Name="DraftAdministrativeData" Type="{NS}.DraftAdministrativeDataType" ContainsTarget="true"/>'
            f'<NavigationProperty Name="SiblingEntity" Type="{NS}.{tname}"/>')


def bo_actions(ent, tname):
    """extra_bdef'teki eylemler: action / static action / factory action (sahte servis için)."""
    out = []
    for line in ent.extra_bdef.splitlines():
        # Statik işlev (M7c suggestFields): koleksiyon döner, parametreler URL'de.
        f = re.match(r"\s*static function (\w+)(?: parameter (\w+))? result \[0\.\.\*\] (\w+)", line)
        if f:
            name, param, res = f.groups()
            params = "".join(f'<Parameter Name="{n}" {edm(n)}/>' for n in ABSTRACT.get(param, []))
            out.append(f'<Function Name="{name}" IsBound="true"><Parameter Name="_it" Type="Collection({NS}.{tname})" '
                       f'Nullable="false"/>{params}<ReturnType Type="Collection({NS}.{res}Type)" Nullable="false"/>'
                       f'</Function>')
            continue
        m = re.match(r"\s*(static |factory )?action (\w+)(?: parameter (\w+))?(?: result \[(1|0\.\.\*)\] (\$self|\w+))?",
                     line)
        if not m:
            continue
        kind, name, param, card, res = m.groups()
        bind = f"Collection({NS}.{tname})" if kind == "static " else f"{NS}.{tname}"
        params = "".join(f'<Parameter Name="{n}" {edm(n)}/>' for n in ABSTRACT.get(param, []))
        if kind == "factory " or res == "$self":
            ret = f'<ReturnType Type="{NS}.{tname}" Nullable="false"/>'
        elif res and card == "0..*":
            ret = f'<ReturnType Type="Collection({NS}.{res}Type)" Nullable="false"/>'
        elif res:
            ret = f'<ReturnType Type="{NS}.{res}Type"/>'
        else:
            ret = ""
        path = ' EntitySetPath="_it"' if ret and res in ("$self", None) and kind != "static " else ""
        out.append(f'<Action Name="{name}" IsBound="true"{path}><Parameter Name="_it" Type="{bind}" Nullable="false"/>'
                   f'{params}{ret}</Action>')
    return out


def draft_actions(tname, root):
    acts = ["Prepare"] + (["Edit", "Activate"] if root else [])
    out = []
    for a in acts:
        extra = '<Parameter Name="PreserveChanges" Type="Edm.Boolean"/>' if a == "Edit" else ""
        out.append(f'<Action Name="{a}" IsBound="true" EntitySetPath="_it">'
                   f'<Parameter Name="_it" Type="{NS}.{tname}" Nullable="false"/>{extra}'
                   f'<ReturnType Type="{NS}.{tname}" Nullable="false"/></Action>')
    return out


DRAFT_ADMIN_TYPE = (
    '<EntityType Name="DraftAdministrativeDataType"><Key><PropertyRef Name="DraftUUID"/></Key>'
    '<Property Name="DraftUUID" Type="Edm.Guid" Nullable="false"/>'
    '<Property Name="CreationDateTime" Type="Edm.DateTimeOffset" Precision="7"/>'
    '<Property Name="CreatedByUser" Type="Edm.String" MaxLength="12"/>'
    '<Property Name="DraftIsCreatedByMe" Type="Edm.Boolean"/>'
    '<Property Name="LastChangeDateTime" Type="Edm.DateTimeOffset" Precision="7"/>'
    '<Property Name="LastChangedByUser" Type="Edm.String" MaxLength="12"/>'
    '<Property Name="InProcessByUser" Type="Edm.String" MaxLength="12"/>'
    '<Property Name="DraftIsProcessedByMe" Type="Edm.Boolean"/></EntityType>')


def main():
    mod = load_spec()
    sets = {v: n for v, n in mod.EXPOSE}
    bos = [b for b in mod.BOS if b.folder == "admin"] + ADMIN_BOS
    types, container, annos = [DRAFT_ADMIN_TYPE], [], []
    for aname, afields in ABSTRACT.items():
        types.append(f'<ComplexType Name="{aname}Type">'
                     + "".join(f'<Property Name="{n}" {edm(n)}/>' for n in afields) + '</ComplexType>')

    def set_of(ent):
        return sets[ent.name("C")]

    def record_fields(names):
        return "".join(
            f'<Record Type="UI.DataField"><PropertyValue Property="Value" Path="{n}"/></Record>' for n in names)

    for bo in bos:
        root = bo.root
        for ent, is_root in [(root, True)] + [(c, False) for c in bo.children]:
            sname = set_of(ent)
            tname = sname + "Type"
            names = [n for _, n in ent.fields]
            keys = [ent.cds(k) for k in ent.keys]
            extra = [x.split(" as ")[-1].strip() for x in ent.proj_extra_fields]
            props = "".join(
                f'<Property Name="{n}" {edm(n, sname)}{" Nullable=\"false\"" if n in keys else ""}/>' for n in names + extra)
            types.extend(bo_actions(ent, tname))
            navs, bindings = "", ""
            if bo.draft:
                props += ('<Property Name="IsActiveEntity" Type="Edm.Boolean" Nullable="false" DefaultValue="true"/>'
                          + DRAFT_PROPS)
                navs += draft_navs(tname)
                bindings += f'<NavigationPropertyBinding Path="SiblingEntity" Target="{sname}"/>'
                types.extend(draft_actions(tname, is_root))
                draft_term = (
                    f'<Annotation Term="Common.DraftRoot"><Record>'
                    f'<PropertyValue Property="ActivationAction" String="{NS}.Activate"/>'
                    f'<PropertyValue Property="EditAction" String="{NS}.Edit"/>'
                    f'<PropertyValue Property="PreparationAction" String="{NS}.Prepare"/></Record></Annotation>'
                    if is_root else
                    f'<Annotation Term="Common.DraftNode"><Record>'
                    f'<PropertyValue Property="PreparationAction" String="{NS}.Prepare"/></Record></Annotation>')
                annos.append(f'<Annotations Target="SAP__self.Container/{sname}">{draft_term}</Annotations>')
            if is_root:
                for c in bo.children:
                    navs += (f'<NavigationProperty Name="_{c.alias}" Type="Collection({NS}.{set_of(c)}Type)" '
                             f'Partner="_{root.alias}"/>')
                    bindings += f'<NavigationPropertyBinding Path="_{c.alias}" Target="{set_of(c)}"/>'
            else:
                constraints = "".join(
                    f'<ReferentialConstraint Property="{root.cds(k)}" ReferencedProperty="{root.cds(k)}"/>'
                    for k in root.keys)
                if bo.draft:
                    constraints += '<ReferentialConstraint Property="IsActiveEntity" ReferencedProperty="IsActiveEntity"/>'
                navs += (f'<NavigationProperty Name="_{root.alias}" Type="{NS}.{set_of(root)}Type" Nullable="false" '
                         f'Partner="_{ent.alias}">{constraints}</NavigationProperty>')
                bindings += f'<NavigationPropertyBinding Path="_{root.alias}" Target="{set_of(root)}"/>'
            types.append(f'<EntityType Name="{tname}"><Key>'
                         + "".join(f'<PropertyRef Name="{k}"/>' for k in keys + (["IsActiveEntity"] if bo.draft else []))
                         + f"</Key>{props}{navs}</EntityType>")
            container.append(f'<EntitySet Name="{sname}" EntityType="{NS}.{tname}">{bindings}</EntitySet>')

            # UI: gen.py _ddlx ile aynı kurallar
            parent_keys = [root.cds(k) for k in root.keys] if not is_root else []
            uuid_name = ent.cds(ent.uuid_key) if ent.uuid_key else None
            shown = [n for n in names if n != uuid_name and n not in parent_keys and n not in ent.hidden]
            title = ent.title or next((n for c, n in ent.fields if c not in ent.keys), ent.fields[0][1])
            facets = ('<Record Type="UI.ReferenceFacet"><PropertyValue Property="ID" String="General"/>'
                      '<PropertyValue Property="Label" String="General"/>'
                      '<PropertyValue Property="Target" AnnotationPath="@UI.Identification"/></Record>')
            if is_root:
                for c in bo.children:
                    facets += (f'<Record Type="UI.ReferenceFacet"><PropertyValue Property="ID" String="{c.alias}"/>'
                               f'<PropertyValue Property="Label" String="{escape(c.label)}"/>'
                               f'<PropertyValue Property="Target" AnnotationPath="_{c.alias}/@UI.LineItem"/></Record>')
            sel = "".join(f"<PropertyPath>{k}</PropertyPath>" for k in keys if k != uuid_name) if is_root else ""
            annos.append(
                f'<Annotations Target="SAP__self.{tname}">'
                f'<Annotation Term="UI.HeaderInfo"><Record>'
                f'<PropertyValue Property="TypeName" String="{escape(ent.label)}"/>'
                f'<PropertyValue Property="TypeNamePlural" String="{escape(ent.label)}"/>'
                f'<PropertyValue Property="Title"><Record Type="UI.DataField"><PropertyValue Property="Value" Path="{title}"/></Record></PropertyValue>'
                f'</Record></Annotation>'
                f'<Annotation Term="UI.LineItem"><Collection>{record_fields(shown)}</Collection></Annotation>'
                f'<Annotation Term="UI.Identification"><Collection>{record_fields(shown)}</Collection></Annotation>'
                f'<Annotation Term="UI.Facets"><Collection>{facets}</Collection></Annotation>'
                + (f'<Annotation Term="UI.SelectionFields"><Collection>{sel}</Collection></Annotation>' if sel else "")
                + "</Annotations>")
            for n in names:
                # Gerçek serviste etiket veri öğesinden gelir; sahte serviste CDS adını bölerek yaklaşırız.
                label = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", n)
                annos.append(f'<Annotations Target="SAP__self.{tname}/{n}"><Annotation Term="Common.Label" String="{label}"/></Annotations>')
                if n == uuid_name or n in parent_keys or n in ent.hidden:
                    annos.append(f'<Annotations Target="SAP__self.{tname}/{n}"><Annotation Term="UI.Hidden"/></Annotations>')
                if n in ent.value_helps:
                    vh_entity, vh_element = ent.value_helps[n]
                    annos.append(
                        f'<Annotations Target="SAP__self.{tname}/{n}"><Annotation Term="Common.ValueList"><Record>'
                        f'<PropertyValue Property="CollectionPath" String="{sets[vh_entity]}"/>'
                        f'<PropertyValue Property="Parameters"><Collection>'
                        f'<Record Type="Common.ValueListParameterInOut"><PropertyValue Property="LocalDataProperty" PropertyPath="{n}"/>'
                        f'<PropertyValue Property="ValueListProperty" String="{vh_element}"/></Record>'
                        f'</Collection></PropertyValue></Record></Annotation></Annotations>')

    for cname, _label, _comment, cfields in CUSTOM:
        name = sets[cname]
        tname = name + "Type"
        ckeys = [f for f, _t, k in cfields if k]
        props = "".join(f'<Property Name="{f}" {edm(f)}{" Nullable=\"false\"" if k else ""}/>' for f, _t, k in cfields)
        types.append(f'<EntityType Name="{tname}"><Key>' + "".join(f'<PropertyRef Name="{k}"/>' for k in ckeys)
                     + f"</Key>{props}</EntityType>")
        container.append(f'<EntitySet Name="{name}" EntityType="{NS}.{tname}"/>')

    for name, fields in LOGS:
        tname = name + "Type"
        props = "".join(f'<Property Name="{n}" {edm(n)}{" Nullable=\"false\"" if n == "LogId" else ""}/>' for n in fields)
        types.append(f'<EntityType Name="{tname}"><Key><PropertyRef Name="LogId"/></Key>{props}</EntityType>')
        container.append(f'<EntitySet Name="{name}" EntityType="{NS}.{tname}"/>')
        shown = [n for n in fields if n != "LogId"]
        annos.append(
            f'<Annotations Target="SAP__self.{tname}">'
            f'<Annotation Term="UI.LineItem"><Collection>{record_fields(shown)}</Collection></Annotation>'
            f'<Annotation Term="UI.SelectionFields"><Collection>'
            + "".join(f"<PropertyPath>{n}</PropertyPath>" for n in shown)
            + '</Collection></Annotation>'
            f'<Annotation Term="UI.PresentationVariant"><Record><PropertyValue Property="SortOrder"><Collection>'
            f'<Record Type="Common.SortOrderType"><PropertyValue Property="Property" PropertyPath="Ts"/>'
            f'<PropertyValue Property="Descending" Bool="true"/></Record></Collection></PropertyValue>'
            f'<PropertyValue Property="Visualizations"><Collection><AnnotationPath>@UI.LineItem</AnnotationPath></Collection></PropertyValue>'
            f'</Record></Annotation></Annotations>'
            f'<Annotations Target="SAP__self.Container/{name}">'
            f'<Annotation Term="Capabilities.InsertRestrictions"><Record><PropertyValue Property="Insertable" Bool="false"/></Record></Annotation>'
            f'<Annotation Term="Capabilities.UpdateRestrictions"><Record><PropertyValue Property="Updatable" Bool="false"/></Record></Annotation>'
            f'<Annotation Term="Capabilities.DeleteRestrictions"><Record><PropertyValue Property="Deletable" Bool="false"/></Record></Annotation>'
            f'</Annotations>')

    for name, qkeys, fields in QUERIES:
        tname = name + "Type"
        props = "".join(f'<Property Name="{n}" {edm(n)}{" Nullable=\"false\"" if n in qkeys else ""}/>' for n in fields)
        types.append(f'<EntityType Name="{tname}"><Key>' + "".join(f'<PropertyRef Name="{k}"/>' for k in qkeys)
                     + f"</Key>{props}</EntityType>")
        container.append(f'<EntitySet Name="{name}" EntityType="{NS}.{tname}"/>')

    xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- Üretildi: tools/mock_admin_csdl.py (elle düzenlemeyin). Yalnız yerel test. -->\n'
        '<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n'
        '<edmx:Reference Uri="https://sap.github.io/odata-vocabularies/vocabularies/Common.xml"><edmx:Include Namespace="com.sap.vocabularies.Common.v1" Alias="Common"/></edmx:Reference>\n'
        '<edmx:Reference Uri="https://sap.github.io/odata-vocabularies/vocabularies/UI.xml"><edmx:Include Namespace="com.sap.vocabularies.UI.v1" Alias="UI"/></edmx:Reference>\n'
        '<edmx:Reference Uri="https://oasis-tcs.github.io/odata-vocabularies/vocabularies/Org.OData.Capabilities.V1.xml"><edmx:Include Namespace="Org.OData.Capabilities.V1" Alias="Capabilities"/></edmx:Reference>\n'
        f'<edmx:DataServices><Schema Namespace="{NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n'
        + "\n".join(types)
        + '\n<EntityContainer Name="Container">\n' + "\n".join(container) + "\n</EntityContainer>\n"
        + "\n".join(annos)
        + "\n</Schema></edmx:DataServices></edmx:Edmx>\n")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(xml, encoding="utf-8")
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
