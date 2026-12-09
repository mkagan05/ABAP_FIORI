CLASS ltcl_sla DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_open TYPE timestampl VALUE '20261209080000'.
    METHODS at
      IMPORTING iv_hours  TYPE i
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS due_adds_hours FOR TESTING.
    METHODS on_time FOR TESTING.
    METHODS risk_at_75_percent FOR TESTING.
    METHODS late_after_due FOR TESTING.
    METHODS zero_sla_never_late FOR TESTING.
ENDCLASS.

CLASS ltcl_sla IMPLEMENTATION.
  METHOD at.
    rv = cl_abap_tstmp=>add( tstmp = c_open secs = iv_hours * 3600 ).
  ENDMETHOD.

  METHOD due_adds_hours.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_sla=>due( iv_opened = c_open iv_hours = 24 )
                                        exp = CONV timestampl( '20261210080000' ) ).
  ENDMETHOD.

  METHOD on_time.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_sla=>state( iv_opened = c_open iv_due = at( 24 ) iv_now = at( 17 ) )
                                        exp = zcl_dh_wf_sla=>gc_state-on_time ).
  ENDMETHOD.

  METHOD risk_at_75_percent.
    " 24 saatlik adımda 18. saat: Riskte (prototip 18/24 eşiği).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_sla=>state( iv_opened = c_open iv_due = at( 24 ) iv_now = at( 18 ) )
                                        exp = zcl_dh_wf_sla=>gc_state-risk ).
  ENDMETHOD.

  METHOD late_after_due.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_sla=>state( iv_opened = c_open iv_due = at( 24 ) iv_now = at( 25 ) )
                                        exp = zcl_dh_wf_sla=>gc_state-late ).
  ENDMETHOD.

  METHOD zero_sla_never_late.
    cl_abap_unit_assert=>assert_initial( zcl_dh_wf_sla=>due( iv_opened = c_open iv_hours = 0 ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_sla=>state( iv_opened = c_open iv_due = 0 iv_now = at( 500 ) )
                                        exp = zcl_dh_wf_sla=>gc_state-on_time ).
  ENDMETHOD.
ENDCLASS.
