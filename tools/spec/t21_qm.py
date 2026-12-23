"""M6: kalite (paket ZDOCHUB_QM). Plan: docs/superpowers/plans/2026-12-10-m6-kalite.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import (tabl, doma, dtel, _wrap, _el, _aff_meta, raw, clas_xml, ddls_xml,  # noqa: E402,F401
                         dcls_xml, bdef_xml)

Q = "qm"
OBJECTS = [
    (Q, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - quality documents", 4) + "   </DEVC>\n"))),
    # ---------------------------------------------------------------- Alan türleri (Ruling 1)
    (Q, doma("ZDH_QDOC_STATUS", "DocHub controlled document status", "CHAR", 1,
             values=[("T", "Draft"), ("E", "Effective"), ("R", "Under revision"), ("W", "Withdrawn")])),
    (Q, dtel("ZDH_QDOC_STATUS", "DocHub controlled document status", domain="ZDH_QDOC_STATUS")),
    (Q, doma("ZDH_QDOC_CAT", "DocHub controlled document category", "CHAR", 2,
             values=[("PR", "Procedure"), ("TL", "Instruction"), ("FR", "Form"), ("PL", "Policy"), ("PN", "Plan"),
                     ("EK", "Manual"), ("SP", "Specification"), ("DK", "External document")])),
    (Q, dtel("ZDH_QDOC_CAT", "DocHub controlled document category", domain="ZDH_QDOC_CAT")),
    (Q, doma("ZDH_QDIST_KIND", "DocHub distribution entry kind", "CHAR", 1,
             values=[("R", "Role"), ("U", "Unit incl. sub-units"), ("K", "User")])),
    (Q, dtel("ZDH_QDIST_KIND", "DocHub distribution entry kind", domain="ZDH_QDIST_KIND")),
    (Q, doma("ZDH_QCR_STATUS", "DocHub change request status", "CHAR", 1,
             values=[("N", "New"), ("A", "Accepted"), ("R", "Rejected"), ("C", "Completed")])),
    (Q, dtel("ZDH_QCR_STATUS", "DocHub change request status", domain="ZDH_QCR_STATUS")),
    (Q, doma("ZDH_QCR_REASON", "DocHub change request reason", "CHAR", 1,
             values=[("D", "Correction"), ("I", "Improvement"), ("M", "Regulatory change"), ("A", "Audit finding"),
                     ("O", "Other")])),
    (Q, dtel("ZDH_QCR_REASON", "DocHub change request reason", domain="ZDH_QCR_REASON")),
    (Q, doma("ZDH_QCR_PRIO", "DocHub change request priority", "CHAR", 1,
             values=[("N", "Normal"), ("H", "High")])),
    (Q, dtel("ZDH_QCR_PRIO", "DocHub change request priority", domain="ZDH_QCR_PRIO")),
    (Q, doma("ZDH_QACK_STATUS", "DocHub read acknowledgement status", "CHAR", 1,
             values=[("P", "Pending"), ("D", "Acknowledged")])),
    (Q, dtel("ZDH_QACK_STATUS", "DocHub read acknowledgement status", domain="ZDH_QACK_STATUS")),
    # ---------------------------------------------------------------- Tablolar (Ruling 1)
    (Q, tabl("ZDH_QDOC", "DocHub controlled document", [
        ("CLIENT", "MANDT", True), ("QDOC_ID", "ZDH_UUID", True), ("CODE", "CHAR(20)", False),
        ("DOC_ID", "ZDH_UUID", False), ("CAT", "ZDH_QDOC_CAT", False), ("PROC_CODE", "CHAR(60)", False),
        ("ORG_ID", "ZDH_UUID", False), ("REV", "INT2", False), ("STATUS", "ZDH_QDOC_STATUS", False),
        ("EFF_DATE", "DATS", False), ("REVIEW_MONTHS", "INT2", False), ("NEXT_REVIEW", "DATS", False),
        ("ACK_REQ", "ABAP_BOOLEAN", False), ("CR_ID", "ZDH_UUID", False), ("WD_REASON", "CHAR(255)", False),
        ("OWNER", "SYUNAME", False), ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)],
        indexes=[("COD", ["CLIENT", "CODE"]), ("DOC", ["CLIENT", "DOC_ID"])])),
    (Q, tabl("ZDH_QREV", "DocHub controlled document revision", [
        ("CLIENT", "MANDT", True), ("QDOC_ID", "ZDH_UUID", True), ("REV", "INT2", True),
        ("EFF_FROM", "DATS", False), ("EFF_TO", "DATS", False), ("SUMMARY", "CHAR(255)", False),
        ("REL_BY", "SYUNAME", False), ("REL_AT", "TIMESTAMPL", False)])),
    (Q, tabl("ZDH_QDIST", "DocHub controlled document distribution", [
        ("CLIENT", "MANDT", True), ("QDOC_ID", "ZDH_UUID", True), ("DIST_ID", "ZDH_UUID", True),
        ("KIND", "ZDH_QDIST_KIND", False), ("WHO", "CHAR(40)", False), ("ACK_REQ", "ABAP_BOOLEAN", False)])),
    (Q, tabl("ZDH_QCR", "DocHub document change request", [
        ("CLIENT", "MANDT", True), ("CR_ID", "ZDH_UUID", True), ("CR_NO", "CHAR(20)", False),
        ("QDOC_ID", "ZDH_UUID", False), ("REASON", "ZDH_QCR_REASON", False), ("PRIO", "ZDH_QCR_PRIO", False),
        ("STATUS", "ZDH_QCR_STATUS", False), ("TEXT", "CHAR(255)", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("DEC_BY", "SYUNAME", False), ("DEC_AT", "TIMESTAMPL", False), ("DEC_NOTE", "CHAR(255)", False),
        ("CHANGED_AT", "TIMESTAMPL", False)],
        indexes=[("DOC", ["CLIENT", "QDOC_ID", "STATUS"])])),
    (Q, tabl("ZDH_QACK", "DocHub read acknowledgement", [
        ("CLIENT", "MANDT", True), ("QDOC_ID", "ZDH_UUID", True), ("REV", "INT2", True), ("UNAME", "SYUNAME", True),
        ("DUE_DATE", "DATS", False), ("STATUS", "ZDH_QACK_STATUS", False), ("ACK_AT", "TIMESTAMPL", False)],
        indexes=[("USR", ["CLIENT", "UNAME", "STATUS"])])),
    # ---------------------------------------------------------------- Kurallar (Task 2)
    (Q, clas_xml("ZCL_DH_QDM", "DocHub quality document rules", tests=True)),
    # ---------------------------------------------------------------- İş nesneleri (Task 3)
    (Q, ddls_xml("ZI_DH_QDocCh", "DocHub quality docs a user maintains")),
    (Q, ddls_xml("ZI_DH_QDocVisible", "DocHub quality docs visible to a user")),
    (Q, ddls_xml("ZI_DH_QAckCount", "DocHub read acknowledgement counts")),
    (Q, ddls_xml("ZI_DH_QDocCanEdit", "DocHub quality doc edit flag for user")),
    (Q, ddls_xml("ZI_DH_QCrCanDecide", "DocHub change request decide flag")),
    (Q, ddls_xml("ZI_DH_QDecider", "DocHub change request deciders")),
    (Q, ddls_xml("ZI_DH_QWho", "DocHub distribution target text")),
    (Q, ddls_xml("ZR_DH_QDoc", "DocHub controlled document")),
    (Q, ddls_xml("ZR_DH_QDist", "DocHub controlled document distribution")),
    (Q, ddls_xml("ZC_DH_QDoc", "DocHub controlled document", "P")),
    (Q, ddls_xml("ZC_DH_QDist", "DocHub controlled document distribution", "P")),
    (Q, dcls_xml("ZC_DH_QDoc", "DocHub controlled document access")),
    (Q, dcls_xml("ZC_DH_QDist", "DocHub distribution access")),
    (Q, bdef_xml("ZR_DH_QDoc", "DocHub controlled document")),
    (Q, bdef_xml("ZC_DH_QDoc", "DocHub controlled document projection")),
    (Q, clas_xml("ZBP_R_DH_QDOC", "DocHub controlled document behavior")),
    (Q, ddls_xml("ZC_DH_QRev", "DocHub controlled document revisions")),
    (Q, dcls_xml("ZC_DH_QRev", "DocHub revision access")),
    (Q, ddls_xml("ZR_DH_QCr", "DocHub change request")),
    (Q, ddls_xml("ZC_DH_QCr", "DocHub change request", "P")),
    (Q, dcls_xml("ZC_DH_QCr", "DocHub change request access")),
    (Q, bdef_xml("ZR_DH_QCr", "DocHub change request")),
    (Q, bdef_xml("ZC_DH_QCr", "DocHub change request projection")),
    (Q, clas_xml("ZBP_R_DH_QCR", "DocHub change request behavior")),
    (Q, ddls_xml("ZR_DH_QAck", "DocHub read acknowledgement")),
    (Q, ddls_xml("ZC_DH_QAck", "DocHub read acknowledgement", "P")),
    (Q, dcls_xml("ZC_DH_QAck", "DocHub read acknowledgement access")),
    (Q, bdef_xml("ZR_DH_QAck", "DocHub read acknowledgement")),
    (Q, bdef_xml("ZC_DH_QAck", "DocHub read acknowledgement projection")),
    (Q, clas_xml("ZBP_R_DH_QACK", "DocHub read acknowledgement behavior")),
    (Q, ddls_xml("ZC_DH_QDocPick", "DocHub documents to link")),
    (Q, dcls_xml("ZC_DH_QDocPick", "DocHub document pick access")),
    (Q, ddls_xml("ZA_DH_QRelease", "DocHub quality release", "A")),
    (Q, ddls_xml("ZA_DH_QCount", "DocHub quality action count", "A")),
    (Q, ddls_xml("ZA_DH_QNote", "DocHub quality note", "A")),
]

# ---------------------------------------------------------------- Servis ZUI_DH_QM (bağlama ZUI_DH_QM_O4: docs/kurulum.md)
QM_EXPOSE = [
    ("ZC_DH_QDoc", "QDoc"), ("ZC_DH_QDist", "QDist"), ("ZC_DH_QRev", "QRev"), ("ZC_DH_QCr", "QCr"),
    ("ZC_DH_QAck", "QAck"), ("ZI_DH_RoleText", "RoleName"), ("ZI_DH_OrgText", "OrgName"),
    ("ZI_DH_WfUserVH", "UserName"), ("ZC_DH_QDocPick", "DocPick"),
]
OBJECTS += [
    (Q, ("zui_dh_qm.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_QM", "SRVD/SRV",
                                                                  "DocHub quality service")))),
    (Q, raw("zui_dh_qm.srvd.srvdsrv", "@EndUserText.label: 'DocHub quality service'\n"
            "define service ZUI_DH_QM {\n"
            + "\n".join(f"  expose {v:<22} as {n};" for v, n in QM_EXPOSE) + "\n}\n")),
]
