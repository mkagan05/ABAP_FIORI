CLASS ltcl_setup DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS seed_is_idempotent FOR TESTING.
    "! Plan adı seed_does_not_create_db_repo_in_production (ABAP'ta en fazla 30 karakter)
    METHODS no_db_repo_in_production FOR TESTING.
    METHODS dev_client_gets_db_repo FOR TESTING.
    METHODS existing_value_is_kept FOR TESTING.
    "! Plan adı seed_registry_creates_types_flows_folder (ABAP'ta en fazla 30 karakter)
    METHODS registry_types_flows_folder FOR TESTING.
    METHODS seed_registry_idempotent FOR TESTING.
    METHODS registry_repo_from_config FOR TESTING.
    "! M7b: dokuz entegrasyon (E-imza, OCR planlı) ve Ayarlar ekranının varsayılanları.
    METHODS seed_system_defaults FOR TESTING.
    METHODS client_category IMPORTING iv_category TYPE t000-cccategory.
    METHODS config_count RETURNING VALUE(rv) TYPE i.
ENDCLASS.

CLASS ltcl_setup IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #( ( 'ZDH_CONFIG' ) ( 'ZDH_REPO' ) ( 'T000' )
                                   ( 'ZDH_DTYPE' ) ( 'ZDH_DTYPET' ) ( 'ZDH_DTFLD' ) ( 'ZDH_DTFLDT' )
                                   ( 'ZDH_WF' ) ( 'ZDH_WFT' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' )
                                   ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDERT' ) ( 'ZDH_INT_CFG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD client_category.
    DATA lt_t000 TYPE STANDARD TABLE OF t000 WITH EMPTY KEY.
    lt_t000 = VALUE #( ( mandt = sy-mandt cccategory = iv_category ) ).
    go_env->insert_test_data( lt_t000 ).
  ENDMETHOD.

  METHOD config_count.
    SELECT COUNT(*) FROM zdh_config INTO @rv.
  ENDMETHOD.

  METHOD seed_is_idempotent.
    client_category( 'T' ).
    DATA(lt_first) = zcl_dh_setup=>seed( ).
    DATA(lv_after_first) = config_count( ).
    DATA(lt_second) = zcl_dh_setup=>seed( ).

    cl_abap_unit_assert=>assert_equals( act = lv_after_first exp = 17 ).
    cl_abap_unit_assert=>assert_equals( act = config_count( ) exp = 17 ).
    SELECT COUNT(*) FROM zdh_repo WHERE repo_id = @zcl_dh_setup=>gc_dev_repo INTO @DATA(lv_repos).
    cl_abap_unit_assert=>assert_equals( act = lv_repos exp = 1 ).
    cl_abap_unit_assert=>assert_not_initial( lt_first ).
    cl_abap_unit_assert=>assert_initial( lt_second ).
  ENDMETHOD.

  METHOD no_db_repo_in_production.
    client_category( 'P' ).
    zcl_dh_setup=>seed( ).
    SELECT COUNT(*) FROM zdh_repo WHERE storage_kind = 'DB' INTO @DATA(lv_db).
    cl_abap_unit_assert=>assert_equals( act = lv_db exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = config_count( ) exp = 17 ).
  ENDMETHOD.

  METHOD dev_client_gets_db_repo.
    client_category( 'C' ).
    zcl_dh_setup=>seed( ).
    SELECT SINGLE * FROM zdh_repo WHERE repo_id = @zcl_dh_setup=>gc_dev_repo INTO @DATA(ls_repo).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( act = ls_repo-storage_kind exp = 'DB' ).
    cl_abap_unit_assert=>assert_equals( act = ls_repo-active exp = abap_true ).
  ENDMETHOD.

  METHOD existing_value_is_kept.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    client_category( 'T' ).
    lt_conf = VALUE #( ( conf_key = zcl_dh_config=>gc_key-max_file_mb conf_value = '25' ) ).
    go_env->insert_test_data( lt_conf ).
    zcl_dh_setup=>seed( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_config=>get_instance( )->get_max_file_mb( ) exp = 25 ).
  ENDMETHOD.

  METHOD registry_types_flows_folder.
    client_category( 'T' ).
    zcl_dh_setup=>seed( ).

    SELECT * FROM zdh_dtype WHERE doctype = 'ZEV_IN' OR doctype = 'ZEV_OUT' ORDER BY doctype INTO TABLE @DATA(lt_types).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_types ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_types[ 1 ]-wf_id exp = 'WF05' ).
    cl_abap_unit_assert=>assert_equals( act = lt_types[ 2 ]-wf_id exp = 'WF06' ).
    cl_abap_unit_assert=>assert_equals( act = lt_types[ 1 ]-repo_id exp = zcl_dh_setup=>gc_dev_repo ).
    cl_abap_unit_assert=>assert_equals( act = lt_types[ 1 ]-retention_months exp = 120 ).
    cl_abap_unit_assert=>assert_equals( act = lt_types[ 1 ]-active exp = abap_true ).
    SELECT SINGLE text FROM zdh_dtypet WHERE doctype = 'ZEV_IN' AND lang = 'tr' INTO @DATA(lv_type_text).
    cl_abap_unit_assert=>assert_equals( act = lv_type_text exp = 'Gelen evrak' ).
    SELECT COUNT(*) FROM zdh_dtfld WHERE doctype = 'ZEV_IN' INTO @DATA(lv_in_fields).
    SELECT COUNT(*) FROM zdh_dtfld WHERE doctype = 'ZEV_OUT' INTO @DATA(lv_out_fields).
    cl_abap_unit_assert=>assert_equals( act = lv_in_fields exp = 6 ).
    cl_abap_unit_assert=>assert_equals( act = lv_out_fields exp = 4 ).

    SELECT SINGLE status FROM zdh_wf WHERE flow_id = 'WF05' AND ver = 1 INTO @DATA(lv_wf05).
    cl_abap_unit_assert=>assert_equals( act = lv_wf05 exp = 'D' ).
    SELECT SINGLE * FROM zdh_wf_step WHERE flow_id = 'WF06' AND ver = 1 AND kind = 'task' INTO @DATA(ls_task).
    cl_abap_unit_assert=>assert_equals( act = ls_task-assign_kind exp = 'unitmgr' ).
    cl_abap_unit_assert=>assert_equals( act = ls_task-sla_h exp = 24 ).
    SELECT COUNT(*) FROM zdh_wf_edge WHERE flow_id = 'WF05' AND ver = 1 INTO @DATA(lv_edges).
    cl_abap_unit_assert=>assert_equals( act = lv_edges exp = 2 ).

    DATA(lv_root) = zcl_dh_config=>get_instance( )->get_value( 'REG_FOLDER' ).
    cl_abap_unit_assert=>assert_not_initial( lv_root ).
    SELECT SINGLE text FROM zdh_foldert
      WHERE folder_id = @( CONV zdh_uuid( lv_root ) ) AND lang = 'tr' INTO @DATA(lv_folder_text).
    cl_abap_unit_assert=>assert_equals( act = lv_folder_text exp = 'Gelen-giden evrak' ).
  ENDMETHOD.

  METHOD seed_registry_idempotent.
    client_category( 'T' ).
    zcl_dh_setup=>seed( ).
    DATA(lt_second) = zcl_dh_setup=>seed( ).
    cl_abap_unit_assert=>assert_initial( lt_second ).
    SELECT COUNT(*) FROM zdh_folder INTO @DATA(lv_folders).
    SELECT COUNT(*) FROM zdh_wf INTO @DATA(lv_flows).
    SELECT COUNT(*) FROM zdh_dtfld INTO @DATA(lv_fields).
    cl_abap_unit_assert=>assert_equals( act = lv_folders exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lv_flows exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lv_fields exp = 10 ).
  ENDMETHOD.

  METHOD registry_repo_from_config.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    client_category( 'P' ).
    lt_conf = VALUE #( ( conf_key = 'REG_REPO' conf_value = 'Z9' ) ).
    go_env->insert_test_data( lt_conf ).
    zcl_dh_setup=>seed( ).
    SELECT SINGLE repo_id FROM zdh_dtype WHERE doctype = 'ZEV_OUT' INTO @DATA(lv_repo).
    cl_abap_unit_assert=>assert_equals( act = lv_repo exp = 'Z9' ).
  ENDMETHOD.

  METHOD seed_system_defaults.
    client_category( 'T' ).
    zcl_dh_setup=>seed( ).
    SELECT code, status FROM zdh_int_cfg ORDER BY sort INTO TABLE @DATA(lt_int).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_int ) exp = 9 ).
    cl_abap_unit_assert=>assert_equals( act = lt_int[ code = 'ESIGN' ]-status exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt_int[ code = 'OCR' ]-status exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt_int[ code = 'CS' ]-status exp = 'C' ).
    cl_abap_unit_assert=>assert_equals( act = lt_int[ 1 ]-code exp = 'ALINK' ).
    SELECT SINGLE conf_value FROM zdh_config WHERE conf_key = 'SHARE_DEFAULT_DAYS' INTO @DATA(lv_days).
    cl_abap_unit_assert=>assert_equals( act = lv_days exp = '7' ).
    SELECT SINGLE conf_value FROM zdh_config WHERE conf_key = 'DOC_NO_FORMAT' INTO @DATA(lv_fmt).
    cl_abap_unit_assert=>assert_equals( act = lv_fmt exp = 'DOC-{YYYY}-{NNNNNN}' ).
    " DEFAULT_LANG tohumlanmaz: boş kalınca tercihi olmayan kişi oturum dilini alır (final inceleme #3).
    SELECT COUNT(*) FROM zdh_config WHERE conf_key = 'DEFAULT_LANG' INTO @DATA(lv_lang).
    cl_abap_unit_assert=>assert_equals( act = lv_lang exp = 0 ).
    " İkinci kez: dokunmaz.
    cl_abap_unit_assert=>assert_initial( zcl_dh_setup=>seed( ) ).
  ENDMETHOD.
ENDCLASS.
