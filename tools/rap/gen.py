"""Basit RAP iş nesneleri için kaynak üretici (yönetim tabloları).

Bir BO = kök varlık + 0..n doğrudan alt varlık. Her biri için:
ZR_ (arayüz) ve ZC_ (tüketim) CDS'leri, temel ve projeksiyon BDEF'leri, DDLX,
davranış havuzu (genel yetki + spec'teki ek yöntemler + isteğe bağlı unmanaged save).
Üretilen dosyalar commitlenir; elle düzeltilmez, spec değiştirilip yeniden üretilir.
"""
from dataclasses import dataclass, field
from typing import List, Optional, Tuple

import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
import re
import abapgit_gen  # noqa: E402
from abapgit_gen import ddls_xml, bdef_xml, ddlx_xml, clas_xml, raw, dcls_xml, tabl, DRAFT_ADMIN  # noqa: E402

ETAG_FIELDS = [("local_last_changed", "LocalLastChanged"), ("last_changed", "LastChanged")]
DRAFT_ACTIONS = ["Edit", "Activate", "Discard", "Resume", "Prepare"]


@dataclass
class Ent:
    view: str                      # ör. DocTypeField  → ZR_DH_DocTypeField / ZC_DH_DocTypeField
    alias: str                     # BDEF takma adı
    table: str
    fields: List[Tuple[str, str]]  # (sütun, CDS adı)
    keys: List[str]                # anahtar sütunlar
    label: str
    uuid_key: Optional[str] = None  # yönetilen UUID numaralandırma (sütun)
    readonly: List[str] = field(default_factory=list)       # CDS adları
    readonly_update: List[str] = field(default_factory=list)  # CDS adları (anahtar dışı)
    ops: str = "update; delete;"
    extra_bdef: str = ""
    hidden: List[str] = field(default_factory=list)
    title: str = ""                 # UI.headerInfo başlığı (CDS adı); boşsa ilk anahtar dışı alan
    value_helps: dict = field(default_factory=dict)  # CDS adı → (değer yardımı varlığı, öğe)
    # Ek ilişkiler: (ZR'de "association ..." satırı, açılan öğe adı); ZC aynen açar (DCL ve adlar için).
    assocs: List[Tuple[str, str]] = field(default_factory=list)
    # ZC'de ek öğeler (ör. "_User.Name as UserName"); ZR'de karşılığı yok.
    proj_extra_fields: List[str] = field(default_factory=list)
    # Hesaplanan salt okunur öğeler: (CDS ifadesi, ad); ZR'de "ifade as ad", ZC'de ad; eşlemede yok.
    calc_fields: List[Tuple[str, str]] = field(default_factory=list)

    def name(self, cat): return f"Z{cat}_DH_{self.view}"
    def cds(self, col): return dict(self.fields)[col]


@dataclass
class Bo:
    root: Ent
    children: List[Ent]
    folder: str
    pool: str                       # davranış havuzu sınıfı
    auth: str = "admin"             # admin | self
    unmanaged: bool = False
    after_save: str = ""            # unmanaged save sonunda çalışan ABAP
    root_ops: str = "create; update; delete;"
    proj_extra: str = ""            # projeksiyon BDEF'ine kök için ek satırlar
    handler_defs: str = ""          # kök işleyici sınıfına ek yöntem tanımları
    handler_impls: str = ""
    child_handlers: str = ""        # tam local sınıflar (tanım + uygulama)
    auth_actions: List[str] = field(default_factory=list)
    dcl: str = ""                   # ZC kökü için DCL koşulu (boşsa #NOT_REQUIRED)
    child_dcl: bool = False         # aynı koşul alt varlıklara da (yalnız alan içermeyen koşul)
    draft: bool = False             # RAP draft (FE V4 Düzenle düğmesi için gerekli)
    audit: bool = True              # yönetim değişikliklerini ZDH_AUDIT'e (CFG) yaz
    audit_type: str = "CFG"         # denetim satırının nesne türü (M7b: USERROLE rol atamasını ayırır)
    instance_auth: bool = False     # authorization master ( global, instance ); yöntem handler_defs/impls'te
    saver: str = ""                 # ek kaydetme (with additional save): save_modified gövdesi (audit=False ile)

    def __post_init__(self):
        if self.draft:
            # Kök tabloda DRAFT_ETAG sütunları olmalı; CDS'te salt okunur ve gizli.
            self.root.fields = self.root.fields + [f for f in ETAG_FIELDS if f not in self.root.fields]
            self.root.readonly = self.root.readonly + [n for _, n in ETAG_FIELDS if n not in self.root.readonly]
            self.root.hidden = self.root.hidden + [n for _, n in ETAG_FIELDS if n not in self.root.hidden]


