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
        ("DOC_ID", "ZDH_UUID", False), ("CAT", "ZDH_QDOC_CAT", False), ("PROC", "CHAR(60)", False),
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
]
