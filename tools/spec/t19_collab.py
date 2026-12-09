"""M3: belge çevresinde işbirliği ve paylaşım (paket ZDOCHUB_COLLAB). Plan: docs/superpowers/plans/2026-12-09-m3-paylasim.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, doma, dtel, _wrap, _el  # noqa: E402

K = "collab"
OBJECTS = [
    (K, ("package.devc.xml", _wrap("LCL_OBJECT_DEVC", "   <DEVC>\n" + _el("CTEXT", "DocHub - collaboration and sharing", 4) + "   </DEVC>\n"))),
    # ---------------------------------------------------------------- Alan türleri
    (K, doma("ZDH_SHARE_KIND", "DocHub share kind", "CHAR", 1,
             values=[("E", "E-mail"), ("L", "Time-limited link"), ("I", "Internal user")])),
    (K, dtel("ZDH_SHARE_KIND", "DocHub share kind", domain="ZDH_SHARE_KIND")),
    (K, doma("ZDH_SHARE_PERM", "DocHub share permission", "CHAR", 1,
             values=[("V", "View"), ("D", "View and download"), ("E", "Edit")])),
    (K, dtel("ZDH_SHARE_PERM", "DocHub share permission", domain="ZDH_SHARE_PERM")),
    (K, doma("ZDH_SHARE_STATUS", "DocHub share status", "CHAR", 1,
             values=[("A", "Active"), ("P", "Waiting for approval"), ("X", "Revoked"), ("J", "Rejected")])),
    (K, dtel("ZDH_SHARE_STATUS", "DocHub share status", domain="ZDH_SHARE_STATUS")),
    (K, doma("ZDH_SHARE_TARGET", "DocHub share target kind", "CHAR", 1,
             values=[("D", "Document"), ("F", "Folder"), ("R", "Registry entry")])),
    (K, dtel("ZDH_SHARE_TARGET", "DocHub share target kind", domain="ZDH_SHARE_TARGET")),
    (K, doma("ZDH_NOTIF_KIND", "DocHub notification kind", "CHAR", 10,
             values=[("TASK", "Task assigned"), ("SLA", "SLA exceeded"), ("CERT", "Certificate warning"),
                     ("MENTION", "Mentioned"), ("SHARE", "Shared with you"), ("SHARE_READ", "Share opened"),
                     ("SHARE_APPR", "Share approval"), ("FOLLOW", "Followed document changed"),
                     ("CR", "Change request decision"), ("ACK", "Read acknowledgement")])),
    (K, dtel("ZDH_NOTIF_KIND", "DocHub notification kind", domain="ZDH_NOTIF_KIND")),
    # ---------------------------------------------------------------- Belge çevresi
    (K, tabl("ZDH_COMMENT", "DocHub document comment", [
        ("CLIENT", "MANDT", True), ("COMMENT_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", False),
        ("UNAME", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False), ("TEXT", "STRING", False),
        ("MENTIONS", "STRING", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID"])])),
    (K, tabl("ZDH_TAG", "DocHub document tag", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("TAG", "CHAR(40)", True),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("TAG", ["CLIENT", "TAG"])])),
    (K, tabl("ZDH_FAV", "DocHub favorite document", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("DOC_ID", "ZDH_UUID", True),
        ("CREATED_AT", "TIMESTAMPL", False)])),
    (K, tabl("ZDH_FOLLOW", "DocHub followed object", [
        ("CLIENT", "MANDT", True), ("UNAME", "SYUNAME", True), ("OBJ_KIND", "CHAR(1)", True),
        ("OBJ_ID", "ZDH_UUID", True), ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("OBJ", ["CLIENT", "OBJ_KIND", "OBJ_ID"])])),
    (K, tabl("ZDH_DOC_REL", "DocHub related document", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("REL_DOC_ID", "ZDH_UUID", True),
        ("REL_KIND", "CHAR(40)", False), ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("REL", ["CLIENT", "REL_DOC_ID"])])),
    (K, tabl("ZDH_DOC_GRANT", "DocHub document-specific access", [
        ("CLIENT", "MANDT", True), ("DOC_ID", "ZDH_UUID", True), ("UNAME", "SYUNAME", True),
        ("PERM", "ZDH_SHARE_PERM", False), ("VALID_TO", "DATS", False), ("GRANTED_BY", "SYUNAME", False),
        ("GRANTED_AT", "TIMESTAMPL", False), ("SHARE_ID", "ZDH_UUID", False)],
        indexes=[("USR", ["CLIENT", "UNAME"])])),
    # ---------------------------------------------------------------- Paylaşım
    (K, tabl("ZDH_SHARE", "DocHub share", [
        ("CLIENT", "MANDT", True), ("SHARE_ID", "ZDH_UUID", True), ("TARGET_KIND", "ZDH_SHARE_TARGET", False),
        ("TARGET_ID", "ZDH_UUID", False), ("KIND", "ZDH_SHARE_KIND", False), ("RECIPIENT", "CHAR(241)", False),
        ("PERM", "ZDH_SHARE_PERM", False), ("EXPIRES_AT", "TIMESTAMPL", False), ("PW_HASH", "RAW(32)", False),
        ("PW_SALT", "RAW(16)", False), ("MAX_VIEWS", "INT4", False), ("VIEWS", "INT4", False),
        ("WATERMARK", "ABAP_BOOLEAN", False), ("OTP_REQ", "ABAP_BOOLEAN", False), ("NOTIFY_READ", "ABAP_BOOLEAN", False),
        ("TOKEN_HASH", "RAW(32)", False), ("STATUS", "ZDH_SHARE_STATUS", False), ("SUBJECT", "CHAR(120)", False),
        ("MESSAGE", "STRING", False), ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("DECIDED_BY", "SYUNAME", False), ("DECIDED_AT", "TIMESTAMPL", False)],
        indexes=[("TOK", ["CLIENT", "TOKEN_HASH"]), ("TGT", ["CLIENT", "TARGET_ID"]), ("CRT", ["CLIENT", "CREATED_BY"])])),
    (K, tabl("ZDH_SHARE_OPEN", "DocHub share open log", [
        ("CLIENT", "MANDT", True), ("SHARE_ID", "ZDH_UUID", True), ("OPEN_NO", "INT4", True),
        ("AT", "TIMESTAMPL", False), ("IP", "CHAR(45)", False), ("RESULT", "CHAR(1)", False),
        ("REASON", "CHAR(10)", False)])),
    (K, tabl("ZDH_SHARE_OTP", "DocHub share one-time code", [
        ("CLIENT", "MANDT", True), ("SHARE_ID", "ZDH_UUID", True), ("CODE_HASH", "RAW(32)", False),
        ("EXPIRES_AT", "TIMESTAMPL", False), ("TRIES", "INT1", False)])),
    (K, tabl("ZDH_SHARE_PASS", "DocHub share access pass", [
        ("CLIENT", "MANDT", True), ("PASS_HASH", "RAW(32)", True), ("SHARE_ID", "ZDH_UUID", False),
        ("EXPIRES_AT", "TIMESTAMPL", False)])),
    # ---------------------------------------------------------------- Bildirim
    (K, tabl("ZDH_NOTIF", "DocHub notification", [
        ("CLIENT", "MANDT", True), ("NOTIF_ID", "ZDH_UUID", True), ("UNAME", "SYUNAME", False),
        ("KIND", "ZDH_NOTIF_KIND", False), ("PARAMS", "STRING", False), ("LINK", "CHAR(255)", False),
        ("CREATED_AT", "TIMESTAMPL", False), ("IS_READ", "ABAP_BOOLEAN", False)],
        indexes=[("USR", ["CLIENT", "UNAME", "IS_READ"])])),
]

from abapgit_gen import clas_xml, ddls_xml  # noqa: E402
OBJECTS += [(K, clas_xml("ZCL_DH_CHECKOUT", "DocHub document check-out rules", tests=True))]
OBJECTS += [(K, clas_xml("ZCL_DH_PBKDF2", "DocHub PBKDF2-HMAC-SHA256", tests=True)),
            (K, clas_xml("ZCL_DH_NOTIF", "DocHub in-app notifications", tests=True)),
            (K, clas_xml("ZCL_DH_SHARE", "DocHub sharing rules and access", tests=True))]
OBJECTS += [(K, clas_xml("ZCL_DH_DOC_TRACK", "DocHub document tracking timeline", tests=True)),
            (K, clas_xml("ZCL_DH_DOC_ACCESS", "DocHub who can access and related documents", tests=True))]
OBJECTS += [(K, ddls_xml("ZC_DH_DocTrack", "DocHub document tracking event", "Q")),
            (K, ddls_xml("ZC_DH_DocTrackSummary", "DocHub document tracking summary", "Q")),
            (K, ddls_xml("ZC_DH_DocAccess", "DocHub who can access a document", "Q")),
            (K, ddls_xml("ZC_DH_DocRelated", "DocHub related documents", "Q")),
            (K, clas_xml("ZCL_DH_Q_COLLAB", "DocHub document collaboration queries"))]