def draft_table(e: Ent) -> str:
    return f"{e.table}_d"


def _draft_tabl(e: Ent):
    """Draft tablosu: CDS öğe adlarıyla aynı alanlar + %ADMIN (SYCH_BDL_DRAFT_ADMIN_INC)."""
    active = {f[0].upper(): f[1] for f in abapgit_gen.TABLES[e.table.upper()]}
    fields = [("CLIENT", "MANDT", True)]
    fields += [(name.upper(), active[col.upper()], col in e.keys) for col, name in e.fields]
    fields.append(DRAFT_ADMIN)
    return tabl(draft_table(e).upper(), f"Draft: {e.label}"[:60], fields)


def _validations(e: Ent) -> List[str]:
    return re.findall(r"validation\s+(\w+)", e.extra_bdef)


def _r_view(bo: Bo, e: Ent, is_root: bool) -> str:
    rname = e.name("R")
    # 7.57: işlemsel projeksiyonun rolü yalnız devralır; koşul temel (R) görünümün rolündedir.
    check = "#CHECK" if bo.dcl and (is_root or bo.child_dcl) else "#NOT_REQUIRED"
    lines = [f"@AccessControl.authorizationCheck: {check}", f"@EndUserText.label: '{e.label}'"]
    if is_root:
        lines.append(f"define root view entity {rname}")
        lines.append(f"  as select from {e.table}")
        for c in bo.children:
            lines.append(f"  composition [0..*] of {c.name('R')} as _{c.alias}")
        lines += [f"  {a}" for a, _ in e.assocs]
    else:
        r = bo.root
        on = " and ".join(f"$projection.{r.cds(k)} = _{r.alias}.{r.cds(k)}" for k in r.keys)
        lines.append(f"define view entity {rname}")
        lines.append(f"  as select from {e.table}")
        lines.append(f"  association to parent {r.name('R')} as _{r.alias} on {on}")
        lines += [f"  {a}" for a, _ in e.assocs]
    lines.append("{")
    body = []
    sem = {"local_last_changed": "@Semantics.systemDateTime.localInstanceLastChangedAt: true",
           "last_changed": "@Semantics.systemDateTime.lastChangedAt: true"}
    for col, name in e.fields:
        pre = f"      {sem[col]}\n" if is_root and bo.draft and col in sem else ""
        body.append(f"{pre}  {'key ' if col in e.keys else '    '}{col:<18} as {name}")
    body += [f"      {expr} as {name}" for expr, name in e.calc_fields]
    assocs = [f"_{c.alias}" for c in bo.children] if is_root else [f"_{bo.root.alias}"]
    body += [f"      {a}" for a in assocs + [n for _, n in e.assocs]]
    lines.append(",\n".join(body))
    lines.append("}")
    return "\n".join(lines) + "\n"


