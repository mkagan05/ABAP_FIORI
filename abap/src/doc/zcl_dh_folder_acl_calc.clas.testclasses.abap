CLASS ltcl_acl DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES tt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    TYPES tt_acl TYPE STANDARD TABLE OF zdh_folder_acl WITH EMPTY KEY.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CONSTANTS: c_root  TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_child TYPE zdh_uuid VALUE '000000000000000000000000000000F2',
               c_grand TYPE zdh_uuid VALUE '000000000000000000000000000000F3',
               c_role  TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_org1  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_org2  TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_user  TYPE syuname VALUE 'DH_TESTER'.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_tree_and_acl IMPORTING it_acl TYPE tt_acl.
    "! Rol kapsamı çifti (ZI_DH_RoleCover): c_user rolü birimde taşır.
    METHODS cover IMPORTING iv_role TYPE zdh_uuid iv_org TYPE zdh_uuid.
    METHODS deny_on_parent_blocks_child FOR TESTING.
    METHODS allow_on_child_overrides_deny FOR TESTING.
    METHODS deny_and_allow_same_folder FOR TESTING.
    METHODS user_rule_beats_role_rule FOR TESTING.
    METHODS no_inherit_stops_at_folder FOR TESTING.
    METHODS deep_tree_10_levels FOR TESTING.
    METHODS no_rules_not_blocked FOR TESTING.
    "! Spec §15.2: engel izinden önce gelir — başka bir rolün izni engeli kaldırmaz.
    METHODS block_of_one_role_wins FOR TESTING.
    "! M7d Ruling 6: "Üst klasörden devral" kapalı klasör üstten gelen kısıtı almaz.
    METHODS no_inherit_stops_parent_deny FOR TESTING.
    "! M7d Ruling 8: birimi olan klasörde rol kuralı yalnız o birimi kapsayan rol atamasına uygulanır.
    METHODS role_rule_needs_org_cover FOR TESTING.
    METHODS blocked_folders_bulk FOR TESTING.
ENDCLASS.

