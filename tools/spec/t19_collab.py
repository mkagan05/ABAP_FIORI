"""M3: belge çevresinde işbirliği ve paylaşım (paket ZDOCHUB_COLLAB). Plan: docs/superpowers/plans/2026-12-09-m3-paylasim.md."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
from abapgit_gen import tabl, doma, dtel, _wrap, _el, intf_xml, prog_xml  # noqa: E402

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
                     ("CR", "Change request decision"), ("ACK", "Read acknowledgement"),
                     ("REG", "Correspondence routed to you"),
                     # M7b: kalıcı silme isteği ve süresi dolan çöp kutusu belgeleri (yöneticilere).
                     ("PURGE_REQ", "Permanent deletion requested"), ("TRASH_DUE", "Recycle bin period expired"),
                     # M7c: saklama süresi 90 gün sonra dolacak belgeler (yöneticilere).
                     ("RET_DUE", "Retention period ends in 90 days")])),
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
    # M7d Ruling 4: kayıtlı arama (ölçüt JSON; paylaşılan herkese görünür).
    (K, tabl("ZDH_SAVED_SRCH", "DocHub saved search", [
        ("CLIENT", "MANDT", True), ("SRCH_ID", "ZDH_UUID", True), ("UNAME", "SYUNAME", False),
        ("NAME", "CHAR(60)", False), ("CRITERIA", "STRING", False), ("SHARED", "ABAP_BOOLEAN", False),
        ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("USR", ["CLIENT", "UNAME"])])),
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
        ("PW_SALT", "RAW(16)", False), ("HAS_PW", "ABAP_BOOLEAN", False), ("MAX_VIEWS", "INT4", False), ("VIEWS", "INT4", False),
        ("WATERMARK", "ABAP_BOOLEAN", False), ("OTP_REQ", "ABAP_BOOLEAN", False), ("NOTIFY_READ", "ABAP_BOOLEAN", False),
        ("TOKEN_HASH", "RAW(32)", False), ("STATUS", "ZDH_SHARE_STATUS", False), ("SUBJECT", "CHAR(120)", False),
        ("MESSAGE", "STRING", False), ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False),
        ("DECIDED_BY", "SYUNAME", False), ("DECIDED_AT", "TIMESTAMPL", False)],
        indexes=[("TOK", ["CLIENT", "TOKEN_HASH"]), ("TGT", ["CLIENT", "TARGET_ID"]), ("CRT", ["CLIENT", "CREATED_BY"])])),
    (K, tabl("ZDH_SHARE_OPEN", "DocHub share open log", [
        ("CLIENT", "MANDT", True), ("SHARE_ID", "ZDH_UUID", True), ("OPEN_NO", "INT4", True),
        ("OPENED_AT", "TIMESTAMPL", False), ("IP", "CHAR(45)", False), ("OPEN_RESULT", "CHAR(1)", False),
        ("REASON", "CHAR(10)", False)])),
    (K, tabl("ZDH_SHARE_OTP", "DocHub share one-time code", [
        ("CLIENT", "MANDT", True), ("SHARE_ID", "ZDH_UUID", True), ("CODE_HASH", "RAW(32)", False),
        ("EXPIRES_AT", "TIMESTAMPL", False), ("TRIES", "INT1", False),
        ("ISSUES", "INT1", False), ("WINDOW_FROM", "TIMESTAMPL", False)])),
    (K, tabl("ZDH_SHARE_PASS", "DocHub share access pass", [
        ("CLIENT", "MANDT", True), ("PASS_HASH", "RAW(32)", True), ("SHARE_ID", "ZDH_UUID", False),
        ("EXPIRES_AT", "TIMESTAMPL", False)])),
    # ---------------------------------------------------------------- M4: işaret, OnlyOffice, nihai sürüm
    (K, tabl("ZDH_MARKUP", "DocHub document markup", [
        ("CLIENT", "MANDT", True), ("MARK_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", False),
        ("VER_NO", "INT4", False), ("PAGE_NO", "INT4", False), ("KIND", "CHAR(1)", False), ("GEOM", "STRING", False),
        ("COLOR", "CHAR(7)", False), ("TEXT", "STRING", False), ("STAMP", "CHAR(10)", False),
        ("CREATED_BY", "SYUNAME", False), ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("DOC", ["CLIENT", "DOC_ID", "VER_NO"])])),
    (K, tabl("ZDH_OO_SESS", "DocHub OnlyOffice editing session", [
        ("CLIENT", "MANDT", True), ("SESS_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", False),
        ("VER_NO", "INT4", False), ("DOC_KEY", "CHAR(128)", False), ("UNAME", "SYUNAME", False),
        ("EDIT_MODE", "CHAR(1)", False), ("TOKEN_HASH", "RAW(32)", False), ("TOKEN_USED", "ABAP_BOOLEAN", False),
        ("EXPIRES_AT", "TIMESTAMPL", False), ("STATUS", "CHAR(1)", False), ("CREATED_AT", "TIMESTAMPL", False)],
        indexes=[("KEY", ["CLIENT", "DOC_KEY"]), ("TOK", ["CLIENT", "TOKEN_HASH"]), ("DOC", ["CLIENT", "DOC_ID", "STATUS"])])),
    (K, tabl("ZDH_SECRET", "DocHub secret (SSF enveloped)", [
        ("CLIENT", "MANDT", True), ("SECRET_KEY", "CHAR(30)", True), ("VALUE", "RAWSTRING", False),
        ("CHANGED_BY", "SYUNAME", False), ("CHANGED_AT", "TIMESTAMPL", False)])),
    (K, tabl("ZDH_FINAL_REQ", "DocHub final version request", [
        ("CLIENT", "MANDT", True), ("INST_ID", "ZDH_UUID", True), ("DOC_ID", "ZDH_UUID", False),
        ("STEP_ID", "CHAR(10)", False), ("REQ_AT", "TIMESTAMPL", False), ("STATUS", "CHAR(1)", False),
        ("MSG", "CHAR(255)", False)])),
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
            (K, clas_xml("ZCL_DH_SHARE", "DocHub sharing rules and access", tests=True)),
            (K, clas_xml("ZCL_DH_SHARE_HTTP", "DocHub external share link (ICF)", tests=True))]
OBJECTS += [(K, clas_xml("ZCL_DH_DOC_TRACK", "DocHub document tracking timeline", tests=True)),
            (K, clas_xml("ZCL_DH_DOC_ACCESS", "DocHub who can access and related documents", tests=True))]
OBJECTS += [(K, ddls_xml("ZC_DH_DocTrack", "DocHub document tracking event", "Q")),
            (K, ddls_xml("ZC_DH_DocTrackSummary", "DocHub document tracking summary", "Q")),
            (K, ddls_xml("ZC_DH_DocAccess", "DocHub who can access a document", "Q")),
            (K, ddls_xml("ZC_DH_DocRelated", "DocHub related documents", "Q")),
            (K, ddls_xml("ZC_DH_DocChange", "DocHub tracked change", "Q")),
            (K, ddls_xml("ZC_DH_DocText", "DocHub document paragraph text", "Q")),
            (K, ddls_xml("ZC_DH_CollabVersion", "DocHub review version list", "Q")),
            (K, ddls_xml("ZC_DH_DocWork", "DocHub document work status", "Q")),
            (K, clas_xml("ZCL_DH_Q_COLLAB", "DocHub document collaboration queries"))]

# ---------------------------------------------------------------- RAP: yorum, etiket, favori, takip, ilişki (plan M3 Task 6)
from rap.gen import Ent, Bo, build  # noqa: E402

_VISIBLE = ("association [0..*] to ZI_DH_DocVisible as _Visible on $projection.DocId = _Visible.DocId", "_Visible")


def _user_assoc(field):
    return (f"association [0..1] to ZI_DH_WfUserVH as _{field}User on $projection.{field} = _{field}User.Uname",
            f"_{field}User")


def _inst_auth(alias, cond, ops=("delete",), msgno="040", admin_delete=False):
    """Örnek yetkisi: koşul (ls_row üzerinde) doğruysa izin; değilse msgno iletisi (varsayılan 040).
    admin_delete: silme yönetici için de serbest (güncelleme yalnız koşula bağlı); ikisi birlikte istense de ayrı hesaplanır."""
    fields = sorted(set(re.findall(r"ls_row-(\w+)", cond)))
    val = lambda op: "lv_del" if admin_delete and op == "delete" else "lv_auth"
    sets = "\n".join(f"                      %{op} = COND #( WHEN requested_authorizations-%{op} = if_abap_behv=>mk-on THEN {val(op)} )"
                     for op in ops)
    if admin_delete:
        return f"""
  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_{alias.lower()} IN LOCAL MODE
      ENTITY {alias} FIELDS ( {' '.join(fields)} ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN {cond} THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      DATA(lv_del) = COND zif_dh_types=>ty_behv_auth( WHEN lv_admin = abap_true THEN if_abap_behv=>auth-allowed ELSE lv_auth ).
      APPEND VALUE #( %tky    = ls_row-%tky
{sets} )
             TO result.
      IF ( requested_authorizations-%update = if_abap_behv=>mk-on AND lv_auth = if_abap_behv=>auth-unauthorized )
         OR ( requested_authorizations-%delete = if_abap_behv=>mk-on AND lv_del = if_abap_behv=>auth-unauthorized ).
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '{msgno}' ) ) TO reported-{alias.lower()}.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
"""
    return f"""
  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_dh_{alias.lower()} IN LOCAL MODE
      ENTITY {alias} FIELDS ( {' '.join(fields)} ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows) FAILED failed.
{"    DATA(lo_auth) = zcl_dh_auth=>get( )." if "lo_auth" in cond else ""}
    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(lv_auth) = COND zif_dh_types=>ty_behv_auth( WHEN {cond} THEN if_abap_behv=>auth-allowed
                                          ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky    = ls_row-%tky
{sets} )
             TO result.
      IF lv_auth = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %tky = ls_row-%tky %msg = zcx_dh=>create( iv_msgno = '{msgno}' ) ) TO reported-{alias.lower()}.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
