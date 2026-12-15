"""M5: gelen-giden evrak (paket ZDOCHUB_REG). Plan: docs/superpowers/plans/2026-12-09-m5-evrak.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import (tabl, doma, dtel, _wrap, _el, _aff_meta, raw, clas_xml, intf_xml, ddls_xml,  # noqa: E402
                         dcls_xml, bdef_xml)

R = "reg"
OBJECTS = [
    (R, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - correspondence registry", 4) + "   </DEVC>\n"))),
    # ---------------------------------------------------------------- Alan türleri (Ruling 1, 2)
    (R, doma("ZDH_REG_DIR", "DocHub registry direction", "CHAR", 1,
             values=[("I", "Incoming"), ("O", "Outgoing")])),
    (R, dtel("ZDH_REG_DIR", "DocHub registry direction", domain="ZDH_REG_DIR")),
    (R, doma("ZDH_REG_STATUS", "DocHub registry status", "CHAR", 1,
             values=[("D", "Draft"), ("H", "Routed"), ("W", "Waiting for reply"), ("A", "Answered"),
                     ("C", "Closed"), ("P", "Waiting for approval"), ("S", "Sent")])),
    (R, dtel("ZDH_REG_STATUS", "DocHub registry status", domain="ZDH_REG_STATUS")),
    (R, doma("ZDH_REG_RTYPE", "DocHub correspondence type", "CHAR", 2,
             values=[("RY", "Official letter"), ("DL", "Petition"), ("TB", "Notification"), ("TK", "Offer"),
                     ("FT", "Invoice")])),
    (R, dtel("ZDH_REG_RTYPE", "DocHub correspondence type", domain="ZDH_REG_RTYPE")),
    (R, doma("ZDH_REG_CHANNEL", "DocHub correspondence channel", "CHAR", 1,
             values=[("K", "Cargo"), ("E", "By hand"), ("M", "E-mail"), ("R", "Courier")])),
    (R, dtel("ZDH_REG_CHANNEL", "DocHub correspondence channel", domain="ZDH_REG_CHANNEL")),
    (R, doma("ZDH_REG_DUE_RULE", "DocHub reply deadline rule", "CHAR", 3,
             values=[("", "No reply needed"), ("W3", "3 working days"), ("W10", "10 working days"),
                     ("D30", "30 days")])),
    (R, dtel("ZDH_REG_DUE_RULE", "DocHub reply deadline rule", domain="ZDH_REG_DUE_RULE")),
    (R, doma("ZDH_REG_EVENT", "DocHub registry event", "CHAR", 1,
             values=[("R", "Registered"), ("H", "Routed"), ("Y", "Reply drafted"), ("S", "Sent"),
                     ("A", "Answered"), ("C", "Closed"), ("F", "Filed"), ("T", "File attached")])),
    (R, dtel("ZDH_REG_EVENT", "DocHub registry event", domain="ZDH_REG_EVENT")),
    # ---------------------------------------------------------------- Tablolar (Ruling 1)
    (R, tabl("ZDH_REG", "DocHub correspondence registry", [
        ("CLIENT", "MANDT", True), ("REG_ID", "ZDH_UUID", True), ("REG_NO", "CHAR(20)", False),
        ("DIR", "ZDH_REG_DIR", False), ("REG_DATE", "DATS", False), ("PARTY", "CHAR(80)", False),
        ("EXT_NO", "CHAR(40)", False), ("SUBJECT", "CHAR(120)", False), ("RTYPE", "ZDH_REG_RTYPE", False),
        ("CHANNEL", "ZDH_REG_CHANNEL", False), ("ORG_ID", "ZDH_UUID", False), ("RESP", "SYUNAME", False),
        ("DUE_RULE", "ZDH_REG_DUE_RULE", False), ("DUE_DATE", "DATS", False), ("STATUS", "ZDH_REG_STATUS", False),
        ("CONF_LEVEL", "ZDH_CONF_LEVEL", False), ("REF_ID", "ZDH_UUID", False), ("FOLDER_ID", "ZDH_UUID", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)],
        indexes=[("NO", ["CLIENT", "REG_NO"]), ("ORG", ["CLIENT", "ORG_ID", "STATUS"]), ("REF", ["CLIENT", "REF_ID"])])),
    (R, tabl("ZDH_REG_DOC", "DocHub registry document link", [
        ("CLIENT", "MANDT", True), ("REG_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", True),
        ("IS_MAIN", "ABAP_BOOLEAN", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (R, tabl("ZDH_REG_LOG", "DocHub registry history", [
        ("CLIENT", "MANDT", True), ("REG_ID", "ZDH_UUID", True), ("LOG_NO", "INT4", True),
        ("TS", "TIMESTAMPL", False), ("EVENT", "ZDH_REG_EVENT", False), ("UNAME", "SYUNAME", False),
        ("ORG_ID", "ZDH_UUID", False), ("RESP", "SYUNAME", False), ("NOTE", "CHAR(255)", False)])),
    (R, tabl("ZDH_NUM", "DocHub number counter", [
        ("CLIENT", "MANDT", True), ("OBJECT", "CHAR(10)", True), ("NUM_YEAR", "NUMC(4)", True),
        ("LAST_NO", "INT4", False)])),
    # ---------------------------------------------------------------- Kurallar (Task 2)
    (R, intf_xml("ZIF_DH_CALENDAR", "DocHub working-day calendar")),
    (R, clas_xml("ZCL_DH_CALENDAR", "DocHub working-day calendar")),
    (R, clas_xml("ZCL_DH_NUMBER", "DocHub number assignment", tests=True)),
    (R, clas_xml("ZCL_DH_REG", "DocHub correspondence rules", tests=True)),
    (R, ddls_xml("ZI_DH_UserRegApp", "DocHub registry permissions per user")),  # C3
    (R, ddls_xml("ZI_DH_RegVisible","DocHub registry entries visible to a user")),
    # ---------------------------------------------------------------- İş nesnesi ve servis (Task 3)
    (R, ddls_xml("ZI_DH_RegPath", "DocHub registry unit and folder path")),
    (R, ddls_xml("ZI_DH_RegDocCount", "DocHub registry attachment count")),
    (R, ddls_xml("ZR_DH_Registry", "DocHub correspondence")),
    (R, ddls_xml("ZC_DH_Registry", "DocHub correspondence", "P")),
    (R, dcls_xml("ZC_DH_Registry", "DocHub correspondence access")),
    (R, bdef_xml("ZR_DH_Registry", "DocHub correspondence")),
    (R, bdef_xml("ZC_DH_Registry", "DocHub correspondence projection")),
    (R, clas_xml("ZBP_R_DH_REGISTRY", "DocHub correspondence behavior")),
    (R, ddls_xml("ZA_DH_RegRoute", "DocHub correspondence route", "A")),
    (R, ddls_xml("ZA_DH_RegKey", "DocHub correspondence reply", "A")),
    (R, ddls_xml("ZA_DH_RegNote", "DocHub correspondence close", "A")),
    (R, ddls_xml("ZA_DH_RegFile", "DocHub correspondence file", "A")),
    (R, ddls_xml("ZA_DH_RegAttach", "DocHub correspondence attach", "A")),
    (R, ddls_xml("ZC_DH_RegDoc", "DocHub correspondence files")),
    (R, dcls_xml("ZC_DH_RegDoc", "DocHub correspondence files access")),
    (R, ddls_xml("ZC_DH_RegLog", "DocHub correspondence history")),
    (R, dcls_xml("ZC_DH_RegLog", "DocHub correspondence history access")),
    (R, ddls_xml("ZC_DH_RegKpi", "DocHub correspondence KPIs", "Q")),
    (R, clas_xml("ZCL_DH_Q_REG", "DocHub correspondence KPI query")),
    # ---------------------------------------------------------------- M8: giden yazı şablonları (plan M8 Task 3)
    (R, tabl("ZDH_LTR_TPL", "DocHub outgoing letter template", [
        ("CLIENT", "MANDT", True), ("TPL_ID", "ZDH_UUID", True), ("NAME", "CHAR(80)", False),
        ("DESCR", "CHAR(255)", False), ("FILE_NAME", "CHAR(255)", False), ("CONTENT", "RAWSTRING", False),
        ("ACTIVE", "ABAP_BOOLEAN", False), ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False),
        ("LOCAL_LAST_CHANGED", "TIMESTAMPL", False)])),
    (R, clas_xml("ZCL_DH_LETTER", "DocHub outgoing letter template rules", tests=True)),
    (R, ddls_xml("ZR_DH_LetterTpl", "DocHub outgoing letter template")),
    (R, ddls_xml("ZC_DH_LetterTpl", "DocHub outgoing letter template", "P")),
    (R, bdef_xml("ZR_DH_LetterTpl", "DocHub outgoing letter template")),
    (R, bdef_xml("ZC_DH_LetterTpl", "DocHub outgoing letter template projection")),
    (R, clas_xml("ZBP_R_DH_LETTERTPL", "DocHub outgoing letter template behavior")),
]

# ---------------------------------------------------------------- Servis ZUI_DH_REG (bağlama ZUI_DH_REG_O4: docs/kurulum.md)
REG_EXPOSE = [
    ("ZC_DH_Registry", "Registry"), ("ZC_DH_RegDoc", "RegDoc"), ("ZC_DH_RegLog", "RegLog"),
    ("ZC_DH_RegKpi", "RegKpi"), ("ZI_DH_WfUserVH", "UserName"), ("ZI_DH_OrgText", "OrgName"),
    ("ZC_DH_FolderName", "FolderName"), ("ZC_DH_LetterTpl", "LetterTemplate"),
]
OBJECTS += [
    (R, ("zui_dh_reg.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_REG", "SRVD/SRV",
                                                                   "DocHub correspondence service")))),
    (R, raw("zui_dh_reg.srvd.srvdsrv", "@EndUserText.label: 'DocHub correspondence service'\n"
            "define service ZUI_DH_REG {\n"
            + "\n".join(f"  expose {v:<22} as {n};" for v, n in REG_EXPOSE) + "\n}\n")),
]
