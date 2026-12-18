CLASS ltcl_stat DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_d1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_mb TYPE int8 VALUE 1048576.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS ts
      IMPORTING iv_date   TYPE d
                iv_time   TYPE t DEFAULT '120000'
      RETURNING VALUE(rv) TYPE timestampl.
    METHODS repo_stat_growth FOR TESTING.
    METHODS repo_stat_empty_repo_listed FOR TESTING.
    METHODS repo_month_by_server FOR TESTING.
    METHODS server_ms_avg FOR TESTING.
ENDCLASS.

CLASS ltcl_stat IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_REPO' ) ( 'ZDH_SERVER' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_DTYPE' ) ( 'ZDH_INT_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD ts.
    CONVERT DATE iv_date TIME iv_time INTO TIME STAMP DATA(lv_ts) TIME ZONE 'UTC'.
    rv = lv_ts.
  ENDMETHOD.

  METHOD setup.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    DATA lt_srv TYPE STANDARD TABLE OF zdh_server WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_repo = VALUE #( ( repo_id = 'Z1' descr = 'Finance' server_id = 'CS-PRD-01' sec_mode = 'S' )
                       ( repo_id = 'Z2' descr = 'Empty' server_id = 'CS-PRD-02' ) ).
    lt_srv = VALUE #( ( server_id = 'CS-PRD-01' status = 'O' ) ( server_id = 'CS-PRD-02' status = 'W' ) ).
    " 100 MB önce (60 gün), 10 MB son 30 gün içinde (5 gün önce) → büyüme %10.00.
    lt_ver = VALUE #( ( doc_id = c_d1 ver_no = 1 repo_id = 'Z1' file_size = 100 * c_mb uploaded_at = ts( '20261012' ) )
                      ( doc_id = c_d2 ver_no = 1 repo_id = 'Z1' file_size = 10 * c_mb uploaded_at = ts( '20261206' ) ) ).
    lt_type = VALUE #( ( doctype = 'INVOICE' repo_id = 'Z1' ) ( doctype = 'CONTRACT' repo_id = 'Z1' ) ).
    go_env->insert_test_data( lt_repo ).
    go_env->insert_test_data( lt_srv ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_type ).
  ENDMETHOD.

  METHOD repo_stat_growth.
    DATA(lt_stat) = zcl_dh_sys_stat=>repo_stats( iv_today = '20261211' ).
    DATA(ls_z1) = lt_stat[ repo_id = 'Z1' ].
    cl_abap_unit_assert=>assert_equals( act = ls_z1-docs exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-bytes exp = 110 * c_mb ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-growth exp = '10.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-server_status exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = ls_z1-doctypes exp = 2 ).
  ENDMETHOD.

  METHOD repo_stat_empty_repo_listed.
    DATA(lt_stat) = zcl_dh_sys_stat=>repo_stats( iv_today = '20261211' ).
    DATA(ls_z2) = lt_stat[ repo_id = 'Z2' ].
    cl_abap_unit_assert=>assert_equals( act = ls_z2-docs exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_z2-growth exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_z2-server_status exp = 'W' ).
  ENDMETHOD.

  METHOD repo_month_by_server.
    DATA(lt_month) = zcl_dh_sys_stat=>repo_months( iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_month ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_month[ server_id = 'CS-PRD-01' month = '202610' ]-bytes
                                        exp = 100 * c_mb ).
    cl_abap_unit_assert=>assert_equals( act = lt_month[ server_id = 'CS-PRD-01' month = '202612' ]-bytes
                                        exp = 10 * c_mb ).
  ENDMETHOD.

  METHOD server_ms_avg.
    DATA lt_log TYPE STANDARD TABLE OF zdh_int_log WITH EMPTY KEY.
    lt_log = VALUE #( ( log_id = c_d1 ts = ts( '20261210' ) code = 'CS' server_id = 'CS-PRD-01' ms = 40 log_result = 'S' )
                      ( log_id = c_d2 ts = ts( iv_date = '20261210' iv_time = '130000' ) code = 'CS'
                        server_id = 'CS-PRD-01' ms = 60 log_result = 'S' )
                      ( log_id = '000000000000000000000000000000D3' ts = ts( '20261210' ) code = 'MAIL' ms = 900 )
                      ( log_id = '000000000000000000000000000000D4' ts = ts( '20261020' ) code = 'CS'
                        server_id = 'CS-PRD-01' ms = 5000 ) ).
    go_env->insert_test_data( lt_log ).
    DATA(lt_ms) = zcl_dh_sys_stat=>server_ms( iv_today = '20261211' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_ms ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_ms[ 1 ]-day exp = '20261210' ).
    cl_abap_unit_assert=>assert_equals( act = lt_ms[ 1 ]-avg_ms exp = 50 ).
    cl_abap_unit_assert=>assert_equals( act = lt_ms[ 1 ]-calls exp = 2 ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_audit_event DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS code_of
      IMPORTING iv_log    TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE char1.
    METHODS audit_event_codes FOR TESTING.
ENDCLASS.

CLASS ltcl_audit_event IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZC_DH_AUDITEVENT' ).
    go_env->enable_double_redirection( ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD code_of.
    SELECT SINGLE Code FROM zc_dh_auditevent WHERE LogId = @iv_log INTO @rv.
  ENDMETHOD.

  METHOD audit_event_codes.
    DATA lt_acc TYPE STANDARD TABLE OF zdh_access_log WITH EMPTY KEY.
    DATA lt_aud TYPE STANDARD TABLE OF zdh_audit WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_acc = VALUE #( ( log_id = '000000000000000000000000000000A1' action = 'DOWN' )
                      ( log_id = '000000000000000000000000000000A2' action = 'VIEW' )
                      ( log_id = '000000000000000000000000000000A3' action = 'MPDF' ) ).
    lt_aud = VALUE #( ( log_id = '000000000000000000000000000000B1' obj_type = 'DOC' action = 'NEWVER' )
                      ( log_id = '000000000000000000000000000000B2' obj_type = 'DOC' action = 'INDEX_CHG' )
                      ( log_id = '000000000000000000000000000000B3' obj_type = 'DOC' action = 'DENY' )
                      ( log_id = '000000000000000000000000000000B4' obj_type = 'USERROLE' action = 'CREATE' )
                      ( log_id = '000000000000000000000000000000B5' obj_type = 'CFG' action = 'UPDATE' )
                      ( log_id = '000000000000000000000000000000B6' obj_type = 'DOC' action = 'CREATE' ) ).
    go_env->insert_test_data( lt_acc ).
    go_env->insert_test_data( lt_aud ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000A1' ) exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000A2' ) exp = 'V' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000A3' ) exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B1' ) exp = 'U' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B2' ) exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B3' ) exp = '!' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B4' ) exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B5' ) exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = code_of( '000000000000000000000000000000B6' ) exp = 'U' ).
  ENDMETHOD.
ENDCLASS.
