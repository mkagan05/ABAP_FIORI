"""M2: akış motoru (paket ZDOCHUB_WF). Plan: docs/superpowers/plans/2026-12-09-m2-akis.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, doma, dtel, enqu, _wrap, _el, prog_xml  # noqa: E402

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
                     ("timer", "Wait / timer"), ("sub", "Sub-flow"), ("assign", "Assign variable"),
                     ("code", "Code step")])),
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
                     ("FORWARD", "Forwarded"), ("END", "Ended"),
                     ("WAIT", "Waiting for job"), ("RESUME", "Resumed"),
                     ("VARSET", "Variable set"), ("SYSQUEUE", "System step queued"),
                     ("SYSOK", "System step succeeded"), ("SYSERR", "System step failed"),
                     ("SYSSKIP", "System step skipped"), ("SYSRETRY", "System step retried")])),
    (W, dtel("ZDH_WF_EVENT", "DocHub flow log event", domain="ZDH_WF_EVENT")),
    (W, dtel("ZDH_WF_STEP_ID", "DocHub flow step id", dtype="CHAR", length=10)),
    (W, doma("ZDH_WF_VTYPE", "DocHub flow variable type", "CHAR", 1,
             values=[("S", "Text"), ("N", "Number"), ("D", "Date"), ("B", "Boolean")])),
    (W, dtel("ZDH_WF_VTYPE", "DocHub flow variable type", domain="ZDH_WF_VTYPE")),
    (W, doma("ZDH_WF_VNAME", "DocHub flow variable name", "CHAR", 30)),
    (W, dtel("ZDH_WF_VNAME", "DocHub flow variable name", domain="ZDH_WF_VNAME")),
    (W, doma("ZDH_WF_VVALUE", "DocHub flow variable value", "STRING", 0)),
    (W, dtel("ZDH_WF_VVALUE", "DocHub flow variable value", domain="ZDH_WF_VVALUE")),
    (W, doma("ZDH_WF_QSTATUS", "DocHub flow queue status", "CHAR", 1,
             values=[("W", "Waiting"), ("R", "Running"), ("D", "Done"), ("E", "Error"), ("S", "Skipped")])),
    (W, dtel("ZDH_WF_QSTATUS", "DocHub flow queue status", domain="ZDH_WF_QSTATUS")),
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
        ("ASSIGN_KIND", "ZDH_WF_ASSIGN_KIND", False), ("ROLE_ID", "ZDH_UUID", False), ("UNAME", "SYUNAME", False),
        ("ASSIGN_RULE", "CHAR(3)", False), ("SLA_H", "INT4", False), ("SLA_ACT", "CHAR(1)", False),
        ("DECISIONS", "CHAR(30)", False), ("FORM", "ZDH_TEXT", False), ("SETTINGS", "STRING", False)])),
    (W, tabl("ZDH_WF_EDGE", "DocHub flow edge", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("VER", "INT4", True),
        ("EDGE_NO", "INT4", True), ("SRC", "ZDH_WF_STEP_ID", False), ("TGT", "ZDH_WF_STEP_ID", False),
        ("EDGE_LABEL", "ZDH_TEXT", False), ("IS_RETURN", "ABAP_BOOLEAN", False), ("SEQ", "INT4", False),
        ("C_FIELD", "CHAR(30)", False), ("C_OP", "CHAR(2)", False), ("C_LOW", "CHAR(60)", False),
        ("C_HIGH", "CHAR(60)", False), ("C_EXPR", "STRING", False), ("IS_ERROR", "ABAP_BOOLEAN", False)])),
    (W, tabl("ZDH_WF_VARDEF", "DocHub flow variable definition", [
        ("CLIENT", "MANDT", True), ("FLOW_ID", "ZDH_WF_ID", True), ("VER", "INT4", True),
        ("NAME", "ZDH_WF_VNAME", True), ("VTYPE", "ZDH_WF_VTYPE", False), ("INIT", "ZDH_WF_VVALUE", False),
        ("DESCR", "ZDH_TEXT", False)])),
    # ---------------------------------------------------------------- Çalışma zamanı
    (W, tabl("ZDH_WF_INST", "DocHub flow instance", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("FLOW_ID", "ZDH_WF_ID", False),
        ("VER", "INT4", False), ("DOC_ID", "ZDH_UUID", False), ("STATUS", "ZDH_WF_INST_STATUS", False),
        ("STARTED_BY", "SYUNAME", False), ("STARTED_AT", "TIMESTAMPL", False), ("ENDED_AT", "TIMESTAMPL", False),
        ("ROUND", "INT4", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (W, tabl("ZDH_WF_VAR", "DocHub flow instance variable", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("NAME", "ZDH_WF_VNAME", True),
        ("VALUE", "ZDH_WF_VVALUE", False)])),
    (W, tabl("ZDH_WF_TASK", "DocHub flow task", [
        ("CLIENT", "MANDT", True), ("TASK_ID", "ZDH_UUID", True), ("INST_ID", "ZDH_UUID", False),
        ("STEP_ID", "ZDH_WF_STEP_ID", False), ("ASSIGNEE", "SYUNAME", False), ("ORIG_ASSIGNEE", "SYUNAME", False),
        ("STATUS", "ZDH_WF_TASK_STATUS", False), ("PRIO", "CHAR(1)", False), ("OPENED_AT", "TIMESTAMPL", False),
        ("DUE_AT", "TIMESTAMPL", False), ("DECISION", "ZDH_WF_DECISION", False), ("NOTE", "STRING", False),
        ("DECIDED_AT", "TIMESTAMPL", False), ("DECIDED_BY", "SYUNAME", False), ("ESCALATED", "ABAP_BOOLEAN", False)],
        indexes=[("INST", ["CLIENT", "INST_ID"]), ("ASG", ["CLIENT", "ASSIGNEE", "STATUS"])])),
    (W, tabl("ZDH_WF_LOG", "DocHub flow instance history", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("LOG_NO", "INT4", True),
        ("LOGGED_AT", "TIMESTAMPL", False), ("STEP_ID", "ZDH_WF_STEP_ID", False), ("EVENT", "ZDH_WF_EVENT", False),
        ("UNAME", "SYUNAME", False), ("DETAIL", "STRING", False)])),
    # Sistem adımı kuyruğu (SAP/kod adımı): motor W yazar, ZDH_WF_RUN işler (R → D/E), yönetici atlar (S).
    # NO_RESUME: koşucu satırı resume çağırmadan E yaptı (terk edilmiş satır, başarı sonrası istisna); örnek adımda bekler.
    (W, tabl("ZDH_WF_QUEUE", "DocHub flow system step queue", [
        ("CLIENT", "MANDT", True), ("QUEUE_ID", "ZDH_UUID", True), ("INST_ID", "ZDH_UUID", False),
        ("STEP_ID", "ZDH_WF_STEP_ID", False), ("ROUND", "INT4", False), ("KIND", "ZDH_WF_KIND", False),
        ("STATUS", "ZDH_WF_QSTATUS", False), ("ATTEMPTS", "INT1", False), ("NEXT_AT", "TIMESTAMPL", False),
        ("LAST_ERROR", "CHAR(220)", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("FINISHED_AT", "TIMESTAMPL", False), ("NO_RESUME", "ABAP_BOOLEAN", False)],
        indexes=[("INST", ["CLIENT", "INST_ID", "STEP_ID"]), ("DUE", ["CLIENT", "STATUS", "NEXT_AT"])])),
    (W, enqu("EZDH_WF_QUEUE", "DocHub flow system step queue row", "ZDH_WF_QUEUE",
             [("CLIENT", "MANDT"), ("QUEUE_ID", "ZDH_UUID")])),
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

# ---------------------------------------------------------------- RAP (plan M2 Task 8); kaynaklar elle yazılı
from abapgit_gen import ddls_xml, dcls_xml, bdef_xml, raw, _aff_meta  # noqa: E402
OBJECTS += [
    (W, ddls_xml("ZI_DH_WfFlowText", "DocHub flow name")),
    (W, ddls_xml("ZI_DH_WfUserVH", "DocHub user name (value help)")),
    (W, ddls_xml("ZI_DH_TaskVisible", "DocHub tasks visible to a user")),
    (W, ddls_xml("ZI_DH_WfInstCurrent", "DocHub open step of a flow instance")),
    (W, ddls_xml("ZR_DH_Flow", "DocHub flow definition")),
    (W, ddls_xml("ZC_DH_Flow", "DocHub flow definition", "P")),
    (W, ddls_xml("ZR_DH_Task", "DocHub flow task")),
    (W, ddls_xml("ZC_DH_Task", "DocHub flow task", "P")),
    (W, ddls_xml("ZR_DH_FlowInstance", "DocHub flow instance")),
    (W, ddls_xml("ZC_DH_FlowInstance", "DocHub flow instance", "P")),
    (W, ddls_xml("ZC_DH_WfLog", "DocHub flow instance history")),
    (W, ddls_xml("ZC_DH_FlowKpi", "DocHub flow monitor KPIs", "Q")),
    (W, ddls_xml("ZC_DH_FlowBottleneck", "DocHub flow bottleneck by step", "Q")),
    (W, ddls_xml("ZC_DH_FlowDaily", "DocHub flows started and completed", "Q")),
    (W, ddls_xml("ZA_DH_WfIssue", "DocHub flow validation issue", "A")),
    (W, ddls_xml("ZA_DH_WfDecide", "DocHub task decision", "A")),
    (W, ddls_xml("ZA_DH_WfUser", "DocHub target user", "A")),
    (W, ddls_xml("ZA_DH_WfGraph", "DocHub flow graph (JSON)", "A")),
    (W, ddls_xml("ZA_DH_WfCopy", "DocHub flow copy", "A")),
    (W, ddls_xml("ZA_DH_WfStart", "DocHub flow start", "A")),
    (W, ddls_xml("ZA_DH_WfSkip", "DocHub flow system step skip", "A")),
    # İzleme: sistem adımı kuyruğu (örneği gören) ve örnek değişkenleri (yalnız yönetici ve akış sahibi).
    (W, ddls_xml("ZC_DH_WfQueue", "DocHub flow system step queue")),
    (W, ddls_xml("ZC_DH_WfVar", "DocHub flow instance variable")),
    (W, dcls_xml("ZC_DH_WfQueue", "DocHub flow system step queue access")),
    (W, dcls_xml("ZC_DH_WfVar", "DocHub flow instance variable access")),
    (W, dcls_xml("ZC_DH_Task", "DocHub flow task access")),
    (W, dcls_xml("ZC_DH_FlowInstance", "DocHub flow instance access")),
    (W, dcls_xml("ZC_DH_WfLog", "DocHub flow history access")),
    (W, bdef_xml("ZR_DH_Flow", "DocHub flow definition")),
    (W, bdef_xml("ZC_DH_Flow", "DocHub flow definition projection")),
    (W, bdef_xml("ZR_DH_Task", "DocHub flow task")),
    (W, bdef_xml("ZC_DH_Task", "DocHub flow task projection")),
    (W, bdef_xml("ZR_DH_FlowInstance", "DocHub flow instance")),
    (W, bdef_xml("ZC_DH_FlowInstance", "DocHub flow instance projection")),
    (W, clas_xml("ZBP_R_DH_FLOW", "DocHub flow definition behavior", tests=True)),
    (W, clas_xml("ZBP_R_DH_TASK", "DocHub flow task behavior", tests=True)),
    (W, clas_xml("ZBP_R_DH_FLOWINSTANCE", "DocHub flow instance behavior", tests=True)),
    (W, clas_xml("ZCL_DH_WF_CALC", "DocHub flow virtual elements")),
    (W, clas_xml("ZCL_DH_Q_WF", "DocHub flow monitor query")),
]

# ---------------------------------------------------------------- Vekâlet (kendi satırı)
from rap.gen import Ent, Bo, build  # noqa: E402

_SUBST_DEFS = """    METHODS validate_owner FOR VALIDATE ON SAVE
      IMPORTING keys FOR Subst~validateOwner.
    METHODS validate_subst FOR VALIDATE ON SAVE
      IMPORTING keys FOR Subst~validateSubst.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Subst RESULT result."""
_SUBST_IMPLS = """
  METHOD validate_owner.
    " Kullanıcı yalnız kendi vekâletini yazar; yönetici (ZDH_APP 02) Kullanıcılar ekranından herkesinkini (M7a).
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      RETURN.
    ENDIF.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE Uname <> sy-uname.
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
      APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-subst.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_subst.
    " Vekil kendisi olamaz (090); bitiş başlangıçtan önce olamaz.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname Subst DateFrom DateTo ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF ls_row-Subst IS INITIAL OR ls_row-Subst = ls_row-Uname.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '090' ) ) TO reported-subst.
      ELSEIF ls_row-DateTo < ls_row-DateFrom.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-subst.
        APPEND VALUE #( %tky = ls_row-%tky
                        %msg = zcx_dh=>create( iv_msgno = '011' iv_v1 = 'DateTo' iv_v2 = ls_row-DateTo ) )
               TO reported-subst.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_subst IN LOCAL MODE
      ENTITY Subst FIELDS ( Uname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN ls_row-Uname = sy-uname OR lv_admin = abap_true THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
                      %update = COND #( WHEN requested_authorizations-%update = if_abap_behv=>mk-on THEN lv_auth )
                      %delete = COND #( WHEN requested_authorizations-%delete = if_abap_behv=>mk-on THEN lv_auth ) )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-subst.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
"""
SUBST = Bo(
    folder=W, pool="ZBP_R_DH_SUBST", auth="self", audit=False, instance_auth=True,
    dcl="Uname = aspect user or ( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )",
    root=Ent("Subst", "Subst", "zdh_subst",
             [("uname", "Uname"), ("date_from", "DateFrom"), ("subst", "Subst"), ("date_to", "DateTo")],
             ["uname", "date_from"], "Substitution", title="Subst",
             extra_bdef="  validation validateOwner on save { create; update; }\n"
                        "  validation validateSubst on save { create; update; field Subst, DateFrom, DateTo; }"),
    children=[], handler_defs=_SUBST_DEFS, handler_impls=_SUBST_IMPLS)
OBJECTS += build(SUBST)

# ---------------------------------------------------------------- İzin listeleri: SAP fonksiyonu ve kod sınıfı (yalnız yönetici bakar)
OBJECTS += [
    (W, tabl("ZDH_WF_FUNC", "DocHub flow allowed SAP function", [
        ("CLIENT", "MANDT", True), ("FUNCNAME", "RS38L_FNAM", True), ("ACTIVE", "ABAP_BOOLEAN", False),
        ("DESCR", "ZDH_TEXT", False), ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)])),
    (W, tabl("ZDH_WF_ACTION", "DocHub flow allowed code step class", [
        ("CLIENT", "MANDT", True), ("CLASSNAME", "SEOCLSNAME", True), ("ACTIVE", "ABAP_BOOLEAN", False),
        ("DESCR", "ZDH_TEXT", False), ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)])),
    (W, intf_xml("ZIF_DH_WF_ACTION", "DocHub flow code step action")),
    (W, intf_xml("ZIF_DH_WF_CTX", "DocHub flow code step context")),
    (W, intf_xml("ZIF_DH_WF_FUNC_READER", "DocHub flow SAP function interface reader")),
    (W, clas_xml("ZCL_DH_WF_IFACE", "DocHub flow SAP function and class interface", tests=True)),
    # Parametre listesi (özel varlık, kaynak elle yazılı): FuncName ya da ClassName filtresi zorunlu.
    (W, ddls_xml("ZC_DH_WfFuncParam", "DocHub flow function parameter", "Q")),
    (W, clas_xml("ZCL_DH_WF_FUNC_Q", "DocHub flow function parameter query", tests=True)),
    # Deneme (özel varlık, kaynak elle yazılı): Flow + Ver + Step filtresi; yalnız yönetici. Çağrı RFC
    # Z_DH_WF_TRY (fonksiyon grubu ZDH_WF_TRY, elle yazılı abapGit FUGR) ile ayrı oturumda, her zaman geri alınır.
    (W, ddls_xml("ZC_DH_WfTry", "DocHub flow system step try", "Q")),
    (W, clas_xml("ZCL_DH_WF_TRY_Q", "DocHub flow system step try query", tests=True)),
]


def _allow_list(alias, table, key, cds_key, label, msgno, check, comment):
    """Yönetilen izin listesi BO'su: değiştiren/zaman damgası ve kaydetmede varlık denetimi (msgno)."""
    pool = f"ZBP_R_DH_{alias.upper()}"
    a = alias.lower()
    defs = f"""    METHODS set_changed FOR DETERMINE ON MODIFY
      IMPORTING keys FOR {alias}~setChanged.
    METHODS validate_name FOR VALIDATE ON SAVE
      IMPORTING keys FOR {alias}~validateName."""
    impls = f"""
  METHOD set_changed.
    " Son değiştiren ve zamanı (salt okunur alanlar).
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_{a} IN LOCAL MODE
      ENTITY {alias} UPDATE FIELDS ( ChangedBy ChangedAt )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky ChangedBy = sy-uname ChangedAt = lv_now ) ).
  ENDMETHOD.

  METHOD validate_name.
    " {comment}
    READ ENTITIES OF zr_dh_{a} IN LOCAL MODE
      ENTITY {alias} FIELDS ( {cds_key} ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF ls_row-{cds_key} <> to_upper( condense( ls_row-{cds_key} ) ) OR {check.format(v=f"ls_row-{cds_key}")} = abap_false.
        APPEND VALUE #( %tky = ls_row-%tky ) TO failed-{a}.
        APPEND VALUE #( %tky              = ls_row-%tky
                        %msg              = zcx_dh=>create( iv_msgno = '{msgno}' iv_v1 = ls_row-{cds_key} )
                        %element-{cds_key} = if_abap_behv=>mk-on ) TO reported-{a}.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
"""
    return Bo(
        folder=W, pool=pool,
        root=Ent(alias, alias, table,
                 [(key, cds_key), ("active", "Active"), ("descr", "Descr"), ("changed_by", "ChangedBy"),
                  ("changed_at", "ChangedAt")],
                 [key], label, title=cds_key, readonly=["ChangedBy", "ChangedAt"],
                 extra_bdef="  determination setChanged on modify { create; field Active, Descr; }\n"
                            "  validation validateName on save { create; field Active; }"),
        children=[], handler_defs=defs, handler_impls=impls)


WFFUNC = _allow_list("WfFunc", "zdh_wf_func", "funcname", "FuncName", "Allowed SAP function", "184",
                     "zcl_dh_wf_iface=>func_exists( {v} )",
                     "Sistemde olmayan, küçük harfli ya da boşluklu fonksiyon adı listeye girmez (184).")
WFACTION = _allow_list("WfAction", "zdh_wf_action", "classname", "ClassName", "Allowed code step class", "185",
                       "zcl_dh_wf_iface=>implements_action( {v} )",
                       "ZIF_DH_WF_ACTION uygulamayan ya da örneklenemeyen sınıf listeye girmez (185).")
OBJECTS += build(WFFUNC, tests=True) + build(WFACTION, tests=True)

# ---------------------------------------------------------------- Kuyruk koşucusu (SM36 ZDH_WF_RUN, dakikada bir)
OBJECTS += [
    (W, clas_xml("ZCL_DH_WF_RUNNER", "DocHub flow system step queue runner", tests=True)),
    (W, prog_xml("ZDH_WF_RUN", "DocHub flow system step queue (every minute)",
                 [("P_MAX", "Max rows per run"), ("P_TEST", "Test run (rolled back)")])),
]

# ---------------------------------------------------------------- Servis ZUI_DH_WF (bağlama ZUI_DH_WF_O4: docs/kurulum.md)
WF_EXPOSE = [
    ("ZC_DH_Flow", "Flow"), ("ZC_DH_Task", "Task"), ("ZC_DH_FlowInstance", "FlowInstance"),
    ("ZC_DH_WfLog", "WfLog"), ("ZC_DH_Subst", "Subst"), ("ZC_DH_FlowKpi", "FlowKpi"),
    ("ZC_DH_FlowBottleneck", "FlowBottleneck"), ("ZC_DH_FlowDaily", "FlowDaily"),
    ("ZI_DH_DocTypeText", "DocTypeName"), ("ZI_DH_RoleText", "RoleName"), ("ZI_DH_WfUserVH", "UserName"),
    ("ZC_DH_WfFunc", "WfFunc"), ("ZC_DH_WfAction", "WfAction"), ("ZC_DH_WfFuncParam", "WfFuncParam"),
    ("ZC_DH_WfQueue", "WfQueue"), ("ZC_DH_WfVar", "WfVar"), ("ZC_DH_WfTry", "WfTry"),
]
OBJECTS += [
    (W, ("zui_dh_wf.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_WF", "SRVD/SRV",
                                                                  "DocHub workflow service")))),
    (W, raw("zui_dh_wf.srvd.srvdsrv", "@EndUserText.label: 'DocHub workflow service'\ndefine service ZUI_DH_WF {\n"
            + "\n".join(f"  expose {v:<22} as {n};" for v, n in WF_EXPOSE) + "\n}\n")),
]
