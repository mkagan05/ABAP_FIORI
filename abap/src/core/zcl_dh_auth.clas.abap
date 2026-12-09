"! DocHub yetkisi: DocHub rol tabloları (ZI_DH_UserScope) ve belge görünürlüğü
"! (ZI_DH_DocVisible). PFCG yalnız uygulamaya giriş (16) ve yönetim (02) için: ZDH_APP.
CLASS zcl_dh_auth DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_dh_visibility.
    ALIASES can_read FOR zif_dh_visibility~can_read.

    CLASS-METHODS get
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_auth.
    "! Kullanıcının bu birim ve belge türü için işlem izni var mı ('*' tür joker).
    METHODS can
      IMPORTING iv_action  TYPE zdh_action
                iv_doctype TYPE zdh_doctype
                iv_org_id  TYPE zdh_uuid
      RETURNING VALUE(rv)  TYPE abap_bool.
    "! Belge düzeyinde işlem: belgenin birimi ve türü için kapsam ya da süresi dolmamış belgeye özel izin
    "! (V, D → RD; E → RD, UP, CH; silme ve paylaşma izinle verilmez — plan M3 Ruling 5).
    METHODS can_doc
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_action TYPE zdh_action
      RETURNING VALUE(rv) TYPE abap_bool.
    "! @raising zcx_dh | 040 yetki yok
    METHODS check
      IMPORTING iv_action  TYPE zdh_action
                iv_doctype TYPE zdh_doctype
                iv_org_id  TYPE zdh_uuid
      RAISING   zcx_dh.
    "! ZDH_APP ACTVT 02. Birim testleri set_admin_double ile sabitleyebilir.
    METHODS is_admin RETURNING VALUE(rv) TYPE abap_bool.
    METHODS constructor IMPORTING iv_uname TYPE syuname.
    "! Yalnız birim testleri için: is_admin sonucunu sabitler.
    CLASS-METHODS set_admin_double IMPORTING iv_admin TYPE abap_bool.
    "! Yalnız birim testleri için.
    CLASS-METHODS clear_admin_double.
  PRIVATE SECTION.
    CLASS-DATA gv_admin_double TYPE abap_bool.
    CLASS-DATA gv_admin_double_set TYPE abap_bool.
    DATA mv_uname TYPE syuname.
ENDCLASS.

CLASS zcl_dh_auth IMPLEMENTATION.
  METHOD get.
    ro = NEW #( iv_uname ).
  ENDMETHOD.

  METHOD constructor.
    mv_uname = iv_uname.
  ENDMETHOD.

  METHOD zif_dh_visibility~can_read.
    SELECT SINGLE @abap_true FROM zi_dh_docvisible
      WHERE docid = @iv_doc_id AND uname = @mv_uname
      INTO @rv.
  ENDMETHOD.

  METHOD can.
    SELECT SINGLE @abap_true FROM zi_dh_userscope
      WHERE uname = @mv_uname
        AND action = @iv_action
        AND orgid = @iv_org_id
        AND ( doctype = @iv_doctype OR doctype = '*' )
      INTO @rv.
  ENDMETHOD.

  METHOD can_doc.
    SELECT SINGLE doctype, org_id FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @DATA(ls_doc).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    IF can( iv_action = iv_action iv_doctype = ls_doc-doctype iv_org_id = ls_doc-org_id ) = abap_true.
      rv = abap_true.
      RETURN.
    ENDIF.
    SELECT SINGLE perm FROM zdh_doc_grant
      WHERE doc_id = @iv_doc_id AND uname = @mv_uname AND valid_to >= @sy-datum
      INTO @DATA(lv_perm).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    rv = SWITCH #( iv_action WHEN 'RD' THEN abap_true
                             WHEN 'UP' OR 'CH' THEN xsdbool( lv_perm = 'E' )
                             ELSE abap_false ).
  ENDMETHOD.

  METHOD check.
    IF can( iv_action = iv_action iv_doctype = iv_doctype iv_org_id = iv_org_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = iv_action iv_v2 = iv_doctype ).
    ENDIF.
  ENDMETHOD.

  METHOD set_admin_double.
    gv_admin_double = iv_admin.
    gv_admin_double_set = abap_true.
  ENDMETHOD.

  METHOD clear_admin_double.
    CLEAR: gv_admin_double, gv_admin_double_set.
  ENDMETHOD.

  METHOD is_admin.
    IF gv_admin_double_set = abap_true.
      rv = gv_admin_double.
      RETURN.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'ZDH_APP' FOR USER mv_uname ID 'ACTVT' FIELD '02'.
    rv = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.
ENDCLASS.