def _c_view(bo: Bo, e: Ent, is_root: bool) -> str:
    check = "#MANDATORY" if bo.dcl and (is_root or bo.child_dcl) else "#NOT_REQUIRED"
    lines = [f"@AccessControl.authorizationCheck: {check}", f"@EndUserText.label: '{e.label}'",
             "@Metadata.allowExtensions: true"]
    if is_root:
        lines += [f"define root view entity {e.name('C')}", "  provider contract transactional_query",
                  f"  as projection on {e.name('R')}"]
    else:
        lines += [f"define view entity {e.name('C')}", f"  as projection on {e.name('R')}"]
    lines.append("{")
    body = [f"  {'key ' if col in e.keys else '    '}{name}" for col, name in e.fields]
    body += [f"      {name}" for _, name in e.calc_fields]
    body += [f"      {x}" for x in e.proj_extra_fields] + [f"      {n}" for _, n in e.assocs]
    if is_root:
        body += [f"      _{c.alias} : redirected to composition child {c.name('C')}" for c in bo.children]
    else:
        body.append(f"      _{bo.root.alias} : redirected to parent {bo.root.name('C')}")
    lines.append(",\n".join(body))
    lines.append("}")
    return "\n".join(lines) + "\n"


def _field_rules(e: Ent, parent: Optional[Ent]) -> List[str]:
    out = []
    if e.uuid_key:
        out.append(f"  field ( numbering : managed, readonly ) {e.cds(e.uuid_key)};")
    parent_keys = [parent.cds(k) for k in parent.keys] if parent else []
    own_keys = [e.cds(k) for k in e.keys if k != e.uuid_key and e.cds(k) not in parent_keys]
    if parent_keys:
        out.append(f"  field ( readonly ) {', '.join(parent_keys + e.readonly)};")
    elif e.readonly:
        out.append(f"  field ( readonly ) {', '.join(e.readonly)};")
    if own_keys:
        out.append(f"  field ( mandatory : create, readonly : update ) {', '.join(own_keys)};")
    if e.readonly_update:
        out.append(f"  field ( readonly : update ) {', '.join(e.readonly_update)};")
    return out


def _mapping(e: Ent) -> str:
    rows = "\n".join(f"      {name:<16} = {col};" for col, name in e.fields)
    return f"  mapping for {e.table}\n    {{\n{rows}\n    }}"


def _bdef(bo: Bo) -> str:
    r = bo.root
    out = [f"managed implementation in class {bo.pool.lower()} unique;", "strict ( 2 );"]
    if bo.draft:
        out.append("with draft;")
    out.append("")
    out.append(f"define behavior for {r.name('R')} alias {r.alias}")
    out.append("with unmanaged save" if bo.unmanaged else f"persistent table {r.table}")
    if (bo.audit or bo.saver) and not bo.unmanaged:
        out.append("with additional save")
    if bo.draft:
        out += [f"draft table {draft_table(r)}", "lock master total etag LastChanged",
                "authorization master ( global, instance )" if bo.instance_auth else "authorization master ( global )",
                "etag master LocalLastChanged", "{"]
    else:
        out += ["lock master",
                "authorization master ( global, instance )" if bo.instance_auth else "authorization master ( global )", "{"]
    out += [f"  {op.strip()};" for op in bo.root_ops.split(";") if op.strip()]
    out.append("")
    out += _field_rules(r, None)
    wd = " with draft;" if bo.draft else ""
    for c in bo.children:
        out.append(f"  association _{c.alias} {{ create;{wd} }}")
    if r.extra_bdef:
        out.append(r.extra_bdef.rstrip())
    if bo.draft:
        out.append("")
        out += ["  draft action Edit;", "  draft action Activate;", "  draft action Discard;",
                "  draft action Resume;"]
        vals = _validations(r) + [f"{c.alias}~{v}" for c in bo.children for v in _validations(c)]
        out.append("  draft determine action Prepare" + (" { " + " ".join(f"validation {v};" for v in vals) + " }" if vals else ";"))
    out.append("")
    out.append(_mapping(r))
    out.append("}")
    for c in bo.children:
        out += ["", f"define behavior for {c.name('R')} alias {c.alias}"]
        out.append("with unmanaged save" if bo.unmanaged else f"persistent table {c.table}")
        if bo.audit and not bo.unmanaged:
            out.append("with additional save")
        if bo.draft:
            out.append(f"draft table {draft_table(c)}")
        out += [f"lock dependent by _{r.alias}", f"authorization dependent by _{r.alias}"]
        if bo.draft:
            out.append(f"etag dependent by _{r.alias}")
        out.append("{")
        out += [f"  {op.strip()};" for op in c.ops.split(";") if op.strip()]
        out.append("")
        out += _field_rules(c, r)
        out.append(f"  association _{r.alias} {{ with draft; }}" if bo.draft else f"  association _{r.alias};")
        if c.extra_bdef:
            out.append(c.extra_bdef.rstrip())
        out.append("")
        out.append(_mapping(c))
        out.append("}")
    return "\n".join(out) + "\n"


