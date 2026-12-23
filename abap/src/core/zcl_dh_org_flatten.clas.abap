"! ZDH_ORG_FLAT'ı baştan üretir: her birim için kendisi (depth 0) ve tüm üstleri.
CLASS zcl_dh_org_flatten DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! @raising zcx_dh | 042 ağaçta döngü
    CLASS-METHODS rebuild RAISING zcx_dh.
ENDCLASS.

CLASS zcl_dh_org_flatten IMPLEMENTATION.
  METHOD rebuild.
    TYPES: BEGIN OF ty_node,
             org_id    TYPE zdh_uuid,
             parent_id TYPE zdh_uuid,
           END OF ty_node.
    DATA lt_nodes TYPE HASHED TABLE OF ty_node WITH UNIQUE KEY org_id.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_seen TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    DATA lv_current TYPE zdh_uuid.
    DATA lv_depth TYPE i.

    SELECT org_id, parent_id FROM zdh_org INTO TABLE @lt_nodes.

    LOOP AT lt_nodes INTO DATA(ls_node).
      CLEAR lt_seen.
      lv_current = ls_node-org_id.
      lv_depth = 0.
      WHILE lv_current IS NOT INITIAL.
        INSERT lv_current INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          RAISE EXCEPTION zcx_dh=>create( iv_msgno = '042' iv_v1 = ls_node-org_id ).
        ENDIF.
        " Var olmayan bir üst birime işaret eden kayıt zinciri orada keser.
        READ TABLE lt_nodes INTO DATA(ls_parent) WITH TABLE KEY org_id = lv_current.
        IF sy-subrc <> 0.
          EXIT.
        ENDIF.
        APPEND VALUE #( ancestor_id = lv_current org_id = ls_node-org_id depth = lv_depth ) TO lt_flat.
        lv_current = ls_parent-parent_id.
        lv_depth = lv_depth + 1.
      ENDWHILE.
    ENDLOOP.

    DELETE FROM zdh_org_flat.
    IF lt_flat IS NOT INITIAL.
      INSERT zdh_org_flat FROM TABLE @lt_flat.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