"""


def _defs(alias, dets=(), vals=()):
    out = []
    for m, n in dets:
        out.append(f"    METHODS {m} FOR DETERMINE ON MODIFY\n      IMPORTING keys FOR {alias}~{n}.")
    for m, n in vals:
        out.append(f"    METHODS {m} FOR VALIDATE ON SAVE\n      IMPORTING keys FOR {alias}~{n}.")
    out.append(f"    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION\n"
               f"      IMPORTING keys REQUEST requested_authorizations FOR {alias} RESULT result.")
    return "\n".join(out)


def _stamp(alias, fields):
    """Oluşturan/zaman: oluştururken sunucuda doldurulur."""
    sets = " ".join(f"{f} = {'sy-uname' if f in ('Uname', 'CreatedBy') else 'lv_now'}" for f in fields)
    return f"""
  METHOD set_created.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    MODIFY ENTITIES OF zr_dh_{alias.lower()} IN LOCAL MODE
      ENTITY {alias} UPDATE FIELDS ( {' '.join(fields)} )
      WITH VALUE #( FOR k IN keys ( %tky = k-%tky {sets} ) ).
  ENDMETHOD.
"""


def _fail(alias, msg):
    return (f"APPEND VALUE #( %tky = ls_row-%tky ) TO failed-{alias.lower()}.\n"
            f"        APPEND VALUE #( %tky = ls_row-%tky %msg = {msg} ) TO reported-{alias.lower()}.")


import re  # noqa: E402

# Yorum (Ruling 15): 1000 karakter, düzenlenmez; yazan ya da yönetici siler; bahsedilen ve takipçilere bildirim.
COMMENT = Bo(
    folder=K, pool="ZBP_R_DH_COMMENT", auth="self", audit=False, instance_auth=True,
    root_ops="create; internal update; delete;", dcl="_Visible.Uname = aspect user",
    root=Ent("Comment", "Comment", "zdh_comment",
             [("comment_id", "CommentId"), ("doc_id", "DocId"), ("uname", "Uname"), ("created_at", "CreatedAt"),
              ("text", "Text"), ("mentions", "Mentions")],
             ["comment_id"], "Comment", uuid_key="comment_id", readonly=["Uname", "CreatedAt"],
             title="Text", assocs=[_VISIBLE, _user_assoc("Uname")], proj_extra_fields=["_UnameUser.Name as UserName"],
             extra_bdef="  determination setCreated on modify { create; }\n"
                        "  validation validateComment on save { create; }"),
    children=[],
    handler_defs=_defs("Comment", [("set_created", "setCreated")], [("validate_comment", "validateComment")]),
    handler_impls=_stamp("Comment", ["Uname", "CreatedAt"]) + f"""
  METHOD validate_comment.
    READ ENTITIES OF zr_dh_comment IN LOCAL MODE
      ENTITY Comment FIELDS ( DocId Text ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF condense( ls_row-Text ) = ``.
        {_fail("Comment", "zcx_dh=>create( iv_msgno = '109' )")}
      ELSEIF strlen( ls_row-Text ) > 1000.
        {_fail("Comment", "zcx_dh=>create( iv_msgno = '113' iv_v1 = 1000 )")}
      ELSEIF lo_auth->can_read( ls_row-DocId ) = abap_false.
        {_fail("Comment", "zcx_dh=>create( iv_msgno = '040' )")}
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth("Comment", "ls_row-Uname = sy-uname OR lo_auth->is_admin( ) = abap_true"),
    saver="""    " Bildirimler (plan M3 Ruling 8, 15): bahsedilenler (yalnız belgeyi görenler) ve belgeyi takip edenler.
    LOOP AT create-comment INTO DATA(ls_new).
      zcl_dh_notif=>mention( iv_doc = ls_new-DocId iv_author = ls_new-Uname iv_mentions = ls_new-Mentions ).
      SELECT SINGLE title FROM zdh_doc WHERE doc_id = @ls_new-DocId INTO @DATA(lv_title).
      zcl_dh_notif=>followers( iv_doc    = ls_new-DocId
                               iv_kind   = 'FOLLOW'
                               it_params = VALUE #( ( `COMMENT` ) ( condense( CONV string( lv_title ) ) )
                                                    ( CONV #( ls_new-Uname ) ) )
                               iv_except = ls_new-Uname ).
    ENDLOOP.""")