def _proj_bdef(bo: Bo) -> str:
    r = bo.root
    out = ["projection;", "strict ( 2 );"] + (["use draft;"] if bo.draft else [])
    out += ["", f"define behavior for {r.name('C')} alias {r.alias}", "{"]
    out += [f"  use {op.split('(')[0].strip()};" for op in bo.root_ops.split(";") if op.strip() and not op.strip().startswith("internal")]
    if bo.draft:
        out += [f"  use action {a};" for a in DRAFT_ACTIONS]
    if bo.proj_extra:
        out.append(bo.proj_extra.rstrip())
    wd = " with draft;" if bo.draft else ""
    for c in bo.children:
        out.append(f"  use association _{c.alias} {{ create;{wd} }}")
    out.append("}")
    for c in bo.children:
        out += ["", f"define behavior for {c.name('C')} alias {c.alias}", "{"]
        out += [f"  use {op.split('(')[0].strip()};" for op in c.ops.split(";") if op.strip() and not op.strip().startswith("internal")]
        out.append(f"  use association _{r.alias} {{ with draft; }}" if bo.draft else f"  use association _{r.alias};")
        out.append("}")
    return "\n".join(out) + "\n"


def _ddlx(bo: Bo, e: Ent, is_root: bool) -> str:
    title = e.title or next((n for c, n in e.fields if c not in e.keys), e.fields[0][1])
    lines = ["@Metadata.layer: #CORE",
             f"@UI.headerInfo: {{ typeName: '{e.label}', typeNamePlural: '{e.label}', "
             f"title: {{ value: '{title}' }} }}",
             f"annotate entity {e.name('C')} with", "{"]
    facets = ["    { id: 'General', purpose: #STANDARD, type: #IDENTIFICATION_REFERENCE, label: 'General', position: 10 }"]
    if is_root:
        for i, c in enumerate(bo.children, 2):
            facets.append(f"    {{ id: '{c.alias}', purpose: #STANDARD, type: #LINEITEM_REFERENCE, "
                          f"label: '{c.label}', position: {i * 10}, targetElement: '_{c.alias}' }}")
    first = True
    pos = 10
    parent_keys = [bo.root.cds(k) for k in bo.root.keys] if not is_root else []
    for col, name in e.fields:
        ann = []
        if first:
            ann.append("  @UI.facet: [\n" + ",\n".join(facets) + "\n  ]")
            first = False
        if name in e.value_helps:
            vh_entity, vh_element = e.value_helps[name]
            ann.append(f"  @Consumption.valueHelpDefinition: [{{ entity: {{ name: '{vh_entity}', element: '{vh_element}' }} }}]")
        if col == e.uuid_key or name in parent_keys or name in e.hidden:
            ann.append("  @UI.hidden: true")
        else:
            sel = f", selectionField: [{{ position: {pos} }}]" if is_root and col in e.keys else ""
            ann.append(f"  @UI: {{ lineItem: [{{ position: {pos} }}], identification: [{{ position: {pos} }}]{sel} }}")
            pos += 10
        lines += ann + [f"  {name};", ""]
    lines.append("}")
    return "\n".join(lines) + "\n"


