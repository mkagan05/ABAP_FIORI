"! Varsayılan çağırıcı: CALL FUNCTION ... PARAMETER-TABLE ... EXCEPTION-TABLE.
"! Klasik istisnalar FUPARAREF'ten (PARAMTYPE X) 1'den numaralanır; ERROR_MESSAGE 98, OTHERS 99.
CLASS lcl_sap_caller DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_fcaller.
ENDCLASS.

CLASS lcl_sap_caller IMPLEMENTATION.
  METHOD zif_dh_wf_fcaller~call.
    DATA lt_etab TYPE abap_func_excpbind_tab.
    DATA lv_no TYPE i.
    CLEAR ev_exc.
    SELECT parameter FROM fupararef
      WHERE funcname = @iv_func AND r3state = 'A' AND paramtype = 'X'
      INTO TABLE @DATA(lt_exc).
    LOOP AT lt_exc INTO DATA(ls_exc).
      lv_no = lv_no + 1.
      INSERT VALUE #( name = ls_exc-parameter value = lv_no ) INTO TABLE lt_etab.
    ENDLOOP.
    INSERT VALUE #( name = 'ERROR_MESSAGE' value = 98 ) INTO TABLE lt_etab.
    INSERT VALUE #( name = 'OTHERS' value = 99 ) INTO TABLE lt_etab.
    CALL FUNCTION iv_func PARAMETER-TABLE ct_ptab EXCEPTION-TABLE lt_etab.
    IF sy-subrc <> 0.
      DATA(lv_subrc) = sy-subrc.
      LOOP AT lt_etab INTO DATA(ls_etab) WHERE value = lv_subrc.
        ev_exc = ls_etab-name.
        EXIT.
      ENDLOOP.
      IF ev_exc IS INITIAL.
        ev_exc = `OTHERS`.
      ENDIF.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