# Etiket (Ruling 14): belgeyi gören ekler, belge başına en çok 20; küçük harf, # olmadan, en çok 40 karakter
# (istemci düzeltir, sunucu denetler); ekleyen ya da yönetici siler.
TAG = Bo(
    folder=K, pool="ZBP_R_DH_TAG", auth="self", audit=False, instance_auth=True,
    root_ops="create; internal update; delete;", dcl="_Visible.Uname = aspect user",
    root=Ent("Tag", "Tag", "zdh_tag",
             [("doc_id", "DocId"), ("tag", "Tag"), ("created_by", "CreatedBy"), ("created_at", "CreatedAt")],
             ["doc_id", "tag"], "Tag", readonly=["CreatedBy", "CreatedAt"], title="Tag", assocs=[_VISIBLE],
             extra_bdef="  determination setCreated on modify { create; }\n"
                        "  validation validateTag on save { create; }"),
    children=[],
    handler_defs=_defs("Tag", [("set_created", "setCreated")], [("validate_tag", "validateTag")]),
    handler_impls=_stamp("Tag", ["CreatedBy", "CreatedAt"]) + f"""
  METHOD validate_tag.
    CONSTANTS lc_max TYPE i VALUE 20.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_row).
      " Kayıtlı etiketler + bu işlemde eklenenler (aynı belge).
      SELECT COUNT(*) FROM zdh_tag WHERE doc_id = @ls_row-DocId AND tag <> @ls_row-Tag INTO @DATA(lv_saved).
      DATA(lv_new) = REDUCE i( INIT n = 0 FOR k IN keys WHERE ( DocId = ls_row-DocId ) NEXT n = n + 1 ).
      " Sabit uzunluklu alanda CA sondaki boşlukları da sayar: karşılaştırma sıkıştırılmış metinle yapılır.
      DATA(lv_tag) = condense( CONV string( ls_row-Tag ) ).
      IF lv_tag = `` OR ls_row-Tag <> to_lower( ls_row-Tag ) OR lv_tag CA '# '.
        {_fail("Tag", "zcx_dh=>create( iv_msgno = '011' iv_v1 = 'Tag' iv_v2 = ls_row-Tag )")}
      ELSEIF lo_auth->can_read( ls_row-DocId ) = abap_false.
        {_fail("Tag", "zcx_dh=>create( iv_msgno = '040' )")}
      ELSEIF lv_saved + lv_new > lc_max.
        {_fail("Tag", "zcx_dh=>create( iv_msgno = '110' iv_v1 = lc_max )")}
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth("Tag", "ls_row-CreatedBy = sy-uname OR lo_auth->is_admin( ) = abap_true"))


def _own_bo(view, alias, table, fields, keys, extra_check, label):
    """Kişinin kendi satırı (favori, takip): yalnız kendisi ekler/siler, yalnız kendisininkini görür."""
    return Bo(
        folder=K, pool=f"ZBP_R_DH_{view.upper()}", auth="self", audit=False, instance_auth=True,
        root_ops="create; internal update; delete;", dcl="Uname = aspect user",
        root=Ent(view, alias, table, fields, keys, label, readonly=["CreatedAt"], title=fields[1][1],
                 extra_bdef="  determination setCreated on modify { create; }\n"
                            f"  validation validateOwn on save {{ create; }}"),
        children=[],
        handler_defs=_defs(alias, [("set_created", "setCreated")], [("validate_own", "validateOwn")]),
        handler_impls=_stamp(alias, ["CreatedAt"]) + f"""
  METHOD validate_own.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_row).
      IF ls_row-Uname <> sy-uname OR {extra_check}.
        {_fail(alias, "zcx_dh=>create( iv_msgno = '040' )")}
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth(alias, "ls_row-Uname = sy-uname"))


