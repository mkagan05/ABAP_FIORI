"""M1: gösterge paneli ve raporlar (paket ZDOCHUB_RPT)."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, prog_xml, dtel, raw, _wrap, _el  # noqa: E402

R = "rpt"
OBJECTS = [
    (R, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - dashboard and reports", 4) + "   </DEVC>\n"))),
    (R, dtel("ZDH_KPI", "DocHub KPI code", dtype="CHAR", length=10)),
    (R, tabl("ZDH_KPI_SNAP", "DocHub nightly KPI snapshot", [
        ("CLIENT", "MANDT", True), ("SNAP_DATE", "DATS", True), ("KPI", "ZDH_KPI", True),
        ("VALUE", "DEC(31,4)", False)])),
    (R, clas_xml("ZCL_DH_KPI", "DocHub nightly KPI snapshot", tests=True)),
    (R, clas_xml("ZCL_DH_REPORT", "DocHub report calculations", tests=True)),
    (R, prog_xml("ZDH_KPI_JOB", "DocHub nightly KPI snapshot", [("P_DATE", "Snapshot date")])),
    (R, clas_xml("ZCL_DH_MAIL", "DocHub report subscription mail", tests=True)),
    (R, prog_xml("ZDH_RPT_JOB", "DocHub report subscriptions (hourly)", [("P_TEST", "Test run (no mail)")])),
]

# ---------------------------------------------------------------- Rapor custom entity'leri
from abapgit_gen import ddls_xml, dcls_xml, tabl as _tabl, _aff_meta  # noqa: E402,F811
from rap.gen import Ent, Bo, build  # noqa: E402

FILTER_FIELDS = """      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      FromMonth   : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      ToMonth     : abap.numc(6);
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      SectorId    : sysuuid_x16;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      RepoId      : zdh_repo_id;
      @Consumption.filter: { selectionType: #SINGLE, multipleSelections: false }
      Doctype     : zdh_doctype;"""



def _filters(body):
    """Süzgeç alanları; varlıkta anahtar olarak zaten bulunan (SectorId, Doctype) atlanır."""
    lines = FILTER_FIELDS.split("\n")
    out = []
    for ann, fld in zip(lines[::2], lines[1::2]):
        if f" {fld.split(':')[0].strip()} " not in body.replace(":", " :"):
            out += [ann, fld]
    return "\n".join(out)


RPT = [
    ("RptVolume", "DocHub report: monthly intake", "Ay × depo × tür belge girişi.", """  key YearMonth : abap.numc(6);
  key RepoId    : zdh_repo_id;
  key Doctype   : zdh_doctype;
      DocCount  : abap.int4;"""),
    ("RptRepo", "DocHub report: repository usage", "Depo başına belge, bayt ve son ayın büyümesi.", """  key RepoId    : zdh_repo_id;
      DocCount  : abap.int4;
      Bytes     : abap.int8;
      GrowthPct : abap.dec(9,1);"""),
    ("RptSector", "DocHub report: sector by type", "Sektör × tür (dönem içi).", """  key SectorId   : sysuuid_x16;
  key Doctype    : zdh_doctype;
      SectorText : zdh_text;
      DocCount   : abap.int4;"""),
    ("RptUnit", "DocHub report: unit", "Sektör > birim: dönem içi ve son ay.", """  key SectorId   : sysuuid_x16;
  key OrgId      : sysuuid_x16;
      SectorText : zdh_text;
      OrgText    : zdh_text;
      DocCount   : abap.int4;
      MonthCount : abap.int4;"""),
    ("RptActivity", "DocHub report: access heatmap", "Gün (1 = Pazartesi) × saat erişim. Yalnız yönetici.", """  key Weekday   : abap.int1;
  key HourOfDay : abap.int1;
      Views     : abap.int4;
      Downloads : abap.int4;"""),
    ("RptActivityUser", "DocHub report: access by user", "Kişi başına erişim ve yükleme. Yalnız yönetici.", """  key Uname     : syuname;
      Name      : ad_namtext;
      Views     : abap.int4;
      Downloads : abap.int4;
      Uploads   : abap.int4;"""),
    ("RptQuality", "DocHub report: index quality", "Tür başına zorunlu indeksi eksik etkin belge.", """  key Doctype   : zdh_doctype;
      DocCount  : abap.int4;
      Missing   : abap.int4;
      Ratio     : abap.dec(7,2);"""),
    ("RptRetention", "DocHub report: retention due", "Saklama süresi dolacak belgeler, beş yıl.", """  key CalYear   : abap.numc(4);
  key Doctype   : zdh_doctype;
      Destroy   : abap.int4;
      Review    : abap.int4;"""),
    ("RptSecurity", "DocHub report: access denials", "Ay başına erişim reddi. Yalnız yönetici.", """  key YearMonth : abap.numc(6);
      Denied    : abap.int4;"""),
    ("RptSla", "DocHub report: workflow SLA", "Dönemde biten görevler adım başına: ortalama, SLA, gecikme oranı.", """  key StepName  : zdh_text;
      AvgHours  : abap.dec(11,1);
      SlaHours  : abap.int4;
      LatePct   : abap.dec(7,1);
      Done      : abap.int4;"""),
]
for name, label, note, body in RPT:
    cname = f"ZC_DH_{name}"
    OBJECTS += [
        (R, ddls_xml(cname, label, "Q")),
        (R, raw(f"{cname.lower()}.ddls.asddls",
                f"@EndUserText.label: '{label}'\n@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_REPORT'\n"
                f"// {note} Süzgeçler yalnız eq; sorgu sınıfı ZCL_DH_REPORT'u çağırır.\n"
                f"define custom entity {cname}\n{{\n{body}\n{_filters(body)}\n}}\n")),
    ]
OBJECTS += [(R, clas_xml("ZCL_DH_Q_REPORT", "DocHub report query"))]

# ---------------------------------------------------------------- KPI görüntüsü (herkes okur: Ruling 1)
OBJECTS += [
    (R, ddls_xml("ZC_DH_KpiSnap", "DocHub KPI snapshot")),
    (R, raw("zc_dh_kpisnap.ddls.asddls", """@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub KPI snapshot'
// Gece işi ZDH_KPI_JOB'un toplu değerleri; belge ayrıntısı içermez, herkes okur.
define view entity ZC_DH_KpiSnap
  as select from zdh_kpi_snap
{
  key snap_date as SnapDate,
  key kpi       as Kpi,
      value     as Value
}
""")),
    (R, dcls_xml("ZC_DH_KpiSnap", "DocHub KPI snapshot access")),
    (R, raw("zc_dh_kpisnap.dcls.asdcls",
            "@EndUserText.label: 'DocHub KPI snapshot access'\n@MappingRole: true\n"
            "define role ZC_DH_KPISNAP {\n  grant select on ZC_DH_KpiSnap;\n}\n")),
]

# ---------------------------------------------------------------- Son etkinlik (görünür belgelerde)
OBJECTS += [
    (R, ddls_xml("ZC_DH_RecentActivity", "DocHub recent activity")),
    (R, raw("zc_dh_recentactivity.ddls.asddls", """@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'DocHub recent activity'
@UI.presentationVariant: [{ sortOrder: [{ by: 'Ts', direction: #DESC }] }]
// Belge denetim kayıtları, okuyanın görebildiği belgelerle sınırlı (erişim reddi hariç).
define view entity ZC_DH_RecentActivity
  as select from    zdh_audit        as Audit
    inner join      ZI_DH_DocVisible as Visible on Visible.DocId = Audit.obj_id
    inner join      zdh_doc          as Doc     on Doc.doc_id = Audit.obj_id
    left outer join ZI_DH_UserAddr  as Actor   on Actor.bname = Audit.uname
{
  key Audit.log_id      as LogId,
  key Visible.Uname     as Uname,
      Audit.ts          as Ts,
      Audit.uname       as Actor,
      Actor.name_textc  as ActorName,
      Audit.action      as Action,
      Audit.obj_id      as DocId,
      Doc.title         as Title,
      Doc.doctype       as Doctype
}
where Audit.obj_type = 'DOC'
  and Audit.action  <> 'DENY'
""")),
    (R, dcls_xml("ZC_DH_RecentActivity", "DocHub recent activity access")),
    (R, raw("zc_dh_recentactivity.dcls.asdcls",
            "@EndUserText.label: 'DocHub recent activity access'\n@MappingRole: true\n"
            "define role ZC_DH_RECENTACTIVITY {\n  grant select on ZC_DH_RecentActivity\n"
            "    where Uname = aspect user;\n}\n")),
]

# ---------------------------------------------------------------- Kendi satırı: panel düzeni, rapor aboneliği
# Taslaksız: özel ekranlar doğrudan oluşturur/günceller (Fiori Elements düzenleme sayfası yok).
OBJECTS += [
    (R, dtel("ZDH_RPT_CODE", "DocHub report code", dtype="CHAR", length=10)),
    (R, _tabl("ZDH_DASH", "DocHub dashboard layout per user", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("HIDDEN", "STRING", False)])),
    (R, _tabl("ZDH_RPT_SUB", "DocHub report subscription", [
        ("CLIENT", "MANDT", True), ("SUB_ID", "ZDH_UUID", True), ("UNAME", "SYUNAME", False),
        ("REPORT", "ZDH_RPT_CODE", False), ("FILTER", "STRING", False), ("WEEKDAY", "INT1", False),
        ("SEND_HOUR", "INT1", False), ("ACTIVE", "ABAP_BOOLEAN", False)])),
]


def _owner_check(alias):
    low = alias.lower()
    return (f"""    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR {alias}~validateOwner.""", f"""
  METHOD validate_owner.
    " Kullanıcı yalnız kendi satırını yazabilir.
    READ ENTITIES OF zr_dh_{low} IN LOCAL MODE
      ENTITY {alias} FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-{low}.
      APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-{low}.
    ENDLOOP.
  ENDMETHOD.
""")


_d, _i = _owner_check("Dash")
DASH = Bo(
    folder=R, pool="ZBP_R_DH_DASH", auth="self", root_ops="create; update;", audit=False,
    dcl="Uname = aspect user",
    root=Ent("Dash", "Dash", "zdh_dash", [("uname", "Uname"), ("hidden", "Hidden")],
             ["uname"], "Dashboard layout", title="Uname",
             extra_bdef="  validation validateOwner on save { create; update; }"),
    children=[], handler_defs=_d, handler_impls=_i)

_d, _i = _owner_check("ReportSub")
# Uname istemciden alınmaz (salt okunur, oluşturmada sy-uname); başkasının satırı değiştirilemez/silinemez.
_d += """
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR ReportSub RESULT result.
    METHODS set_owner FOR DETERMINE ON MODIFY
      IMPORTING keys FOR ReportSub~setOwner."""
_i += """
  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_reportsub IN LOCAL MODE
      ENTITY ReportSub FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-reportsub.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_owner.
    MODIFY ENTITIES OF zr_dh_reportsub IN LOCAL MODE
      ENTITY ReportSub UPDATE FIELDS ( Uname )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky Uname = sy-uname ) ).
  ENDMETHOD.
"""
REPORTSUB = Bo(
    folder=R, pool="ZBP_R_DH_REPORTSUB", auth="self", audit=False, instance_auth=True,
    dcl="Uname = aspect user",
    root=Ent("ReportSub", "ReportSub", "zdh_rpt_sub",
             [("sub_id", "SubId"), ("uname", "Uname"), ("report", "Report"), ("filter", "Filter"),
              ("weekday", "Weekday"), ("send_hour", "SendHour"), ("active", "Active")],
             ["sub_id"], "Report subscription", uuid_key="sub_id", title="Report", readonly=["Uname"],
             extra_bdef="  determination setOwner on modify { create; }\n"
                        "  validation validateOwner on save { create; update; }"),
    children=[], handler_defs=_d, handler_impls=_i)

OBJECTS += build(DASH) + build(REPORTSUB, tests=True)

# M7b: gösterge panelinin "Sunucu yanıt süresi" kartı (son 30 gün, CS çağrıları; yalnız yönetici).
OBJECTS += [
    (R, ddls_xml("ZC_DH_RptServerMs", "DocHub report: server response time", "Q")),
    (R, raw("zc_dh_rptserverms.ddls.asddls", """@EndUserText.label: 'DocHub report: server response time'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SYS'
// Gün × içerik sunucusu: ortalama yanıt süresi (ms) ve çağrı sayısı. Yönetici olmayana boş.
define custom entity ZC_DH_RptServerMs
{
  key StatDate : abap.dats;
  key ServerId : abap.char(20);
      AvgMs    : abap.int4;
      Calls    : abap.int4;
}
""")),
]

# ---------------------------------------------------------------- Servis
EXPOSE = [
    ("ZC_DH_KpiSnap", "KpiSnap"), ("ZC_DH_RecentActivity", "RecentActivity"),
    ("ZC_DH_RptVolume", "RptVolume"), ("ZC_DH_RptRepo", "RptRepo"), ("ZC_DH_RptSector", "RptSector"),
    ("ZC_DH_RptUnit", "RptUnit"), ("ZC_DH_RptActivity", "RptActivity"),
    ("ZC_DH_RptActivityUser", "RptActivityUser"), ("ZC_DH_RptQuality", "RptQuality"),
    ("ZC_DH_RptRetention", "RptRetention"), ("ZC_DH_RptSecurity", "RptSecurity"), ("ZC_DH_RptSla", "RptSla"),
    ("ZC_DH_RptServerMs", "RptServerMs"),
    ("ZC_DH_Dash", "Dash"), ("ZC_DH_ReportSub", "ReportSub"),
    ("ZI_DH_OrgText", "OrgName"), ("ZI_DH_DocTypeText", "DocTypeName"), ("ZC_DH_Repo", "Repo"),
]
OBJECTS += [
    (R, ("zui_dh_rpt.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_RPT", "SRVD/SRV",
                                                                   "DocHub reports service")))),
    (R, raw("zui_dh_rpt.srvd.srvdsrv", "@EndUserText.label: 'DocHub reports service'\ndefine service ZUI_DH_RPT {\n"
            + "\n".join(f"  expose {v:<22} as {n};" for v, n in EXPOSE) + "\n}\n")),
]
