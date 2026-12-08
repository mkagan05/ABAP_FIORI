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
    "! @raising zcx_dh | 040 yetki yok
    METHODS check
      IMPORTING iv_action  TYPE zdh_action
                iv_doctype TYPE zdh_doctype
                iv_org_id  TYPE zdh_uuid
      RAISING   zcx_dh.
    METHODS is_admin RETURNING VALUE(rv) TYPE abap_bool.
    METHODS constructor IMPORTING iv_uname TYPE syuname.
  PRIVATE SECTION.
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

  METHOD check.
    IF can( iv_action = iv_action iv_doctype = iv_doctype iv_org_id = iv_org_id ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' iv_v1 = iv_action iv_v2 = iv_doctype ).
    ENDIF.
  ENDMETHOD.

  METHOD is_admin.
    AUTHORITY-CHECK OBJECT 'ZDH_APP' FOR USER mv_uname ID 'ACTVT' FIELD '02'.
    rv = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.
ENDCLASS.