def _auth_handler(bo: Bo) -> str:
    r = bo.root
    acts = "".join(f"    result-%action-{a} = lv_auth.\n" for a in bo.auth_actions)
    if bo.draft and "update" in bo.root_ops:
        acts += "    result-%action-Edit = lv_auth.\n"
    defined = [op.split("(")[0].strip() for op in bo.root_ops.split(";") if op.strip()]
    ops = "".join(f"    result-%{op} = lv_auth.\n" for op in ("create", "update", "delete") if op in defined)
    if bo.auth == "admin":
        check = f"""    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-{r.alias.lower()}.
    ENDIF."""
        comment = "Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin)."
    else:
        check = "    lv_auth = if_abap_behv=>auth-allowed."
        comment = "Herkes; satır sahipliği kaydetmede doğrulanır."
    return f"""CLASS lhc_{r.alias.lower()} DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR {r.alias} RESULT result.
{bo.handler_defs.rstrip()}
ENDCLASS.

CLASS lhc_{r.alias.lower()} IMPLEMENTATION.

  METHOD get_global_authorizations.
    " {comment}
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
{check}
{ops}{acts}  ENDMETHOD.
{bo.handler_impls.rstrip()}

ENDCLASS.
"""


def _audit_call(e: Ent, root: Ent, var: str, action: str, fields: bool = False, otype: str = "CFG") -> str:
    """ZDH_AUDIT satırı: CFG, kökün UUID anahtarı (varsa), ayrıntıda varlık + anahtar (+ değişen alanlar)."""
    obj = f"{var}-{e.cds(root.uuid_key)}" if root.uuid_key and root.uuid_key in e.keys else "VALUE #( )"
    key = "/".join(f"{{ {var}-{e.cds(k)} }}" for k in e.keys)
    pre = ""
    detail = f"|{e.alias} {key}|"
    if fields:
        pre = "".join(f"      IF {var}-%control-{n} = if_abap_behv=>mk-on.\n        lv_fields = lv_fields && ` {n}`.\n      ENDIF.\n"
                      for c, n in e.fields if c not in e.keys and (c, n) not in ETAG_FIELDS)
        pre = "      CLEAR lv_fields.\n" + pre
        detail = f"|{e.alias} {key}:{{ lv_fields }}|"
    return (f"{pre}      zcl_dh_audit=>log( iv_obj_type = '{otype}' iv_obj_id = {obj}\n"
            f"                         iv_action   = '{action}' iv_detail = {detail} ).\n")


def _audit_saver(bo: Bo) -> str:
    """Yönetilen (managed) BO için ek kaydetme: yalnız denetim kaydı."""
    ents = [bo.root] + bo.children
    rq = bo.root.name("R")
    defs = "\n".join(f"    METHODS audit_{e.alias.lower()}\n      IMPORTING create TYPE REQUEST FOR CHANGE {rq}\n"
                     f"                update TYPE REQUEST FOR CHANGE {rq}\n"
                     f"                delete TYPE REQUEST FOR DELETE {rq}." for e in ents)
    calls = "\n".join(f"    audit_{e.alias.lower()}( create = create update = update delete = delete )." for e in ents)
    impls = ""
    for e in ents:
        a = e.alias.lower()
        impls += (f"  METHOD audit_{a}.\n    DATA lv_fields TYPE string.\n"
                  f"    LOOP AT create-{a} INTO DATA(ls_new).\n{_audit_call(e, bo.root, 'ls_new', 'CREATE', otype=bo.audit_type)}    ENDLOOP.\n"
                  f"    LOOP AT update-{a} INTO DATA(ls_upd).\n{_audit_call(e, bo.root, 'ls_upd', 'UPDATE', True, otype=bo.audit_type)}    ENDLOOP.\n"
                  f"    LOOP AT delete-{a} INTO DATA(ls_del).\n{_audit_call(e, bo.root, 'ls_del', 'DELETE', otype=bo.audit_type)}    ENDLOOP.\n"
                  f"  ENDMETHOD.\n\n")
    return f"""CLASS lsc_{bo.root.alias.lower()} DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
{defs}
ENDCLASS.

CLASS lsc_{bo.root.alias.lower()} IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
{calls}
  ENDMETHOD.

{impls.rstrip()}

ENDCLASS.
"""


