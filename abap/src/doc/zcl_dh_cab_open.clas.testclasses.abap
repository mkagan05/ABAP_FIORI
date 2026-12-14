CLASS ltcl_cab_open DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES tt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    TYPES tt_lvl TYPE STANDARD TABLE OF zdh_cab_lvl WITH EMPTY KEY.
    CONSTANTS: c_tpl   TYPE zdh_uuid VALUE '000000000000000000000000000000C1',
               c_draft TYPE zdh_uuid VALUE '000000000000000000000000000000C2',
               c_root  TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_cust  TYPE zdh_uuid VALUE '000000000000000000000000000000F2',
               c_proj  TYPE zdh_uuid VALUE '000000000000000000000000000000F3',
               c_gap   TYPE zdh_uuid VALUE '000000000000000000000000000000C3',
               c_groot TYPE zdh_uuid VALUE '000000000000000000000000000000F4',
               c_gone  TYPE zdh_uuid VALUE '000000000000000000000000000000F5',
               c_org   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_user  TYPE syuname VALUE 'DH_OPENUSR'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS msgno
      IMPORTING ix        TYPE REF TO zcx_dh
      RETURNING VALUE(rv) TYPE symsgno.
    METHODS fill_pattern_replaces FOR TESTING RAISING zcx_dh.
    METHODS missing_meta_fails FOR TESTING.
    METHODS new_cabinet_needs_published FOR TESTING.
    METHODS new_cabinet_plan FOR TESTING RAISING zcx_dh.
    METHODS open_child_creates_auto_subs FOR TESTING RAISING zcx_dh.
    METHODS open_child_rechecks_template FOR TESTING.
    METHODS open_child_needs_c FOR TESTING.
    METHODS free_sub_after_last_level FOR TESTING RAISING zcx_dh.
    METHODS dyn_auth_sets_org FOR TESTING RAISING zcx_dh.
    METHODS second_level_uses_upper_meta FOR TESTING RAISING zcx_dh.
    METHODS level_seq_gap_opens_next_level FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_cab_open IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FOLDER' ) ( 'ZDH_CAB_TPL' ) ( 'ZDH_CAB_LVL' ) ( 'ZDH_ORG' ) ( 'ZDH_DTYPE' )
      ( 'ZDH_ROLE_APP' ) ( 'ZDH_ROLE' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDER_EFF' ) ( 'ZI_DH_ROLECOVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_tpl TYPE STANDARD TABLE OF zdh_cab_tpl WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    lt_tpl = VALUE #( ( tpl_id = c_tpl code = 'MUSTERI' published_at = '20261201000000.0000000' )
                      ( tpl_id = c_gap code = 'BOSLUK' published_at = '20261201000000.0000000' )
                      ( tpl_id = c_draft code = 'TASLAK' ) ).
    go_env->insert_test_data( lt_tpl ).
    DATA(lt_lvl) = VALUE tt_lvl(
      ( tpl_id = c_tpl seq = 1 lvl_name = 'Müşteri' name_pattern = '{Müşteri adı}'
        meta = `Müşteri adı;Sorumlu birim` dyn_auth = abap_true
        auto_sub = `[{"name":"Faturalar","types":[]},{"name":"Sözleşmeler","types":[]}]` )
      ( tpl_id = c_tpl seq = 2 lvl_name = 'Proje' name_pattern = '{Müşteri adı} - {Proje}' meta = `Proje` )
      " 2. düzeyi silinmiş şablon: sıralar 1 ve 3.
      ( tpl_id = c_gap seq = 1 lvl_name = 'Şirket' name_pattern = '{Şirket}' meta = `Şirket` )
      ( tpl_id = c_gap seq = 3 lvl_name = 'Yıl' name_pattern = '{Yıl}' meta = `Yıl`
        auto_sub = `[{"name":"Ekler","types":[]}]` ) ).
    go_env->insert_test_data( lt_lvl ).
    DATA(lt_folder) = VALUE tt_folder(
      ( folder_id = c_root tpl_id = c_tpl lvl_seq = 0 code = 'K' )
      ( folder_id = c_cust parent_id = c_root tpl_id = c_tpl lvl_seq = 1 code = 'M'
        meta = `{"Müşteri adı":"Acme","Sorumlu birim":"SAT"}` )
      ( folder_id = c_proj parent_id = c_cust tpl_id = c_tpl lvl_seq = 2 code = 'P'
        meta = `{"Müşteri adı":"Acme","Sorumlu birim":"SAT","Proje":"Depo"}` )
      ( folder_id = c_groot tpl_id = c_gap lvl_seq = 0 code = 'G' )
      ( folder_id = c_gone parent_id = c_groot tpl_id = c_gap lvl_seq = 1 code = 'G1' meta = `{"Şirket":"Acme"}` ) ).
    go_env->insert_test_data( lt_folder ).
    lt_org = VALUE #( ( org_id = c_org code = 'SAT' ) ).
    go_env->insert_test_data( lt_org ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD msgno.
    rv = ix->if_t100_message~t100key-msgno.
  ENDMETHOD.

  METHOD fill_pattern_replaces.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_cab_open=>fill_pattern( iv_pattern = `{Müşteri adı} - {Proje}`
                                          iv_meta    = `{"Müşteri adı":"Acme","Proje":"Depo"}` )
      exp = `Acme - Depo` ).
  ENDMETHOD.

  METHOD missing_meta_fails.
    TRY.
        zcl_dh_cab_open=>fill_pattern( iv_pattern = `{Müşteri adı} - {Proje}` iv_meta = `{"Müşteri adı":"Acme"}` ).
        cl_abap_unit_assert=>fail( `168 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '168' ).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_dyn_msg~msgv1 exp = 'Proje' ).
    ENDTRY.
  ENDMETHOD.

  METHOD new_cabinet_needs_published.
    TRY.
        zcl_dh_cab_open=>plan_cabinet( iv_tpl = c_draft iv_name = `Yeni` ).
        cl_abap_unit_assert=>fail( `167 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '167' ).
    ENDTRY.
  ENDMETHOD.

  METHOD new_cabinet_plan.
    DATA(ls_plan) = zcl_dh_cab_open=>plan_cabinet( iv_tpl = c_tpl iv_name = `Müşteriler` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-tpl_id exp = c_tpl ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-lvl_seq exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-name exp = `Müşteriler` ).
    cl_abap_unit_assert=>assert_initial( ls_plan-parent_id ).
  ENDMETHOD.

  METHOD open_child_creates_auto_subs.
    DATA(ls_plan) = zcl_dh_cab_open=>plan_child( iv_parent = c_root
                                                 iv_meta   = `{"Müşteri adı":"Beta","Sorumlu birim":""}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-name exp = `Beta` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-lvl_seq exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-tpl_id exp = c_tpl ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-subs exp = VALUE string_table( ( `Faturalar` ) ( `Sözleşmeler` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-sub_seq exp = 3 ).
  ENDMETHOD.

  METHOD open_child_rechecks_template.
    " Yayından sonra düzey kalıbı bozulursa (162) açılış durur.
    DATA(lt_bad) = VALUE tt_lvl( ( tpl_id = c_tpl seq = 3 lvl_name = 'Ek' name_pattern = '{Yok}' ) ).
    go_env->insert_test_data( lt_bad ).
    TRY.
        zcl_dh_cab_open=>plan_child( iv_parent = c_root iv_meta = `{"Müşteri adı":"Beta"}` ).
        cl_abap_unit_assert=>fail( `162 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '162' ).
    ENDTRY.
  ENDMETHOD.

  METHOD open_child_needs_c.
    zcl_dh_auth=>set_admin_double( abap_false ).
    TRY.
        zcl_dh_cab_open=>plan_child( iv_parent = c_root iv_meta = `{"Müşteri adı":"Beta"}` iv_uname = c_user ).
        cl_abap_unit_assert=>fail( `040 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '040' ).
    ENDTRY.
  ENDMETHOD.

  METHOD free_sub_after_last_level.
    DATA(ls_plan) = zcl_dh_cab_open=>plan_child( iv_parent = c_proj iv_name = `Ekler` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-name exp = `Ekler` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-lvl_seq exp = 3 ).
    cl_abap_unit_assert=>assert_initial( ls_plan-subs ).
    TRY.
        zcl_dh_cab_open=>plan_child( iv_parent = c_proj iv_name = `  ` ).
        cl_abap_unit_assert=>fail( `boş ad 168 vermeli` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = msgno( lx ) exp = '168' ).
    ENDTRY.
  ENDMETHOD.

  METHOD dyn_auth_sets_org.
    DATA(ls_plan) = zcl_dh_cab_open=>plan_child( iv_parent = c_root
                                                 iv_meta   = `{"Müşteri adı":"Beta","Sorumlu birim":"SAT"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-org_id exp = c_org ).
  ENDMETHOD.

  METHOD second_level_uses_upper_meta.
    " Klasör META'sı üst düzeylerin değerlerini de taşır: ikinci düzey kalıbı {Müşteri adı}'nı üstten alır.
    DATA(ls_plan) = zcl_dh_cab_open=>plan_child( iv_parent = c_cust iv_meta = `{"Proje":"Liman"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-name exp = `Acme - Liman` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_open=>meta_value( iv_meta = ls_plan-meta iv_name = `Müşteri adı` )
                                        exp = `Acme` ).
  ENDMETHOD.

  METHOD level_seq_gap_opens_next_level.
    " Sıra 2 yok: 1. düzey klasörünün altı 3. düzeydir (serbest alt klasör değil).
    DATA(ls_plan) = zcl_dh_cab_open=>plan_child( iv_parent = c_gone iv_meta = `{"Yıl":"2026"}` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-name exp = `2026` ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-lvl_seq exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls_plan-subs exp = VALUE string_table( ( `Ekler` ) ) ).
    " Otomatik alt klasör hiçbir düzeye denk gelmez: en büyük sıradan (3) büyük.
    cl_abap_unit_assert=>assert_equals( act = ls_plan-sub_seq exp = 4 ).
  ENDMETHOD.
ENDCLASS.