FAVORITE = _own_bo("Favorite", "Favorite", "zdh_fav",
                   [("uname", "Uname"), ("doc_id", "DocId"), ("created_at", "CreatedAt")], ["uname", "doc_id"],
                   "lo_auth->can_read( ls_row-DocId ) = abap_false", "Favorite")
FOLLOW = _own_bo("Follow", "Follow", "zdh_follow",
                 [("uname", "Uname"), ("obj_kind", "ObjKind"), ("obj_id", "ObjId"), ("created_at", "CreatedAt")],
                 ["uname", "obj_kind", "obj_id"],
                 "( ls_row-ObjKind <> 'D' AND ls_row-ObjKind <> 'F' ) "
                 "OR ( ls_row-ObjKind = 'D' AND lo_auth->can_read( ls_row-ObjId ) = abap_false )", "Follow")

# Kayıtlı arama (M7d Ruling 4): kişi kendi aramasını ekler ve siler; paylaşılanı herkes görür.
SAVEDSEARCH = Bo(
    folder=K, pool="ZBP_R_DH_SAVEDSEARCH", auth="self", audit=False, instance_auth=True,
    root_ops="create; internal update; delete;", dcl="Uname = aspect user or Shared = 'X'",
    root=Ent("SavedSearch", "SavedSearch", "zdh_saved_srch",
             [("srch_id", "SrchId"), ("uname", "Uname"), ("name", "Name"), ("criteria", "Criteria"),
              ("shared", "Shared"), ("created_at", "CreatedAt")],
             ["srch_id"], "Saved search", uuid_key="srch_id", readonly=["Uname", "CreatedAt"], title="Name",
             extra_bdef="  determination setCreated on modify { create; }\n"
                        "  validation validateSearch on save { create; }"),
    children=[],
    handler_defs=_defs("SavedSearch", [("set_created", "setCreated")], [("validate_search", "validateSearch")]),
    handler_impls=_stamp("SavedSearch", ["Uname", "CreatedAt"]) + f"""
  METHOD validate_search.
    READ ENTITIES OF zr_dh_savedsearch IN LOCAL MODE
      ENTITY SavedSearch FIELDS ( Name Criteria ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF condense( ls_row-Name ) = ``.
        {_fail("SavedSearch", "zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Name' )")}
      ELSEIF strlen( ls_row-Criteria ) > 4000.
        {_fail("SavedSearch", "zcx_dh=>create( iv_msgno = '011' iv_v1 = 'Criteria' iv_v2 = '> 4000' )")}
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth("SavedSearch", "ls_row-Uname = sy-uname"))

# İlişki (Ruling 12): iki belgeyi de gören ve kaynak belgede CH izni olan ekler; ekleyen, CH sahibi ya da yönetici siler.
DOCREL = Bo(
    folder=K, pool="ZBP_R_DH_DOCRELATION", auth="self", audit=False, instance_auth=True,
    root_ops="create; internal update; delete;", dcl="_Visible.Uname = aspect user",
    root=Ent("DocRelation", "DocRelation", "zdh_doc_rel",
             [("doc_id", "DocId"), ("rel_doc_id", "RelDocId"), ("rel_kind", "RelKind"), ("created_by", "CreatedBy"),
              ("created_at", "CreatedAt")],
             ["doc_id", "rel_doc_id"], "Document relation", readonly=["CreatedBy", "CreatedAt"], title="RelKind",
             assocs=[_VISIBLE],
             extra_bdef="  determination setCreated on modify { create; }\n"
                        "  validation validateRelation on save { create; }"),
    children=[],
    handler_defs=_defs("DocRelation", [("set_created", "setCreated")], [("validate_relation", "validateRelation")]),
    handler_impls=_stamp("DocRelation", ["CreatedBy", "CreatedAt"]) + f"""
  METHOD validate_relation.
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT keys INTO DATA(ls_row).
      IF ls_row-DocId = ls_row-RelDocId.
        {_fail("DocRelation", "zcx_dh=>create( iv_msgno = '111' )")}
      ELSEIF lo_auth->can_read( ls_row-RelDocId ) = abap_false
          OR lo_auth->can_doc( iv_doc_id = ls_row-DocId iv_action = 'CH' ) = abap_false.
        {_fail("DocRelation", "zcx_dh=>create( iv_msgno = '040' )")}
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth("DocRelation", "ls_row-CreatedBy = sy-uname OR lo_auth->is_admin( ) = abap_true "
                 "OR lo_auth->can_doc( iv_doc_id = ls_row-DocId iv_action = 'CH' ) = abap_true"))

