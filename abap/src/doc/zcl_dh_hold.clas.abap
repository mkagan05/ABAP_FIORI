"! <p class="shorttext synchronized">DocHub legal hold</p>
"! Plan M8 Task 1 (tasarım §1): hukuki kilit koyma/kaldırma kuralları ve kilitli belgenin
"! silinmesini, çöpe atılmasını ve imha adayı olmasını engelleyen denetim.
CLASS zcl_dh_hold DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Yönetici (ZDH_APP 02) ya da rollerde APP/HOLD izni.
    CLASS-METHODS may_hold
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv) TYPE abap_bool.
    "! @raising zcx_dh | 040 izin yok; 168 gerekçe boş; 173 tür izin vermiyor; 174 zaten kilitli; 040 belge yok ya da izin yok
    CLASS-METHODS check_place
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_reason TYPE csequence
      RAISING   zcx_dh.
    "! @raising zcx_dh | 040 izin yok; 168 gerekçe boş; 174 kilitli değil; 040 belge yok ya da izin yok
    CLASS-METHODS check_release
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_reason TYPE csequence
      RAISING   zcx_dh.
    "! @raising zcx_dh | 172 belge hukuki kilit altında
    CLASS-METHODS assert_not_held
      IMPORTING iv_doc TYPE zdh_uuid
      RAISING   zcx_dh.
    CLASS-METHODS is_held
      IMPORTING iv_doc    TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-METHODS common
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_reason TYPE csequence
      RETURNING VALUE(rs) TYPE zdh_doc
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_hold IMPLEMENTATION.
  METHOD may_hold.
    DATA(lo_auth) = zcl_dh_auth=>get( iv_uname ).
    rv = xsdbool( lo_auth->is_admin( ) = abap_true
                  OR lo_auth->app_allowed( iv_area = 'APP' iv_code = `HOLD` ) = abap_true ).
  ENDMETHOD.

  METHOD common.
    IF may_hold( ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
    DATA(lv_reason) = condense( CONV string( iv_reason ) ).
    IF lv_reason IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '168' iv_v1 = 'Reason' ).
    ENDIF.
    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @iv_doc INTO @rs.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
    ENDIF.
  ENDMETHOD.

  METHOD check_place.
    DATA(ls_doc) = common( iv_doc = iv_doc iv_reason = iv_reason ).
    SELECT SINGLE hold_allowed FROM zdh_dtype WHERE doctype = @ls_doc-doctype INTO @DATA(lv_allowed).
    IF lv_allowed <> abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '173' iv_v1 = ls_doc-doctype ).
    ENDIF.
    IF ls_doc-hold = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '174' ).
    ENDIF.
  ENDMETHOD.

  METHOD check_release.
    DATA(ls_doc) = common( iv_doc = iv_doc iv_reason = iv_reason ).
    IF ls_doc-hold <> abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '174' ).
    ENDIF.
  ENDMETHOD.

  METHOD assert_not_held.
    IF is_held( iv_doc ) = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '172' ).
    ENDIF.
  ENDMETHOD.

  METHOD is_held.
    SELECT SINGLE hold FROM zdh_doc WHERE doc_id = @iv_doc INTO @rv.
  ENDMETHOD.
ENDCLASS.
