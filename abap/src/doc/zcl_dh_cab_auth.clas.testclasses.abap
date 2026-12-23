CLASS ltcl_cab_auth DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES tt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    CONSTANTS: c_f1    TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_f2    TYPE zdh_uuid VALUE '000000000000000000000000000000F2',
               c_f3    TYPE zdh_uuid VALUE '000000000000000000000000000000F3',
               c_r1    TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_r2    TYPE zdh_uuid VALUE '000000000000000000000000000000E2',
               c_org   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_user  TYPE syuname VALUE 'DH_CABUSR'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Rol kapsamı ve kökteki CAB satırı.
    METHODS given_role
      IMPORTING iv_role TYPE zdh_uuid
                iv_bits TYPE i.
    METHODS root_of_walks_up FOR TESTING.
    METHODS bits_union_of_roles FOR TESTING.
    METHODS no_cover_no_bits FOR TESTING.
    METHODS admin_all_bits FOR TESTING.
    METHODS allowed_checks_letter FOR TESTING.
    METHODS hidden_without_v FOR TESTING.
    METHODS blocked_folder_denies_letters FOR TESTING.
ENDCLASS.

CLASS ltcl_cab_auth IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FOLDER' ) ( 'ZDH_ROLE_APP' ) ( 'ZDH_ROLE' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDER_EFF' )
      ( 'ZI_DH_ROLECOVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    DATA(lt_folder) = VALUE tt_folder( ( folder_id = c_f1 code = 'K' )
                                       ( folder_id = c_f2 parent_id = c_f1 code = 'A' )
                                       ( folder_id = c_f3 parent_id = c_f2 code = 'B' ) ).
    go_env->insert_test_data( lt_folder ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD given_role.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    DATA lt_role TYPE STANDARD TABLE OF zdh_role WITH EMPTY KEY.
    lt_cover = VALUE #( ( Uname = c_user RoleId = iv_role OrgId = c_org ) ).
    lt_app = VALUE #( ( role_id = iv_role area = 'CAB' code = zcl_dh_cab_auth=>code( c_f1 ) value = iv_bits ) ).
    lt_role = VALUE #( ( role_id = iv_role code = |R{ iv_bits }| ) ).
    go_env->insert_test_data( lt_cover ).
    go_env->insert_test_data( lt_app ).
    go_env->insert_test_data( lt_role ).
  ENDMETHOD.

  METHOD root_of_walks_up.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_auth=>root_of( c_f3 ) exp = c_f1 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_auth=>root_of( c_f1 ) exp = c_f1 ).
  ENDMETHOD.

  METHOD bits_union_of_roles.
    given_role( iv_role = c_r1 iv_bits = 1 ).
    given_role( iv_role = c_r2 iv_bits = 4 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_auth=>bits( iv_root = c_f1 iv_uname = c_user ) exp = 5 ).
  ENDMETHOD.

  METHOD no_cover_no_bits.
    " Geçerliliği bitmiş ya da kilitli atama ZI_DH_RoleCover'da satır vermez: CAB satırı tek başına yetki vermez.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    lt_app = VALUE #( ( role_id = c_r1 area = 'CAB' code = zcl_dh_cab_auth=>code( c_f1 ) value = 31 ) ).
    go_env->insert_test_data( lt_app ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_auth=>bits( iv_root = c_f1 iv_uname = c_user ) exp = 0 ).
  ENDMETHOD.

  METHOD admin_all_bits.
    zcl_dh_auth=>set_admin_double( abap_true ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_cab_auth=>bits( c_f1 ) exp = 31 ).
  ENDMETHOD.

  METHOD allowed_checks_letter.
    given_role( iv_role = c_r1 iv_bits = 4 ).
    cl_abap_unit_assert=>assert_true( zcl_dh_cab_auth=>allowed( iv_folder = c_f3 iv_code = 'U' iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_cab_auth=>allowed( iv_folder = c_f3 iv_code = 'C' iv_uname = c_user ) ).
  ENDMETHOD.

  METHOD hidden_without_v.
    cl_abap_unit_assert=>assert_initial( zcl_dh_cab_auth=>visible_folders( c_user ) ).
    given_role( iv_role = c_r1 iv_bits = 1 ).
    DATA(lt_vis) = zcl_dh_cab_auth=>visible_folders( c_user ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_vis ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_vis[ folder_id = c_f3 ]-root_id exp = c_f1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_vis[ folder_id = c_f3 ]-perms exp = 1 ).
    " Kişiye özel engel: f2 ve altı görünmez (üstü gizli klasör ağaçta asılı kalmaz).
    DATA lt_acl TYPE STANDARD TABLE OF zdh_folder_acl WITH EMPTY KEY.
    lt_acl = VALUE #( ( folder_id = c_f2 principal_kind = 'U' principal = c_user effect = 'D' inherit = abap_false ) ).
    go_env->insert_test_data( lt_acl ).
    zcl_dh_folder_acl_calc=>rebuild( ).
    lt_vis = zcl_dh_cab_auth=>visible_folders( c_user ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_vis ) exp = 1 ).
  ENDMETHOD.

  METHOD blocked_folder_denies_letters.
    given_role( iv_role = c_r1 iv_bits = 31 ).
    DATA lt_acl TYPE STANDARD TABLE OF zdh_folder_acl WITH EMPTY KEY.
    lt_acl = VALUE #( ( folder_id = c_f2 principal_kind = 'U' principal = c_user effect = 'D' inherit = abap_false ) ).
    go_env->insert_test_data( lt_acl ).
    zcl_dh_folder_acl_calc=>rebuild( ).
    cl_abap_unit_assert=>assert_true( zcl_dh_cab_auth=>allowed( iv_folder = c_f1 iv_code = 'U' iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_cab_auth=>allowed( iv_folder = c_f2 iv_code = 'U' iv_uname = c_user ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_cab_auth=>allowed( iv_folder = c_f3 iv_code = 'C' iv_uname = c_user ) ).
  ENDMETHOD.
ENDCLASS.