# İşaret (plan M4 Ruling 1): belgeyi gören ekler; metin ve geometriyi yalnız sahibi değiştirir, sahibi ya da yönetici siler.
MARKUP = Bo(
    folder=K, pool="ZBP_R_DH_MARKUP", auth="self", audit=False, instance_auth=True,
    root_ops="create; update; delete;", dcl="_Visible.Uname = aspect user",
    root=Ent("Markup", "Markup", "zdh_markup",
             [("mark_id", "MarkId"), ("doc_id", "DocId"), ("ver_no", "VerNo"), ("page_no", "PageNo"), ("kind", "Kind"),
              ("geom", "Geom"), ("color", "Color"), ("text", "Text"), ("stamp", "Stamp"),
              ("created_by", "CreatedBy"), ("created_at", "CreatedAt")],
             ["mark_id"], "Markup", uuid_key="mark_id", readonly=["CreatedBy", "CreatedAt", "IsMine"],
             title="Kind", assocs=[_VISIBLE, _user_assoc("CreatedBy")],
             # Arayüz: yalnız sahibinin işaretinde sil düğmesi açık (sunucu 131 ile yine denetler).
             calc_fields=[("cast( case when created_by = $session.user then 'X' else ' ' end as abap_boolean )", "IsMine")],
             proj_extra_fields=["_CreatedByUser.Name as CreatedByName"],
             extra_bdef="  determination setCreated on modify { create; }\n"
                        "  validation validateMarkup on save { create; update; }"),
    children=[],
    handler_defs=_defs("Markup", [("set_created", "setCreated")], [("validate_markup", "validateMarkup")]),
    handler_impls=_stamp("Markup", ["CreatedBy", "CreatedAt"]) + f"""
  METHOD validate_markup.
    READ ENTITIES OF zr_dh_markup IN LOCAL MODE
      ENTITY Markup ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF lo_auth->can_read( ls_row-DocId ) = abap_false.
        {_fail("Markup", "zcx_dh=>create( iv_msgno = '040' )")}
        CONTINUE.
      ENDIF.
      TRY.
          zcl_dh_markup=>validate( VALUE #( mark_id = ls_row-MarkId doc_id = ls_row-DocId ver_no = ls_row-VerNo
                                            page_no = ls_row-PageNo kind = ls_row-Kind geom = ls_row-Geom
                                            color = ls_row-Color text = ls_row-Text stamp = ls_row-Stamp ) ).
        CATCH zcx_dh INTO DATA(lx).
          {_fail("Markup", "lx")}
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.
""" + _inst_auth("Markup", "ls_row-CreatedBy = sy-uname", ops=("update", "delete"), msgno="131", admin_delete=True))

