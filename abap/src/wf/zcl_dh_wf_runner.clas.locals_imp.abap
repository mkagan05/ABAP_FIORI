"! Varsayılan yürütücü: ZCL_DH_WF_RUNNER=>EXECUTE (sap → ZCL_DH_WF_FCALL; code → izin listesindeki
"! ZIF_DH_WF_ACTION sınıfı).
CLASS lcl_exec DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_exec.
ENDCLASS.

CLASS lcl_exec IMPLEMENTATION.
  METHOD lif_exec~execute.
    rs = zcl_dh_wf_runner=>execute( iv_kind = is_row-kind
                                    is_env  = is_env
                                    iv_inst = is_row-inst_id
                                    iv_step = is_row-step_id ).
  ENDMETHOD.
ENDCLASS.

"! Varsayılan BAPI COMMIT: WAIT ile; güncelleme görevi hatası RETURN'de E/A gelir.
CLASS lcl_commit DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_commit.
ENDCLASS.

CLASS lcl_commit IMPLEMENTATION.
  METHOD lif_commit~commit.
    DATA ls_return TYPE bapiret2.
    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING
        wait   = abap_true
      IMPORTING
        return = ls_return.
    IF ls_return-type = 'E' OR ls_return-type = 'A'.
      rv_error = COND #( WHEN ls_return-message IS NOT INITIAL THEN ls_return-message
                         ELSE |{ ls_return-id } { ls_return-number }| ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
