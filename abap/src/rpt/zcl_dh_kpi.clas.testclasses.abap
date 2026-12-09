CLASS ltcl_kpi DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_d1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_d3 TYPE zdh_uuid VALUE '000000000000000000000000000000D3'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS value_of
      IMPORTING it_kpi    TYPE zcl_dh_kpi=>tt_kpi
                iv_kpi    TYPE zdh_kpi
      RETURNING VALUE(rv) TYPE zdh_kpi_snap-value.
    METHODS ts
      IMPORTING iv_date   TYPE d
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS docs_counts_active_only FOR TESTING.
    METHODS bytes_sums_current_version FOR TESTING.
    METHODS uplm_counts_new_docs_in_month FOR TESTING.
    METHODS miss_counts_doc_missing_value FOR TESTING.
    METHODS snapshot_overwrites_same_day FOR TESTING.
    METHODS kpi_pending_and_sla FOR TESTING.
ENDCLASS.

CLASS ltcl_kpi IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_DTFLD' ) ( 'ZDH_INDEX' ) ( 'ZDH_KPI_SNAP' )
      ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD ts.
    CONVERT DATE iv_date TIME '120000' INTO TIME STAMP DATA(lv_ts) TIME ZONE sy-zonlo.
    rv = lv_ts.
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    go_env->clear_doubles( ).
    " D1: etkin, 2 sürüm (geçerli 2), zorunlu alan dolu. D2: etkin, 1 sürüm, zorunlu alan boş. D3: çöpte.
    lt_doc = VALUE #( ( doc_id = c_d1 doctype = 'INVOICE' status = 'A' cur_ver = 2 )
                      ( doc_id = c_d2 doctype = 'INVOICE' status = 'A' cur_ver = 1 )
                      ( doc_id = c_d3 doctype = 'INVOICE' status = 'T' cur_ver = 1 ) ).
    lt_ver = VALUE #( ( doc_id = c_d1 ver_no = 1 file_size = 100 uploaded_at = ts( '20261015' ) )
                      ( doc_id = c_d1 ver_no = 2 file_size = 300 uploaded_at = ts( '20261120' ) )
                      ( doc_id = c_d2 ver_no = 1 file_size = 50 uploaded_at = ts( '20261105' ) )
                      ( doc_id = c_d3 ver_no = 1 file_size = 999 uploaded_at = ts( '20261106' ) ) ).
    lt_fld = VALUE #( ( doctype = 'INVOICE' fieldname = 'VENDOR' required = abap_true )
                      ( doctype = 'INVOICE' fieldname = 'NOTE' required = abap_false ) ).
    lt_idx = VALUE #( ( doc_id = c_d1 fieldname = 'VENDOR' value_s = '100815' )
                      ( doc_id = c_d2 fieldname = 'NOTE' value_s = 'X' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_fld ).
    go_env->insert_test_data( lt_idx ).
  ENDMETHOD.

  METHOD value_of.
    READ TABLE it_kpi INTO DATA(ls_kpi) WITH KEY kpi = iv_kpi.
    cl_abap_unit_assert=>assert_subrc( exp = 0 msg = |KPI { iv_kpi } yok| ).
    rv = ls_kpi-value.
  ENDMETHOD.

  METHOD docs_counts_active_only.
    cl_abap_unit_assert=>assert_equals(
      act = value_of( it_kpi = zcl_dh_kpi=>compute( '20261130' ) iv_kpi = zcl_dh_kpi=>gc_kpi-docs ) exp = 2 ).
  ENDMETHOD.

  METHOD bytes_sums_current_version.
    " D1 geçerli sürüm 300 + D2 50; eski sürüm ve çöpteki belge sayılmaz.
    cl_abap_unit_assert=>assert_equals(
      act = value_of( it_kpi = zcl_dh_kpi=>compute( '20261130' ) iv_kpi = zcl_dh_kpi=>gc_kpi-bytes ) exp = 350 ).
  ENDMETHOD.

  METHOD uplm_counts_new_docs_in_month.
    " Kasım: D2 ve D3 ilk sürümleri; D1'in Kasım'daki 2. sürümü yeni belge değildir.
    cl_abap_unit_assert=>assert_equals(
      act = value_of( it_kpi = zcl_dh_kpi=>compute( '20261130' ) iv_kpi = zcl_dh_kpi=>gc_kpi-uplm ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals(
      act = value_of( it_kpi = zcl_dh_kpi=>compute( '20261031' ) iv_kpi = zcl_dh_kpi=>gc_kpi-uplm ) exp = 1 ).
  ENDMETHOD.

  METHOD miss_counts_doc_missing_value.
    cl_abap_unit_assert=>assert_equals(
      act = value_of( it_kpi = zcl_dh_kpi=>compute( '20261130' ) iv_kpi = zcl_dh_kpi=>gc_kpi-miss ) exp = 1 ).
  ENDMETHOD.

  METHOD snapshot_overwrites_same_day.
    zcl_dh_kpi=>snapshot( '20261130' ).
    zcl_dh_kpi=>snapshot( '20261130' ).
    SELECT COUNT(*) FROM zdh_kpi_snap WHERE snap_date = '20261130' INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 4 ).
  ENDMETHOD.

  METHOD kpi_pending_and_sla.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    " İki açık görev → PEND 2. Son 30 günde biten iki görevden biri geç → SLA %50.
    lt_inst = VALUE #( ( inst_id = c_d1 flow_id = 'WF01' ver = 1 doc_id = c_d1 status = 'R' ) ).
    lt_task = VALUE #( inst_id = c_d1 step_id = 'n2'
      ( task_id = c_d1 status = 'O' opened_at = ts( '20261128' ) due_at = ts( '20261129' ) )
      ( task_id = c_d2 status = 'O' opened_at = ts( '20261128' ) due_at = ts( '20261129' ) )
      ( task_id = c_d3 status = 'D' decision = 'A' opened_at = ts( '20261124' ) due_at = ts( '20261125' ) decided_at = ts( '20261124' ) )
      ( task_id = '000000000000000000000000000000D4' status = 'D' decision = 'A' opened_at = ts( '20261124' )
        due_at = ts( '20261125' ) decided_at = ts( '20261126' ) ) ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_task ).
    DATA(lt_kpi) = zcl_dh_kpi=>compute( '20261130' ).
    cl_abap_unit_assert=>assert_equals( act = value_of( it_kpi = lt_kpi iv_kpi = zcl_dh_kpi=>gc_kpi-pend ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = value_of( it_kpi = lt_kpi iv_kpi = zcl_dh_kpi=>gc_kpi-sla ) exp = '50.0' ).
  ENDMETHOD.
ENDCLASS.