OBJECTS += [(K, clas_xml("ZCL_DH_MARKUP", "DocHub document markup rules", tests=True)),
            (K, clas_xml("ZCL_DH_DOCX", "DocHub DOCX tracked changes", tests=True)),
            (K, clas_xml("ZCL_DH_JWT", "DocHub JSON web token HS256", tests=True)),
            (K, intf_xml("ZIF_DH_SECRET", "DocHub secret store")),
            (K, clas_xml("ZCL_DH_SECRET", "DocHub secret store (SSF envelope)")),
            (K, intf_xml("ZIF_DH_OO_FETCH", "DocHub OnlyOffice server calls")),
            (K, clas_xml("ZCL_DH_OO_FETCH", "DocHub OnlyOffice server calls (SM59)")),
            (K, clas_xml("ZCL_DH_OO", "DocHub OnlyOffice sessions and callback", tests=True)),
            (K, clas_xml("ZCL_DH_OO_HTTP", "DocHub OnlyOffice file and callback (ICF)", tests=True)),
            (K, prog_xml("ZDH_OO_SECRET", "DocHub OnlyOffice JWT secret entry", [("P_KEY", "Secret key"), ("P_VALUE", "Secret value")])),
            (K, clas_xml("ZCL_DH_FINAL", "DocHub final version job", tests=True)),
            (K, prog_xml("ZDH_FINAL_JOB", "DocHub final version job", [("P_TEST", "Test run (no changes)")]))]