def _save_entity(e: Ent, alias: str, cascade: List[Ent], root: Optional[Ent] = None, audit: bool = False) -> str:
    key_cond = " AND ".join(f"{k} = @ls_del-{e.cds(k)}" for k in e.keys)
    key_cond_u = " AND ".join(f"{k} = @ls_upd-{e.cds(k)}" for k in e.keys)
    values = " ".join(f"{col} = ls_new-{name}" for col, name in e.fields)
    upd = "\n".join(
        f"      IF ls_upd-%control-{name} = if_abap_behv=>mk-on.\n        ls_row-{col} = ls_upd-{name}.\n      ENDIF."
        for col, name in e.fields if col not in e.keys)
    casc = ""
    for c in cascade:
        cc = " AND ".join(f"{k} = @ls_del-{e.cds(k)}" for k in e.keys)
        casc += f"\n      DELETE FROM {c.table} WHERE {cc}."
    a = alias.lower()
    au = (lambda v, act, fl=False: _audit_call(e, root, v, act, fl)) if audit else (lambda *x: "")
    decl = "\n    DATA lv_fields TYPE string." if audit else ""
    return f"""{decl}
    LOOP AT create-{a} INTO DATA(ls_new).
      INSERT {e.table} FROM @( VALUE {e.table}( {values} ) ).
{au('ls_new', 'CREATE')}    ENDLOOP.
    LOOP AT update-{a} INTO DATA(ls_upd).
      SELECT SINGLE * FROM {e.table} WHERE {key_cond_u} INTO @DATA(ls_row).
{upd if upd else '      " yalnız anahtar alanları var'}
      UPDATE {e.table} FROM @ls_row.
{au('ls_upd', 'UPDATE', True)}    ENDLOOP.
    LOOP AT delete-{a} INTO DATA(ls_del).
      DELETE FROM {e.table} WHERE {key_cond}.{casc}
{au('ls_del', 'DELETE')}    ENDLOOP.
"""


def _saver(bo: Bo) -> str:
    # Her varlık kendi bloğunda; DATA(...) adları çakışmasın diye yöntem başına bir varlık.
    ents = [(bo.root, bo.children)] + [(c, []) for c in bo.children]
    defs = "\n".join(f"    METHODS save_{e.alias.lower()}\n      IMPORTING create TYPE REQUEST FOR CHANGE {bo.root.name('R')}\n"
                     f"                update TYPE REQUEST FOR CHANGE {bo.root.name('R')}\n"
                     f"                delete TYPE REQUEST FOR DELETE {bo.root.name('R')}."
                     for e, _ in ents)
    calls = "\n".join(f"    save_{e.alias.lower()}( create = create update = update delete = delete )." for e, _ in ents)
    impls = "\n".join(f"  METHOD save_{e.alias.lower()}.{_save_entity(e, e.alias, casc, bo.root, bo.audit)}  ENDMETHOD.\n"
                      for e, casc in ents)
    return f"""CLASS lsc_{bo.root.alias.lower()} DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
{defs}
ENDCLASS.

CLASS lsc_{bo.root.alias.lower()} IMPLEMENTATION.

  METHOD save_modified.
    " Unmanaged save: tablolar burada yazılır, ardından türetilmiş tablolar yeniden hesaplanır.
{calls}
{bo.after_save.rstrip()}
  ENDMETHOD.

{impls}
ENDCLASS.
"""


