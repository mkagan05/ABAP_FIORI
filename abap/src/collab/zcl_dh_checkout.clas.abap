"! <p class="shorttext synchronized">DocHub document check-out rules</p>
"! Teslim al / teslim et (plan M3 Task 2, Ruling 7). Teslim alan dışındakiler belgeye yazamaz
"! (yeni sürüm, indeks, klasör, çöpe atma). Teslim et: teslim alan; başkasınınkini yalnız yönetici.
CLASS zcl_dh_checkout DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_check_in,
             doc    TYPE zdh_doc,
             forced TYPE abap_bool,
           END OF ty_check_in.

    "! Başkası teslim aldıysa 097 (&1 = teslim alan).
    CLASS-METHODS check_write
      IMPORTING is_doc  TYPE zdh_doc
                iv_user TYPE syuname
      RAISING   zcx_dh.
    "! Teslim alınmışsa 098.
    CLASS-METHODS check_out
      IMPORTING is_doc      TYPE zdh_doc
                iv_user     TYPE syuname
                iv_now      TYPE timestampl
      RETURNING VALUE(rs)   TYPE zdh_doc
      RAISING   zcx_dh.
    "! Teslim alınmamışsa 099; başkasınınkini yalnız yönetici (forced), değilse 097.
    CLASS-METHODS check_in
      IMPORTING is_doc      TYPE zdh_doc
                iv_user     TYPE syuname
                iv_is_admin TYPE abap_bool
      RETURNING VALUE(rs)   TYPE ty_check_in
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_checkout IMPLEMENTATION.
  METHOD check_write.
    IF is_doc-co_by IS NOT INITIAL AND is_doc-co_by <> iv_user.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '097' iv_v1 = is_doc-co_by ).
    ENDIF.
  ENDMETHOD.

  METHOD check_out.
    IF is_doc-co_by IS NOT INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '098' ).
    ENDIF.
    rs = is_doc.
    rs-co_by = iv_user.
    rs-co_at = iv_now.
  ENDMETHOD.

  METHOD check_in.
    IF is_doc-co_by IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '099' ).
    ENDIF.
    IF is_doc-co_by <> iv_user.
      IF iv_is_admin = abap_false.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '097' iv_v1 = is_doc-co_by ).
      ENDIF.
      rs-forced = abap_true.
    ENDIF.
    rs-doc = is_doc.
    CLEAR: rs-doc-co_by, rs-doc-co_at.
  ENDMETHOD.
ENDCLASS.