for _bo in (COMMENT, TAG, FAVORITE, FOLLOW, DOCREL, MARKUP, SAVEDSEARCH):
    OBJECTS += build(_bo, tests=True)

# ---------------------------------------------------------------- Elle yazılı: paylaşım, bildirim, salt okuma görünümleri
from abapgit_gen import dcls_xml, bdef_xml, raw, _aff_meta, _wrap  # noqa: E402
OBJECTS += [
    (K, ddls_xml("ZI_DH_DocManager", "DocHub document unit manager")),
    (K, ddls_xml("ZR_DH_Share", "DocHub share")),
    (K, ddls_xml("ZC_DH_Share", "DocHub share", "P")),
    (K, ddls_xml("ZA_DH_ShareCreate", "DocHub share request", "A")),
    (K, ddls_xml("ZA_DH_ShareResult", "DocHub share created", "A")),
    (K, dcls_xml("ZC_DH_Share", "DocHub share access")),
    (K, bdef_xml("ZR_DH_Share", "DocHub share")),
    (K, bdef_xml("ZC_DH_Share", "DocHub share projection")),
    (K, clas_xml("ZBP_R_DH_SHARE", "DocHub share behavior", tests=True)),
    (K, ddls_xml("ZR_DH_Notification", "DocHub notification")),
    (K, ddls_xml("ZC_DH_Notification", "DocHub notification", "P")),
    (K, dcls_xml("ZC_DH_Notification", "DocHub notification access")),
    (K, bdef_xml("ZR_DH_Notification", "DocHub notification")),
    (K, bdef_xml("ZC_DH_Notification", "DocHub notification projection")),
    (K, clas_xml("ZBP_R_DH_NOTIFICATION", "DocHub notification behavior", tests=True)),
    (K, ddls_xml("ZC_DH_DocGrant", "DocHub document grant")),
    (K, dcls_xml("ZC_DH_DocGrant", "DocHub document grant access")),
    (K, ddls_xml("ZC_DH_ShareOpen", "DocHub share open")),
    (K, dcls_xml("ZC_DH_ShareOpen", "DocHub share open access")),
    (K, ddls_xml("ZC_DH_NotifCount", "DocHub unread notifications")),
    (K, dcls_xml("ZC_DH_NotifCount", "DocHub unread notifications access")),
    (K, ddls_xml("ZC_DH_DocAccessLog", "DocHub document access log")),
    (K, dcls_xml("ZC_DH_DocAccessLog", "DocHub document access log access")),
    (K, ddls_xml("ZC_DH_ShareKpi", "DocHub share KPIs", "Q")),
    (K, ddls_xml("ZC_DH_ShareOpenDaily", "DocHub share opens per day", "Q")),
    (K, ddls_xml("ZC_DH_ShareRules", "DocHub external share rules", "Q")),
]