def build(bo: Bo, tests: bool = False):
    f = bo.folder
    objs = []
    for e, is_root in [(bo.root, True)] + [(c, False) for c in bo.children]:
        for cat in ("R", "C"):
            n = e.name(cat)
            src = _r_view(bo, e, is_root) if cat == "R" else _c_view(bo, e, is_root)
            objs.append((f, ddls_xml(n, e.label, "W" if cat == "R" else "P")))
            objs.append((f, raw(f"{n.lower()}.ddls.asddls", src)))
        objs.append((f, ddlx_xml(e.name("C"), e.label + " UI")))
        objs.append((f, raw(f"{e.name('C').lower()}.ddlx.asddlxs", _ddlx(bo, e, is_root))))
    r = bo.root
    if bo.draft:
        for e in [r] + bo.children:
            objs.append((f, _draft_tabl(e)))
    objs.append((f, bdef_xml(r.name("R"), r.label)))
    objs.append((f, raw(f"{r.name('R').lower()}.bdef.asbdef", _bdef(bo))))
    objs.append((f, bdef_xml(r.name("C"), r.label + " projection")))
    objs.append((f, raw(f"{r.name('C').lower()}.bdef.asbdef", _proj_bdef(bo))))
    for e in ([r] + (bo.children if bo.child_dcl else [])) if bo.dcl else []:
        objs.append((f, dcls_xml(e.name("R"), e.label + " base access")))
        objs.append((f, raw(f"{e.name('R').lower()}.dcls.asdcls",
                            f"@EndUserText.label: '{e.label} base access'\n@MappingRole: true\n"
                            f"define role {e.name('R').upper()} {{\n  grant select on {e.name('R')}\n"
                            f"    where {bo.dcl};\n}}\n")))
        objs.append((f, dcls_xml(e.name("C"), e.label + " access")))
        objs.append((f, raw(f"{e.name('C').lower()}.dcls.asdcls",
                            f"@EndUserText.label: '{e.label} access'\n@MappingRole: true\n"
                            f"define role {e.name('C').upper()} {{\n  grant select on {e.name('C')}\n"
                            f"    where inheriting conditions from entity {e.name('R')};\n}}\n")))
    pool = bo.pool.lower()
    objs.append((f, clas_xml(bo.pool.upper(), r.label + " behavior", tests=tests)))
    objs.append((f, raw(f"{pool}.clas.abap",
                        f'"! <p class="shorttext synchronized">{r.label} behavior</p>\n'
                        f"CLASS {pool} DEFINITION PUBLIC ABSTRACT FINAL FOR BEHAVIOR OF {r.name('R').lower()}.\n"
                        f"ENDCLASS.\n\nCLASS {pool} IMPLEMENTATION.\nENDCLASS.\n")))
    locals_src = "*\"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)\n\n" + _auth_handler(bo)
    if bo.child_handlers:
        locals_src += "\n" + bo.child_handlers.strip() + "\n"
    if bo.unmanaged:
        locals_src += "\n" + _saver(bo)
    elif bo.saver:
        locals_src += (f"\nCLASS lsc_{r.alias.lower()} DEFINITION INHERITING FROM cl_abap_behavior_saver.\n"
                       f"  PROTECTED SECTION.\n    METHODS save_modified REDEFINITION.\nENDCLASS.\n\n"
                       f"CLASS lsc_{r.alias.lower()} IMPLEMENTATION.\n  METHOD save_modified.\n"
                       f"{bo.saver.rstrip()}\n  ENDMETHOD.\nENDCLASS.\n")
    elif bo.audit:
        locals_src += "\n" + _audit_saver(bo)
    objs.append((f, raw(f"{pool}.clas.locals_imp.abap", locals_src)))
    return objs
