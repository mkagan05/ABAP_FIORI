"""M2: akış motoru (paket ZDOCHUB_WF). Plan: docs/superpowers/plans/2026-12-09-m2-akis.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, doma, dtel, _wrap, _el, prog_xml  # noqa: E402

W = "wf"
OBJECTS = [
    (W, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - workflow", 4) + "   </DEVC>\n"))),
    # ---------------------------------------------------------------- Alan türleri (Ruling 6)
    (W, doma("ZDH_WF_STATUS", "DocHub flow version status", "CHAR", 1,
             values=[("D", "Draft"), ("P", "Published"), ("O", "Old")])),
    (W, dtel("ZDH_WF_STATUS", "DocHub flow version status", domain="ZDH_WF_STATUS")),
    (W, doma("ZDH_WF_KIND", "DocHub flow step kind", "CHAR", 8, lowercase=True,
             values=[("start", "Start"), ("end", "End"), ("task", "User task"), ("parallel", "Parallel approval"),
                     ("gateway", "Condition"), ("review", "Document review"), ("final", "Final version"),
                     ("esign", "E-signature"), ("sap", "SAP operation"), ("mail", "Notification"),
                     ("timer", "Wait / timer"), ("sub", "Sub-flow")])),
    (W, dtel("ZDH_WF_KIND", "DocHub flow step kind", domain="ZDH_WF_KIND")),
    (W, doma("ZDH_WF_ASSIGN_KIND", "DocHub flow assignment", "CHAR", 7, lowercase=True,
             values=[("unitmgr", "Manager of document unit"), ("role", "Role in document org"),
                     ("sector", "Manager of document sector"), ("user", "Specific user"),
                     ("prev", "Manager of previous actor")])),
    (W, dtel("ZDH_WF_ASSIGN_KIND", "DocHub flow assignment", domain="ZDH_WF_ASSIGN_KIND")),
    (W, doma("ZDH_WF_INST_STATUS", "DocHub flow instance status", "CHAR", 1,
             values=[("R", "Running"), ("C", "Completed"), ("J", "Rejected"), ("X", "Cancelled")])),
    (W, dtel("ZDH_WF_INST_STATUS", "DocHub flow instance status", domain="ZDH_WF_INST_STATUS")),
    (W, doma("ZDH_WF_TASK_STATUS", "DocHub flow task status", "CHAR", 1,
             values=[("O", "Open"), ("D", "Done"), ("C", "Cancelled"), ("S", "Skipped")])),
    (W, dtel("ZDH_WF_TASK_STATUS", "DocHub flow task status", domain="ZDH_WF_TASK_STATUS")),
    (W, doma("ZDH_WF_DECISION", "DocHub flow decision", "CHAR", 1,
             values=[("A", "Approved"), ("R", "Rejected"), ("B", "Returned"), ("F", "Forwarded")])),
    (W, dtel("ZDH_WF_DECISION", "DocHub flow decision", domain="ZDH_WF_DECISION")),
    (W, doma("ZDH_WF_EVENT", "DocHub flow log event", "CHAR", 10,
             values=[("START", "Started"), ("ASSIGN", "Assigned"), ("DECIDE", "Decision"), ("SKIP", "Skipped"),
                     ("ERROR", "Error"), ("REMIND", "Reminder"), ("ESCALATE", "SLA escalation"),
                     ("FORWARD", "Forwarded"), ("END", "Ended")])),
    (W, dtel("ZDH_WF_EVENT", "DocHub flow log event", domain="ZDH_WF_EVENT")),
    (W, dtel("ZDH_WF_STEP_ID", "DocHub flow step id", dtype="CHAR", length=10)),
    # ---------------------------------------------------------------- Akış tanımı (sürümlü)
    (W, tabl("ZDH_WF", "DocHub flow definition version", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("VER", "INT4", True),
        ("STATUS", "ZDH_WF_STATUS", False), ("DOCTYPES", "CHAR(120)", False), ("OWNER", "SYUNAME", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)])),
    (W, tabl("ZDH_WFT", "DocHub flow name", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("LANG", "ZDH_LANG", True),
        ("NAME", "ZDH_TEXT", False)])),
    (W, tabl("ZDH_WF_STEP", "DocHub flow step", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("VER", "INT4", True),
        ("STEP_ID", "ZDH_WF_STEP_ID", True), ("KIND", "ZDH_WF_KIND", False), ("NAME", "ZDH_TEXT", False),
        ("SUB", "ZDH_TEXT", False), ("X", "INT4", False), ("Y", "INT4", False),
        ("ASSIGN", "ZDH_WF_ASSIGN_KIND", False), ("ROLE_ID", "ZDH_UUID", False), ("UNAME", "SYUNAME", False),
        ("RULE", "CHAR(3)", False), ("SLA_H", "INT4", False), ("SLA_ACT", "CHAR(1)", False),
        ("DECISIONS", "CHAR(30)", False), ("FORM", "ZDH_TEXT", False), ("SETTINGS", "STRING", False)])),
    (W, tabl("ZDH_WF_EDGE", "DocHub flow edge", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("VER", "INT4", True),
        ("EDGE_NO", "INT4", True), ("SRC", "ZDH_WF_STEP_ID", False), ("TGT", "ZDH_WF_STEP_ID", False),
        ("LABEL", "ZDH_TEXT", False), ("IS_RETURN", "ABAP_BOOLEAN", False), ("SEQ", "INT4", False),
        ("C_FIELD", "CHAR(30)", False), ("C_OP", "CHAR(2)", False), ("C_LOW", "CHAR(60)", False),
        ("C_HIGH", "CHAR(60)", False)])),
    # ---------------------------------------------------------------- Çalışma zamanı
    (W, tabl("ZDH_WF_INST", "DocHub flow instance", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("FLOW_ID", "ZDH_WF_ID", False),
        ("VER", "INT4", False), ("DOC_ID", "ZDH_UUID", False), ("STATUS", "ZDH_WF_INST_STATUS", False),
        ("STARTED_BY", "SYUNAME", False), ("STARTED_AT", "TIMESTAMPL", False), ("ENDED_AT", "TIMESTAMPL", False),
        ("ROUND", "INT4", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (W, tabl("ZDH_WF_TASK", "DocHub flow task", [
        ("CLIENT", "MANDT", True), ("TASK_ID", "ZDH_UUID", True), ("INST_ID", "ZDH_UUID", False),
        ("STEP_ID", "ZDH_WF_STEP_ID", False), ("ASSIGNEE", "SYUNAME", False), ("ORIG_ASSIGNEE", "SYUNAME", False),
        ("STATUS", "ZDH_WF_TASK_STATUS", False), ("PRIO", "CHAR(1)", False), ("OPENED_AT", "TIMESTAMPL", False),
        ("DUE_AT", "TIMESTAMPL", False), ("DECISION", "ZDH_WF_DECISION", False), ("NOTE", "STRING", False),
        ("DECIDED_AT", "TIMESTAMPL", False), ("DECIDED_BY", "SYUNAME", False), ("ESCALATED", "ABAP_BOOLEAN", False)],
        indexes=[("INST", ["CLIENT", "INST_ID"]), ("ASG", ["CLIENT", "ASSIGNEE", "STATUS"])])),
    (W, tabl("ZDH_WF_LOG", "DocHub flow instance history", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("LOG_NO", "INT4", True),
        ("AT", "TIMESTAMPL", False), ("STEP_ID", "ZDH_WF_STEP_ID", False), ("EVENT", "ZDH_WF_EVENT", False),
        ("UNAME", "SYUNAME", False), ("DETAIL", "STRING", False)])),
    (W, tabl("ZDH_SUBST", "DocHub substitution", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("DATE_FROM", "DATS", True),
        ("SUBST", "SYUNAME", False), ("DATE_TO", "DATS", False)])),
]

from abapgit_gen import clas_xml  # noqa: E402
OBJECTS += [
    (W, clas_xml("ZCL_DH_WF_GRAPH", "DocHub flow graph", tests=True)),
    (W, clas_xml("ZCL_DH_WF_COND", "DocHub flow condition", tests=True)),
]
OBJECTS += [(W, clas_xml("ZCL_DH_WF_ASSIGN", "DocHub flow assignment and substitution", tests=True))]
OBJECTS += [(W, clas_xml("ZCL_DH_WF_SLA", "DocHub flow SLA", tests=True)),
            (W, clas_xml("ZCL_DH_WF_VALIDATE", "DocHub flow design validation", tests=True))]
from abapgit_gen import intf_xml  # noqa: E402
OBJECTS += [(W, intf_xml("ZIF_DH_WF_NOTIFY", "DocHub flow notifications")),
            (W, clas_xml("ZCL_DH_WF_ENGINE", "DocHub flow engine", tests=True))]
OBJECTS += [(W, clas_xml("ZCL_DH_WF_NOTIFY", "DocHub flow notification mails", tests=True))]
OBJECTS += [(W, prog_xml("ZDH_WF_JOB", "DocHub flow SLA escalation (hourly)", [("P_TEST", "Test run (rolled back)")]))]
OBJECTS += [(W, clas_xml("ZCL_DH_WF_DESIGN", "DocHub flow design operations", tests=True))]
OBJECTS += [(W, clas_xml("ZCL_DH_WF_STAT", "DocHub flow statistics", tests=True))]