CLASS ltcl_acl IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDER_EFF' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE' )
      ( 'ZI_DH_ROLECOVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_role TYPE STANDARD TABLE OF zdh_role WITH EMPTY KEY.
    DATA lt_user_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_role = VALUE #( ( role_id = c_role code = 'CLERK' ) ).
    lt_user_role = VALUE #( ( uname = c_user role_id = c_role ) ).
    go_env->insert_test_data( lt_role ).
    go_env->insert_test_data( lt_user_role ).
    cover( iv_role = c_role iv_org = c_org1 ).
  ENDMETHOD.

  METHOD cover.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    lt_cover = VALUE #( ( Uname = c_user RoleId = iv_role OrgId = iv_org ) ).
    go_env->insert_test_data( lt_cover ).
  ENDMETHOD.

  METHOD given_tree_and_acl.
    DATA(lt_folder) = VALUE tt_folder( ( folder_id = c_root code = 'ROOT' )
                                       ( folder_id = c_child parent_id = c_root code = 'CHILD' )
                                       ( folder_id = c_grand parent_id = c_child code = 'GRAND' ) ).
    go_env->insert_test_data( lt_folder ).
    IF it_acl IS NOT INITIAL.
      go_env->insert_test_data( it_acl ).
    ENDIF.
    zcl_dh_folder_acl_calc=>rebuild( ).
  ENDMETHOD.

  METHOD deny_on_parent_blocks_child.
    given_tree_and_acl( VALUE #( ( folder_id = c_root principal_kind = 'R' principal = 'CLERK'
                                   effect = 'D' inherit = abap_true ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_grand iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD allow_on_child_overrides_deny.
    given_tree_and_acl( VALUE #(
      ( folder_id = c_root principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_true )
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'A' inherit = abap_true ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_root iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_grand iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD deny_and_allow_same_folder.
    given_tree_and_acl( VALUE #(
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'A' inherit = abap_true )
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_true ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD user_rule_beats_role_rule.
    given_tree_and_acl( VALUE #(
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_true )
      ( folder_id = c_child principal_kind = 'U' principal = c_user effect = 'A' inherit = abap_true ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = 'OTHER' ) ).
  ENDMETHOD.

  METHOD no_inherit_stops_at_folder.
    given_tree_and_acl( VALUE #(
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_false ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_grand iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD deep_tree_10_levels.
    DATA lt_folder TYPE tt_folder.
    DATA lv_parent TYPE zdh_uuid.
    DATA lv_id TYPE zdh_uuid.
    DO 10 TIMES.
      lv_id = |{ sy-index WIDTH = 32 ALIGN = RIGHT PAD = '0' }|.
      APPEND VALUE #( folder_id = lv_id parent_id = lv_parent code = |L{ sy-index }| ) TO lt_folder.
      lv_parent = lv_id.
    ENDDO.
    go_env->insert_test_data( lt_folder ).
    DATA(lt_acl) = VALUE tt_acl( ( folder_id = lt_folder[ 1 ]-folder_id principal_kind = 'R'
                                   principal = 'CLERK' effect = 'D' inherit = abap_true ) ).
    go_env->insert_test_data( lt_acl ).
    zcl_dh_folder_acl_calc=>rebuild( ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = lv_id iv_uname = c_user ) ).
    SELECT COUNT(*) FROM zdh_folder_eff WHERE blocked = @abap_true INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 10 ).
  ENDMETHOD.

  METHOD no_rules_not_blocked.
    given_tree_and_acl( VALUE #( ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_grand iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD block_of_one_role_wins.
    DATA lt_role TYPE STANDARD TABLE OF zdh_role WITH EMPTY KEY.
    DATA lt_user_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_role = VALUE #( ( role_id = '000000000000000000000000000000E2' code = 'HR' ) ).
    lt_user_role = VALUE #( ( uname = c_user role_id = '000000000000000000000000000000E2' ) ).
    go_env->insert_test_data( lt_role ).
    go_env->insert_test_data( lt_user_role ).
    cover( iv_role = '000000000000000000000000000000E2' iv_org = c_org1 ).
    given_tree_and_acl( VALUE #(
      ( folder_id = c_root principal_kind = 'R' principal = 'HR' effect = 'A' inherit = abap_true )
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_true ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_root iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD no_inherit_stops_parent_deny.
    DATA(lt_folder) = VALUE tt_folder( ( folder_id = c_root code = 'ROOT' )
                                       ( folder_id = c_child parent_id = c_root code = 'CHILD' no_inherit = abap_true )
                                       ( folder_id = c_grand parent_id = c_child code = 'GRAND' ) ).
    go_env->insert_test_data( lt_folder ).
    DATA(lt_acl) = VALUE tt_acl( ( folder_id = c_root principal_kind = 'U' principal = c_user
                                   effect = 'D' inherit = abap_true ) ).
    go_env->insert_test_data( lt_acl ).
    zcl_dh_folder_acl_calc=>rebuild( ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_root iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_child iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_grand iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD role_rule_needs_org_cover.
    DATA(lt_folder) = VALUE tt_folder( ( folder_id = c_root code = 'ROOT' org_id = c_org2 ) ).
    go_env->insert_test_data( lt_folder ).
    DATA(lt_acl) = VALUE tt_acl( ( folder_id = c_root principal_kind = 'R' principal = 'CLERK'
                                   effect = 'D' inherit = abap_true ) ).
    go_env->insert_test_data( lt_acl ).
    zcl_dh_folder_acl_calc=>rebuild( ).
    " Rol yalnız c_org1'i kapsıyor: c_org2 klasöründeki rol kuralı bu kişiye uygulanmaz.
    cl_abap_unit_assert=>assert_false( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_root iv_uname = c_user ) ).
    cover( iv_role = c_role iv_org = c_org2 ).
    cl_abap_unit_assert=>assert_true( zcl_dh_folder_acl_calc=>is_blocked( iv_folder_id = c_root iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD blocked_folders_bulk.
    given_tree_and_acl( VALUE #(
      ( folder_id = c_child principal_kind = 'R' principal = 'CLERK' effect = 'D' inherit = abap_true ) ) ).
    DATA(lt_blocked) = zcl_dh_folder_acl_calc=>blocked_folders( c_user ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_blocked ) exp = 2 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_blocked[ table_line = c_grand ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_blocked[ table_line = c_root ] ) ) ).
  ENDMETHOD.
ENDCLASS.
