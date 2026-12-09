CLASS ltcl_report DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_s1 TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_u1 TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_s2 TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_u2 TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_d1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_d3 TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_d4 TYPE zdh_uuid VALUE '000000000000000000000000000000D4',
               c_d5 TYPE zdh_uuid VALUE '000000000000000000000000000000D5'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS ts
      IMPORTING iv_date   TYPE d
                iv_time   TYPE t DEFAULT '120000'
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS cut
      IMPORTING iv_uname  TYPE syuname DEFAULT sy-uname
                iv_tzone  TYPE tznzone DEFAULT 'UTC'
                iv_admin  TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_report.
    METHODS period
      RETURNING VALUE(rs) TYPE zcl_dh_report=>ty_filter.
    METHODS no_role_sees_nothing FOR TESTING.
    METHODS volume_groups_month_repo_type FOR TESTING.
    METHODS volume_uses_user_timezone FOR TESTING.
    METHODS volume_filter_by_sector FOR TESTING.
    METHODS repo_growth_last_month FOR TESTING.
    METHODS growth_is_capped FOR TESTING.
    METHODS quality_ratio_percent FOR TESTING.
    METHODS retention_year_and_action FOR TESTING.
    METHODS activity_weekday_hour FOR TESTING.
    METHODS activity_requires_admin FOR TESTING.
    METHODS marked_pdf_counts_as_download FOR TESTING.
    METHODS security_requires_admin FOR TESTING.
    METHODS sla_report_avg_and_late_rate FOR TESTING.
ENDCLASS.

