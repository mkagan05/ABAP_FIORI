"! Varsayılan yürütücü: sap → ZCL_DH_WF_FCALL; code → izin listesindeki ZIF_DH_WF_ACTION sınıfı.
CLASS lcl_exec DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_exec.
  PRIVATE SECTION.
    METHODS run_code
      IMPORTING is_row    TYPE zdh_wf_queue
                is_env    TYPE zcl_dh_wf_engine=>ty_sys_env
      RETURNING VALUE(rs) TYPE zcl_dh_wf_fcall=>ty_result.
ENDCLASS.

CLASS lcl_exec IMPLEMENTATION.
  METHOD lif_exec~execute.
    CASE is_row-kind.
      WHEN 'sap'.
        rs = zcl_dh_wf_fcall=>call( is_set = is_env-set io_vars = is_env-vars io_env = is_env-vars ).
      WHEN 'code'.
        rs = run_code( is_row = is_row is_env = is_env ).
      WHEN OTHERS.
        rs-message = zcx_dh=>create( iv_msgno = '190' )->get_text( ).
    ENDCASE.
  ENDMETHOD.

  METHOD run_code.
    DATA lo_action TYPE REF TO zif_dh_wf_action.
    DATA lt_out TYPE zcl_dh_wf_engine=>tt_sys_map.
    DATA(lv_class) = is_env-set-class.
    IF zcl_dh_wf_iface=>is_allowed_class( lv_class ) = abap_false.
      rs-message = zcx_dh=>create( iv_msgno = '185' iv_v1 = lv_class )->get_text( ).
      RETURN.
    ENDIF.
    TRY.
        " Her O parametresi bağlama verilir (eşlenmemişse değişkensiz): yoksa sınıfın set'i 179 verir.
        LOOP AT zcl_dh_wf_iface=>class_params( lv_class ) INTO DATA(ls_param) WHERE direction = 'O'.
          DATA(lv_param) = to_upper( condense( CONV string( ls_param-name ) ) ).
          READ TABLE is_env-set-out INTO DATA(ls_map) WITH KEY param = lv_param.
          APPEND VALUE #( param = lv_param var = COND #( WHEN sy-subrc = 0 THEN ls_map-var ) ) TO lt_out.
        ENDLOOP.
        DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars  = is_env-vars
                                          it_in    = is_env-set-in
                                          it_out   = lt_out
                                          is_doc   = is_env-doc
                                          it_index = is_env-index
                                          iv_inst  = is_row-inst_id
                                          iv_step  = is_row-step_id ).
        CREATE OBJECT lo_action TYPE (lv_class).
        lo_action->execute( lo_ctx ).
        lo_ctx->apply_out( ).
        rs-ok = abap_true.
      CATCH zcx_dh INTO DATA(lx_dh).
        rs-message = zcl_dh_wf_runner=>safe_text( ix_error = lx_dh iv_class = lv_class ).
      CATCH cx_root INTO DATA(lx_root).
        " Sınıfın beklenmeyen istisnası: metni değer içerebilir, yalnız sınıf adları.
        rs-message = zcx_dh=>create(
          iv_msgno = '189'
          iv_v1    = |{ lv_class } { cl_abap_typedescr=>describe_by_object_ref( lx_root )->get_relative_name( ) }| )->get_text( ).
    ENDTRY.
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
