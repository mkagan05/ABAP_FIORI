"""M8 Task 6: e-posta kutusundan içe aktarma (paket ZDOCHUB_DOC). Plan: docs/superpowers/plans/2026-12-14-m8-yakalama-giden-yazi-hukuki-kilit.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, clas_xml, DRAFT_ETAG  # noqa: E402

D = "doc"
OBJECTS = [
    # SO50 adres kuralı → belge türü, birim, klasör (yönetici bakımı; draftlı Fiori Elements).
    (D, tabl("ZDH_MAIL_RULE", "DocHub e-mail intake rule", [
        ("CLIENT", "MANDT", True), ("RULE_ID", "ZDH_UUID", True), ("ADDRESS", "CHAR(241)", False),
        ("DOCTYPE", "ZDH_DOCTYPE", False), ("ORG_ID", "ZDH_UUID", False), ("FOLDER_ID", "ZDH_UUID", False),
        ("ACTIVE", "ABAP_BOOLEAN", False)] + DRAFT_ETAG)),
    # Kuyruk: N yeni, I içe aktarıldı, X yok sayıldı.
    (D, tabl("ZDH_MAIL_IN", "DocHub e-mail intake queue", [
        ("CLIENT", "MANDT", True), ("MAIL_ID", "ZDH_UUID", True), ("RULE_ID", "ZDH_UUID", False),
        ("FROM_ADDR", "CHAR(241)", False), ("SUBJECT", "CHAR(255)", False), ("RECEIVED_AT", "TIMESTAMPL", False),
        ("STATUS", "CHAR(1)", False), ("DONE_BY", "SYUNAME", False), ("DONE_AT", "TIMESTAMPL", False),
        ("DOC_IDS", "STRING", False)],
        indexes=[("STA", ["CLIENT", "STATUS"])])),
    (D, tabl("ZDH_MAIL_ATT", "DocHub e-mail intake attachment", [
        ("CLIENT", "MANDT", True), ("MAIL_ID", "ZDH_UUID", True), ("ATT_NO", "INT4", True),
        ("FILE_NAME", "CHAR(255)", False), ("MIME", "CHAR(128)", False), ("FILE_SIZE", "INT8", False),
        ("CONTENT", "RAWSTRING", False)])),
    (D, clas_xml("ZCL_DH_MAIL_STORE", "DocHub e-mail intake queue", tests=True)),
    (D, clas_xml("ZCL_DH_MAIL_INBOUND", "DocHub inbound e-mail exit (SO50)")),
]

# ---------------------------------------------------------------- Kural bakımı (yönetici; zdh.admin "E-posta kuralları")
from rap.gen import Ent, Bo, build  # noqa: E402
from abapgit_gen import ddls_xml, dcls_xml, bdef_xml  # noqa: E402

ADMIN = "( ) = aspect pfcg_auth( ZDH_APP, ACTVT = '02' )"
MAILRULE = Bo(
    folder=D, draft=True, pool="ZBP_R_DH_MAILRULE", dcl=ADMIN,
    root=Ent("MailRule", "MailRule", "zdh_mail_rule",
             [("rule_id", "RuleId"), ("address", "Address"), ("doctype", "Doctype"), ("org_id", "OrgId"),
              ("folder_id", "FolderId"), ("active", "Active")],
             ["rule_id"], "E-mail intake rule", uuid_key="rule_id", title="Address",
             value_helps={"Doctype": ("ZC_DH_DocType", "Doctype"), "OrgId": ("ZC_DH_Org", "OrgId"),
                          "FolderId": ("ZC_DH_Folder", "FolderId")},
             extra_bdef="  validation validateRule on save { create; update; field Address, Doctype; }"),
    children=[],
    handler_defs="""    METHODS validate_rule FOR VALIDATE ON SAVE
      IMPORTING keys FOR MailRule~validateRule.""",
    handler_impls="""
  METHOD validate_rule.
    " Adres ve belge türü zorunlu (168); adres eşlemesi büyük/küçük harf duyarsızdır (ZCL_DH_MAIL_STORE).
    READ ENTITIES OF zr_dh_mailrule IN LOCAL MODE
      ENTITY MailRule FIELDS ( Address Doctype ) WITH CORRESPONDING #( keys ) RESULT DATA(lt_rule).
    LOOP AT lt_rule INTO DATA(ls_rule).
      DATA(lv_field) = COND string( WHEN ls_rule-Address IS INITIAL THEN `Address`
                                    WHEN ls_rule-Doctype IS INITIAL THEN `Doctype` ).
      IF lv_field IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_rule-%tky ) TO failed-mailrule.
        APPEND VALUE #( %tky = ls_rule-%tky %msg = zcx_dh=>create( iv_msgno = '168' iv_v1 = lv_field ) )
          TO reported-mailrule.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""")
OBJECTS += build(MAILRULE)
ADMIN_BOS = [MAILRULE]   # tools/mock_admin_csdl.py: zdh.admin sahte servisine de girer

# ---------------------------------------------------------------- Kuyruk: MailInbox (salt okunur + eylemler), MailAttachment
OBJECTS += [
    (D, ddls_xml("ZI_DH_MailVisible", "DocHub e-mail visible to a user")),
    (D, ddls_xml("ZI_DH_MailAttCount", "DocHub e-mail attachment count")),
    (D, ddls_xml("ZR_DH_MailIn", "DocHub e-mail intake queue")),
    (D, ddls_xml("ZC_DH_MailInbox", "DocHub e-mail inbox", "P")),
    (D, ddls_xml("ZC_DH_MailAttachment", "DocHub e-mail attachment")),
    (D, ddls_xml("ZA_DH_MailDocs", "DocHub imported document ids", "A")),
    (D, dcls_xml("ZC_DH_MailInbox", "DocHub e-mail inbox access")),
    (D, dcls_xml("ZC_DH_MailAttachment", "DocHub e-mail attachment access")),
    (D, bdef_xml("ZR_DH_MailIn", "DocHub e-mail intake queue")),
    (D, bdef_xml("ZC_DH_MailInbox", "DocHub e-mail inbox projection")),
    (D, clas_xml("ZBP_R_DH_MAILIN", "DocHub e-mail intake behavior")),
]