CLASS ltcl_report IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_DTYPE' ) ( 'ZDH_DTFLD' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' )
      ( 'ZDH_ORG_FLAT' ) ( 'ZDH_ACCESS_LOG' ) ( 'ZDH_AUDIT' ) ( 'ZI_DH_DOCVISIBLE' )
      ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_STEP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD ts.
    CONVERT DATE iv_date TIME iv_time INTO TIME STAMP DATA(lv_ts) TIME ZONE 'UTC'.
    rv = lv_ts.
  ENDMETHOD.

  METHOD cut.
    ro = NEW zcl_dh_report( iv_uname = iv_uname iv_tzone = iv_tzone iv_admin = iv_admin ).
  ENDMETHOD.

  METHOD period.
    rs = VALUE #( from_month = '202610' to_month = '202611' ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    " Sektör S1 > birim U1, sektör S2 > birim U2.
    lt_org = VALUE #( ( org_id = c_s1 code = 'EN' kind = 'S' ) ( org_id = c_u1 parent_id = c_s1 code = 'EN-MH' kind = 'U' )
                      ( org_id = c_s2 code = 'IN' kind = 'S' ) ( org_id = c_u2 parent_id = c_s2 code = 'IN-SL' kind = 'U' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_s1 org_id = c_s1 depth = 0 ) ( ancestor_id = c_s1 org_id = c_u1 depth = 1 )
                       ( ancestor_id = c_u1 org_id = c_u1 depth = 0 ) ( ancestor_id = c_s2 org_id = c_s2 depth = 0 )
                       ( ancestor_id = c_s2 org_id = c_u2 depth = 1 ) ( ancestor_id = c_u2 org_id = c_u2 depth = 0 ) ).
    lt_type = VALUE #( ( doctype = 'INVOICE' repo_id = 'Z1' retention_months = 120 ret_action = 'R' )
                       ( doctype = 'CONTRACT' repo_id = 'Z2' retention_months = 12 ret_action = 'K' ) ).
    lt_fld = VALUE #( ( doctype = 'INVOICE' fieldname = 'VENDOR' required = abap_true ) ).
    lt_idx = VALUE #( ( doc_id = c_d1 fieldname = 'VENDOR' value_s = '100815' ) ).
    " D1 Kasım (S1), D2 31.10 23:30 UTC (S2), D3 çöpte, D4 görünmez, D5 Eylül (S1).
    lt_doc = VALUE #( cur_ver = 1
      ( doc_id = c_d1 doctype = 'INVOICE' org_id = c_u1 created_at = ts( '20261110' ) status = 'A' )
      ( doc_id = c_d2 doctype = 'CONTRACT' org_id = c_u2 created_at = ts( iv_date = '20261031' iv_time = '233000' ) status = 'A' )
      ( doc_id = c_d3 doctype = 'INVOICE' org_id = c_u1 created_at = ts( '20261120' ) status = 'T' )
      ( doc_id = c_d4 doctype = 'INVOICE' org_id = c_u2 created_at = ts( '20261121' ) status = 'A' )
      ( doc_id = c_d5 doctype = 'INVOICE' org_id = c_u1 created_at = ts( '20260901' ) status = 'A' ) ).
    lt_ver = VALUE #( ver_no = 1
      ( doc_id = c_d1 repo_id = 'Z1' file_size = 1000 uploaded_at = ts( '20261110' ) )
      ( doc_id = c_d2 repo_id = 'Z2' file_size = 500 uploaded_at = ts( iv_date = '20261031' iv_time = '233000' ) )
      ( doc_id = c_d3 repo_id = 'Z1' file_size = 7 uploaded_at = ts( '20261120' ) )
      ( doc_id = c_d4 repo_id = 'Z1' file_size = 9 uploaded_at = ts( '20261121' ) )
      ( doc_id = c_d5 repo_id = 'Z1' file_size = 3000 uploaded_at = ts( '20260901' ) ) ).
    lt_vis = VALUE #( uname = sy-uname ( docid = c_d1 ) ( docid = c_d2 ) ( docid = c_d3 ) ( docid = c_d5 ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_type ).
    go_env->insert_test_data( lt_fld ).
    go_env->insert_test_data( lt_idx ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD no_role_sees_nothing.
    DATA(lo_cut) = cut( iv_uname = 'NOBODY' ).
    cl_abap_unit_assert=>assert_initial( lo_cut->volume( period( ) ) ).
    cl_abap_unit_assert=>assert_initial( lo_cut->repo_usage( period( ) ) ).
    cl_abap_unit_assert=>assert_initial( lo_cut->quality( period( ) ) ).
    cl_abap_unit_assert=>assert_initial( lo_cut->retention( is_filter = period( ) iv_year_from = '2027' ) ).
  ENDMETHOD.

  METHOD volume_groups_month_repo_type.
    DATA(lt_rows) = cut( )->volume( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ month = '202611' repo_id = 'Z1' doctype = 'INVOICE' ]-doc_count exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ month = '202610' repo_id = 'Z2' doctype = 'CONTRACT' ]-doc_count exp = 1 ).
  ENDMETHOD.

  METHOD volume_uses_user_timezone.
    " 31.10 23:30 UTC, UTC+3 kullanıcısı için 01.11 02:30: Kasım'da sayılır.
    DATA(lt_rows) = cut( iv_tzone = 'UTC+3' )->volume( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ repo_id = 'Z2' ]-month exp = '202611' ).
  ENDMETHOD.

  METHOD volume_filter_by_sector.
    DATA(ls_filter) = period( ).
    ls_filter-sector_id = c_s1.
    DATA(lt_rows) = cut( )->volume( ls_filter ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-doctype exp = 'INVOICE' ).
  ENDMETHOD.

  METHOD repo_growth_last_month.
    " Z1: toplam 4000 bayt (D1 1000 + D5 3000); Kasım'da eklenen 1000 → önceki 3000'e göre %33,3.
    DATA(lt_rows) = cut( )->repo_usage( period( ) ).
    DATA(ls_z1) = lt_rows[ repo_id = 'Z1' ].
    cl_abap_unit_assert=>assert_equals( act = ls_z1-doc_count exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-bytes exp = 4000 ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-growth_pct exp = '33.3' ).
  ENDMETHOD.

  METHOD growth_is_capped.
    " 1 MB → 1 TB: %100 milyon; alan 8 tam haneyle sınırlı, taşmaz.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_report=>growth( iv_added = 1000000000000 iv_before = 1000000 )
                                        exp = '99999999.9' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_report=>growth( iv_added = 1 iv_before = 3 ) exp = '33.3' ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_report=>growth( iv_added = 5 iv_before = 0 ) ).
  ENDMETHOD.

  METHOD quality_ratio_percent.
    " Görünür etkin INVOICE: D1 (dolu), D5 (zorunlu alan eksik) → %50,00.
    DATA(lt_rows) = cut( )->quality( period( ) ).
    DATA(ls_row) = lt_rows[ doctype = 'INVOICE' ].
    cl_abap_unit_assert=>assert_equals( act = ls_row-doc_count exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-missing exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-ratio exp = '50.00' ).
  ENDMETHOD.

  METHOD retention_year_and_action.
    " CONTRACT 12 ay, K (gözden geçir): 2027'de 1. INVOICE 120 ay: 2036, beş yıllık pencerenin dışında.
    DATA(lt_rows) = cut( )->retention( is_filter = period( ) iv_year_from = '2027' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-year exp = '2027' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-review exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-destroy exp = 0 ).
  ENDMETHOD.

  METHOD activity_weekday_hour.
    DATA lt_log TYPE STANDARD TABLE OF zdh_access_log WITH EMPTY KEY.
    " 09.11.2026 Pazartesi 10:15 UTC.
    lt_log = VALUE #( ( log_id = c_d1 doc_id = c_d1 uname = 'U1' action = 'VIEW' ts = ts( iv_date = '20261109' iv_time = '101500' ) )
                      ( log_id = c_d2 doc_id = c_d1 uname = 'U1' action = 'DOWN' ts = ts( iv_date = '20261109' iv_time = '103000' ) ) ).
    go_env->insert_test_data( lt_log ).
    DATA(lt_rows) = cut( iv_admin = abap_true )->activity( period( ) ).
    DATA(ls_row) = lt_rows[ weekday = 1 hour = 10 ].
    cl_abap_unit_assert=>assert_equals( act = ls_row-views exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-downloads exp = 1 ).
  ENDMETHOD.

  METHOD marked_pdf_counts_as_download.
    " İşaretli PDF indirmesi (plan M4 Ruling 2) indirme sayılır.
    DATA lt_log TYPE STANDARD TABLE OF zdh_access_log WITH EMPTY KEY.
    lt_log = VALUE #( ( log_id = c_d1 doc_id = c_d1 uname = 'U1' action = 'MPDF' ts = ts( iv_date = '20261109' iv_time = '101500' ) )
                      ( log_id = c_d2 doc_id = c_d1 uname = 'U1' action = 'DOWN' ts = ts( iv_date = '20261109' iv_time = '103000' ) ) ).
    go_env->insert_test_data( lt_log ).
    DATA(lo_cut) = cut( iv_admin = abap_true ).
    DATA(lt_rows) = lo_cut->activity( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ weekday = 1 hour = 10 ]-downloads exp = 2 ).
    DATA(lt_users) = lo_cut->activity_users( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_users[ uname = 'U1' ]-downloads exp = 2 ).
  ENDMETHOD.

  METHOD activity_requires_admin.
    DATA lt_log TYPE STANDARD TABLE OF zdh_access_log WITH EMPTY KEY.
    lt_log = VALUE #( ( log_id = c_d1 doc_id = c_d1 uname = 'U1' action = 'VIEW' ts = ts( '20261109' ) ) ).
    go_env->insert_test_data( lt_log ).
    cl_abap_unit_assert=>assert_initial( cut( )->activity( period( ) ) ).
    cl_abap_unit_assert=>assert_initial( cut( )->activity_users( period( ) ) ).
  ENDMETHOD.

  METHOD security_requires_admin.
    DATA lt_audit TYPE STANDARD TABLE OF zdh_audit WITH EMPTY KEY.
    lt_audit = VALUE #( ( log_id = c_d1 obj_type = 'DOC' obj_id = c_d4 action = 'DENY' ts = ts( '20261105' ) ) ).
    go_env->insert_test_data( lt_audit ).
    cl_abap_unit_assert=>assert_initial( cut( )->security( period( ) ) ).
    DATA(lt_rows) = cut( iv_admin = abap_true )->security( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ month = '202611' ]-denied exp = 1 ).
  ENDMETHOD.

  METHOD sla_report_avg_and_late_rate.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    DATA lt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    " I1 görünür D1'de, I2 görünmez D4'te. T1 4 sa zamanında, T2 10 sa gecikmiş; devredilen T3 ve I2'nin
    " görevi sayılmaz → İndeks kontrolü: ortalama 7,0 sa, SLA 8, gecikme %50,0.
    lt_inst = VALUE #( flow_id = 'WF01' ver = 1 status = 'R' ( inst_id = c_s1 doc_id = c_d1 ) ( inst_id = c_s2 doc_id = c_d4 ) ).
    lt_step = VALUE #( ( flow_id = 'WF01' ver = 1 step_id = 'n2' kind = 'task' name = 'İndeks kontrolü' sla_h = 8 ) ).
    lt_task = VALUE #( step_id = 'n2' status = 'D'
      ( task_id = c_d1 inst_id = c_s1 decision = 'A' opened_at = ts( iv_date = '20261110' iv_time = '080000' )
        due_at = ts( iv_date = '20261110' iv_time = '160000' ) decided_at = ts( iv_date = '20261110' iv_time = '120000' ) )
      ( task_id = c_d2 inst_id = c_s1 decision = 'A' opened_at = ts( iv_date = '20261111' iv_time = '080000' )
        due_at = ts( iv_date = '20261111' iv_time = '160000' ) decided_at = ts( iv_date = '20261111' iv_time = '180000' ) )
      ( task_id = c_d3 inst_id = c_s1 decision = 'F' opened_at = ts( iv_date = '20261112' iv_time = '080000' )
        due_at = ts( iv_date = '20261112' iv_time = '160000' ) decided_at = ts( iv_date = '20261113' iv_time = '080000' ) )
      ( task_id = c_d4 inst_id = c_s2 decision = 'A' opened_at = ts( iv_date = '20261112' iv_time = '080000' )
        due_at = ts( iv_date = '20261112' iv_time = '160000' ) decided_at = ts( iv_date = '20261114' iv_time = '080000' ) ) ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_step ).
    go_env->insert_test_data( lt_task ).
    DATA(lt_rows) = cut( )->sla( period( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-step_name exp = 'İndeks kontrolü' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-avg_hours exp = '7.0' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-sla_hours exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-late_pct exp = '50.0' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-done exp = 2 ).
  ENDMETHOD.
ENDCLASS.
