CLASS ltcl_stat DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_now TYPE timestampl VALUE '20261209120000',
               c_i1  TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_i2  TYPE zdh_uuid VALUE '000000000000000000000000000000E2',
               c_i3  TYPE zdh_uuid VALUE '000000000000000000000000000000E3',
               c_i4  TYPE zdh_uuid VALUE '000000000000000000000000000000E4'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_stat TYPE REF TO zcl_dh_wf_stat.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS kpi_counts_and_rates FOR TESTING.
    METHODS bottleneck_by_step FOR TESTING.
    METHODS daily_started_completed FOR TESTING.
    METHODS flow_stats_per_flow FOR TESTING.
    METHODS no_data_gives_zero FOR TESTING.
    METHODS age_and_state_of_instance FOR TESTING.
ENDCLASS.

CLASS ltcl_stat IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_STEP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_inst = VALUE #(
      ( inst_id = c_i1 flow_id = 'WF01' ver = 3 status = 'R' started_at = '20261209080000' )
      ( inst_id = c_i2 flow_id = 'WF01' ver = 3 status = 'C' started_at = '20261208080000' ended_at = '20261208200000' )
      ( inst_id = c_i3 flow_id = 'WF02' ver = 1 status = 'C' started_at = '20261207080000' ended_at = '20261207140000' )
      ( inst_id = c_i4 flow_id = 'WF02' ver = 1 status = 'J' started_at = '20261209090000' ended_at = '20261209100000' ) ).
    lt_task = VALUE #(
      " Açık: n2 %50 zamanında, n4 gecikmiş, n5 %75 riskte.
      ( task_id = '000000000000000000000000000000F1' inst_id = c_i1 step_id = 'n2' status = 'O'
        opened_at = '20261209080000' due_at = '20261209160000' )
      ( task_id = '000000000000000000000000000000F2' inst_id = c_i1 step_id = 'n4' status = 'O'
        opened_at = '20261209020000' due_at = '20261209100000' )
      ( task_id = '000000000000000000000000000000F3' inst_id = c_i1 step_id = 'n5' status = 'O'
        opened_at = '20261209060000' due_at = '20261209140000' )
      " Biten: biri zamanında, biri geç, biri SLA'sız.
      ( task_id = '000000000000000000000000000000F4' inst_id = c_i2 step_id = 'n2' status = 'D' decision = 'A'
        opened_at = '20261208080000' due_at = '20261208160000' decided_at = '20261208100000' )
      ( task_id = '000000000000000000000000000000F5' inst_id = c_i2 step_id = 'n4' status = 'D' decision = 'A'
        opened_at = '20261208100000' due_at = '20261208180000' decided_at = '20261208200000' )
      ( task_id = '000000000000000000000000000000F6' inst_id = c_i3 step_id = 'n2' status = 'D' decision = 'A'
        opened_at = '20261207080000' decided_at = '20261207140000' ) ).
    lt_step = VALUE #( ( flow_id = 'WF01' ver = 3 step_id = 'n2' kind = 'task' name = 'İndeks kontrolü' )
                       ( flow_id = 'WF01' ver = 3 step_id = 'n4' kind = 'task' name = 'Birim müdürü onayı' )
                       ( flow_id = 'WF01' ver = 3 step_id = 'n5' kind = 'parallel' name = 'Müdür + finans direktörü' ) ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_task ).
    go_env->insert_test_data( lt_step ).
    mo_stat = NEW #( iv_now = c_now iv_tzone = 'UTC' ).
  ENDMETHOD.

  METHOD kpi_counts_and_rates.
    DATA(ls_kpi) = mo_stat->kpi( ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-open exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-started_today exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-avg_hours exp = '9.0' msg = 'tamamlananlar (12 + 6) / 2' ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-sla_pct exp = '66.7' msg = 'biten 3 görevin 2si zamanında' ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-late_steps exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_kpi-top_late_step exp = `Birim müdürü onayı` ).
  ENDMETHOD.

  METHOD bottleneck_by_step.
    DATA(lt_rows) = mo_stat->bottleneck( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ step_name = `İndeks kontrolü` ]-on_time exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ step_name = `Birim müdürü onayı` ]-late exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ step_name = `Müdür + finans direktörü` ]-risk exp = 1 ).
  ENDMETHOD.

  METHOD daily_started_completed.
    DATA(lt_days) = mo_stat->daily( 3 ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_days ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_days[ 1 ]-day exp = '20261207' ).
    cl_abap_unit_assert=>assert_equals( act = lt_days[ 1 ]-completed exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_days[ 3 ]-day exp = '20261209' ).
    cl_abap_unit_assert=>assert_equals( act = lt_days[ 3 ]-started exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_days[ 3 ]-completed exp = 0 msg = 'red tamamlanma sayılmaz' ).
  ENDMETHOD.

  METHOD flow_stats_per_flow.
    DATA(lt_flows) = mo_stat->flows( ).
    DATA(ls_wf01) = lt_flows[ flow_id = 'WF01' ].
    cl_abap_unit_assert=>assert_equals( act = ls_wf01-running exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf01-avg_hours exp = '12.0' ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf01-sla_pct exp = '50.0' ).
    DATA(ls_wf02) = lt_flows[ flow_id = 'WF02' ].
    cl_abap_unit_assert=>assert_equals( act = ls_wf02-running exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_wf02-sla_pct exp = '100.0' ).
  ENDMETHOD.

  METHOD no_data_gives_zero.
    go_env->clear_doubles( ).
    DATA(ls_kpi) = NEW zcl_dh_wf_stat( iv_now = c_now iv_tzone = 'UTC' )->kpi( ).
    cl_abap_unit_assert=>assert_initial( ls_kpi-avg_hours ).
    cl_abap_unit_assert=>assert_initial( ls_kpi-sla_pct ).
    cl_abap_unit_assert=>assert_initial( ls_kpi-top_late_step ).
  ENDMETHOD.

  METHOD age_and_state_of_instance.
    " Örneğin yaşı başlangıçtan bu yana saat; SLA durumu açık görevlerin en kötüsü.
    cl_abap_unit_assert=>assert_equals( act = mo_stat->age_hours( CONV #( '20261209080000' ) ) exp = '4.0' ).
    cl_abap_unit_assert=>assert_equals( act = mo_stat->age_hours( iv_started = CONV #( '20261208080000' )
                                                                  iv_ended   = CONV #( '20261208200000' ) ) exp = '12.0' ).
    cl_abap_unit_assert=>assert_equals( act = mo_stat->inst_state( c_i1 ) exp = zcl_dh_wf_sla=>gc_state-late ).
    cl_abap_unit_assert=>assert_initial( mo_stat->inst_state( c_i2 ) ).
  ENDMETHOD.
ENDCLASS.