# ---------------------------------------------------------------- Servis ZUI_DH_COLLAB (bağlama ZUI_DH_COLLAB_O4: docs/kurulum.md)
COLLAB_EXPOSE = [
    ("ZC_DH_Markup", "Markup"), ("ZC_DH_Comment", "Comment"), ("ZC_DH_Tag", "Tag"), ("ZC_DH_Favorite", "Favorite"), ("ZC_DH_Follow", "Follow"),
    ("ZC_DH_DocRelation", "DocRelation"), ("ZC_DH_DocRelated", "DocRelated"), ("ZC_DH_DocGrant", "DocGrant"),
    ("ZC_DH_Share", "Share"), ("ZC_DH_ShareOpen", "ShareOpen"), ("ZC_DH_ShareKpi", "ShareKpi"),
    ("ZC_DH_ShareOpenDaily", "ShareOpenDaily"), ("ZC_DH_ShareRules", "ShareRules"),
    ("ZC_DH_Notification", "Notification"), ("ZC_DH_NotifCount", "NotifCount"),
    ("ZC_DH_DocTrack", "DocTrack"), ("ZC_DH_DocTrackSummary", "DocTrackSummary"), ("ZC_DH_DocAccess", "DocAccess"),
    ("ZC_DH_DocAccessLog", "DocAccessLog"), ("ZI_DH_WfUserVH", "UserName"),
    ("ZC_DH_DocChange", "DocChange"), ("ZC_DH_DocText", "DocText"), ("ZC_DH_CollabVersion", "CollabVersion"),
    ("ZC_DH_DocWork", "DocWork"), ("ZC_DH_SavedSearch", "SavedSearch"),
]
OBJECTS += [
    (K, ("zui_dh_collab.srvd.xml", _wrap("LCL_OBJECT_SRVD", _aff_meta("SRVD", "ZUI_DH_COLLAB", "SRVD/SRV",
                                                                      "DocHub collaboration service")))),
    (K, raw("zui_dh_collab.srvd.srvdsrv", "@EndUserText.label: 'DocHub collaboration service'\n"
            "define service ZUI_DH_COLLAB {\n"
            + "\n".join(f"  expose {v:<22} as {n};" for v, n in COLLAB_EXPOSE) + "\n}\n")),
]
