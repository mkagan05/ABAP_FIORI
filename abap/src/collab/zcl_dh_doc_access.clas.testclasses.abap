"! Kimler erişebilir (plan M3 Ruling 10) ve ilişkili belgeler (Ruling 12).
CLASS ltcl_access DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    " Birim ağacı ROOT > A > B; belge B biriminde, ZFI_INV, gizlilik 1.
    CONSTANTS: c_root TYPE zdh_uuid VALUE '000000000000000000000000000000F0',
               c_a    TYPE zdh_uuid VALUE '000000000000000000000000000000FA',
               c_b    TYPE zdh_uuid VALUE '000000000000000000000000000000FB',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_r1   TYPE zdh_uuid VALUE '0000000000000000000000000000EE01',
               c_r2   TYPE zdh_uuid VALUE '0000000000000000000000000000EE02'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS row
      IMPORTING iv_user   TYPE syuname
                iv_source TYPE char1
      RETURNING VALUE(rs) TYPE zcl_dh_doc_access=>ty_who.
    METHODS access_role_scope_unit FOR TESTING.
    METHODS access_role_with_sub FOR TESTING.
    METHODS access_hidden_user_not_listed FOR TESTING.
    METHODS access_grant_row FOR TESTING.
    METHODS access_admin_all_actions FOR TESTING.
    METHODS access_scope_own_unit FOR TESTING.
ENDCLASS.

CLASS ltcl_access IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_PERM' ) ( 'ZDH_DOC_GRANT' )
      ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_ROLECOVER' ) ( 'AGR_USERS' ) ( 'AGR_1251' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' org_id = c_b conf_level = '1' status = 'A' ) ).
    lt_org = VALUE #( ( org_id = c_root ) ( org_id = c_a parent_id = c_root ) ( org_id = c_b parent_id = c_a ) ).
    lt_flat = VALUE #( ( ancestor_id = c_root org_id = c_root depth = 0 ) ( ancestor_id = c_root org_id = c_a depth = 1 )
                       ( ancestor_id = c_root org_id = c_b depth = 2 ) ( ancestor_id = c_a org_id = c_a depth = 0 )
                       ( ancestor_id = c_a org_id = c_b depth = 1 ) ( ancestor_id = c_b org_id = c_b depth = 0 ) ).
    " U1: B'de, alt birimsiz. U2: A'da alt birimlerle. U3: kökte alt birimlerle (tümü). U5: gizlilik 0 (göremez).
    lt_ur = VALUE #( ( uname = 'U1' role_id = c_r1 org_id = c_b incl_sub = '' conf_level = '4' )
                     ( uname = 'U2' role_id = c_r2 org_id = c_a incl_sub = 'X' conf_level = '4' )
                     ( uname = 'U3' role_id = c_r2 org_id = c_root incl_sub = 'X' conf_level = '4' )
                     ( uname = 'U5' role_id = c_r1 org_id = c_b incl_sub = '' conf_level = '0' ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' ) ( role_id = c_r1 doctype = 'ZFI_INV' action = 'UP' )
                       ( role_id = c_r1 doctype = 'ZMM_PO' action = 'DL' )
                       ( role_id = c_r2 doctype = '*' action = 'RD' ) ).
    lt_vis = VALUE #( docid = c_doc ( uname = 'U1' ) ( uname = 'U2' ) ( uname = 'U3' ) ( uname = 'U4' ) ).
    " ZI_DH_RoleCover'ın bu atamalar için verdiği satırlar (B kapsamı).
    lt_cover = VALUE #( ( uname = 'U1' roleid = c_r1 orgid = c_b conflevel = '4' )
                        ( uname = 'U2' roleid = c_r2 orgid = c_a conflevel = '4' )
                        ( uname = 'U2' roleid = c_r2 orgid = c_b conflevel = '4' )
                        ( uname = 'U3' roleid = c_r2 orgid = c_root conflevel = '4' )
                        ( uname = 'U3' roleid = c_r2 orgid = c_a conflevel = '4' )
                        ( uname = 'U3' roleid = c_r2 orgid = c_b conflevel = '4' )
                        ( uname = 'U5' roleid = c_r1 orgid = c_b conflevel = '0' ) ).
    go_env->insert_test_data( lt_cover ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD row.
    DATA(lt) = zcl_dh_doc_access=>who( c_doc ).
    rs = VALUE #( lt[ uname = iv_user source_kind = iv_source ] OPTIONAL ).
  ENDMETHOD.

  METHOD access_role_scope_unit.
    DATA(ls) = row( iv_user = 'U1' iv_source = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = ls-actions exp = `RD,UP` ).
    cl_abap_unit_assert=>assert_equals( act = ls-role_id exp = c_r1 ).
    cl_abap_unit_assert=>assert_equals( act = ls-scope exp = 'U' ).
  ENDMETHOD.

  "! M7a: "Kendi birimi" kapsamında atamanın birimi boştur; kapsam etiketi yine 'U'.
  METHOD access_scope_own_unit.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = 'U6' role_id = c_r1 scope = 'O' conf_level = '4' ) ).
    lt_cover = VALUE #( ( uname = 'U6' roleid = c_r1 orgid = c_b conflevel = '4' scope = 'O' ) ).
    lt_vis = VALUE #( ( docid = c_doc uname = 'U6' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_cover ).
    go_env->insert_test_data( lt_vis ).
    DATA(ls) = row( iv_user = 'U6' iv_source = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = ls-scope exp = 'U' ).
    cl_abap_unit_assert=>assert_equals( act = ls-actions exp = `RD,UP` ).
  ENDMETHOD.

  METHOD access_role_with_sub.
    cl_abap_unit_assert=>assert_equals( act = row( iv_user = 'U2' iv_source = 'R' )-scope exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = row( iv_user = 'U2' iv_source = 'R' )-actions exp = `RD` ).
    cl_abap_unit_assert=>assert_equals( act = row( iv_user = 'U3' iv_source = 'R' )-scope exp = 'A' ).
  ENDMETHOD.

  METHOD access_hidden_user_not_listed.
    DATA(lt) = zcl_dh_doc_access=>who( c_doc ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt[ uname = 'U5' ] ) ) ).
  ENDMETHOD.

  METHOD access_grant_row.
    DATA lt_grant TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    lt_grant = VALUE #( ( doc_id = c_doc uname = 'U4' perm = 'E' valid_to = '99991231' granted_by = 'U1' )
                        ( doc_id = c_doc uname = 'U6' perm = 'V' valid_to = '20000101' granted_by = 'U1' ) ).
    go_env->insert_test_data( lt_grant ).
    DATA(ls) = row( iv_user = 'U4' iv_source = 'G' ).
    cl_abap_unit_assert=>assert_equals( act = ls-actions exp = `RD,UP,CH` ).
    cl_abap_unit_assert=>assert_equals( act = ls-valid_to exp = '99991231' ).
    cl_abap_unit_assert=>assert_initial( row( iv_user = 'U6' iv_source = 'G' ) ).
  ENDMETHOD.

  METHOD access_admin_all_actions.
    DATA lt_agr_users TYPE STANDARD TABLE OF agr_users WITH EMPTY KEY.
    DATA lt_agr_1251 TYPE STANDARD TABLE OF agr_1251 WITH EMPTY KEY.
    lt_agr_users = VALUE #( agr_name = 'Z_DH_ADMIN' from_dat = '20000101' to_dat = '99991231'
                            ( uname = 'ADM' ) ).
    lt_agr_1251 = VALUE #( ( agr_name = 'Z_DH_ADMIN' counter = 1 object = 'ZDH_APP' field = 'ACTVT' low = '02' ) ).
    go_env->insert_test_data( lt_agr_users ).
    go_env->insert_test_data( lt_agr_1251 ).
    DATA(ls) = row( iv_user = 'ADM' iv_source = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls-actions exp = `RD,UP,CH,DL,SH` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_related DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc    TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_manual TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_back   TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_same   TYPE zdh_uuid VALUE '000000000000000000000000000000D4',
               c_folder TYPE zdh_uuid VALUE '000000000000000000000000000000D5',
               c_hidden TYPE zdh_uuid VALUE '000000000000000000000000000000D6',
               c_trash  TYPE zdh_uuid VALUE '000000000000000000000000000000D7',
               c_fold   TYPE zdh_uuid VALUE '000000000000000000000000000000F1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS related_same_object_and_folder FOR TESTING.
    METHODS related_hides_invisible FOR TESTING.
ENDCLASS.

CLASS ltcl_related IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_REL' ) ( 'ZDH_DOC_OBJ' ) ( 'ZDH_FOLDER_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_rel TYPE STANDARD TABLE OF zdh_doc_rel WITH EMPTY KEY.
    DATA lt_obj TYPE STANDARD TABLE OF zdh_doc_obj WITH EMPTY KEY.
    DATA lt_fd TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( status = 'A' ( doc_id = c_doc ) ( doc_id = c_manual ) ( doc_id = c_back ) ( doc_id = c_same )
                      ( doc_id = c_folder ) ( doc_id = c_hidden ) ).
    APPEND VALUE #( doc_id = c_trash status = 'T' ) TO lt_doc.
    lt_rel = VALUE #( ( doc_id = c_doc rel_doc_id = c_manual rel_kind = 'Sözleşme' )
                      ( doc_id = c_back rel_doc_id = c_doc rel_kind = 'Ek' ) ).
    " c_manual aynı nesneye de bağlı: elle ilişki öncelikli, tek satır.
    lt_obj = VALUE #( bo_type = 'BKPF' bo_key = '100049000012026'
                      ( doc_id = c_doc ) ( doc_id = c_same ) ( doc_id = c_manual ) ( doc_id = c_hidden ) ).
    lt_fd = VALUE #( folder_id = c_fold ( doc_id = c_doc ) ( doc_id = c_folder ) ( doc_id = c_trash ) ).
    lt_vis = VALUE #( uname = 'ALICE' ( docid = c_doc ) ( docid = c_manual ) ( docid = c_back ) ( docid = c_same )
                      ( docid = c_folder ) ( docid = c_trash ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_rel ).
    go_env->insert_test_data( lt_obj ).
    go_env->insert_test_data( lt_fd ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD related_same_object_and_folder.
    DATA(lt) = zcl_dh_doc_access=>related( iv_doc = c_doc iv_user = 'ALICE' ).
    SORT lt BY rel_doc_id.
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ rel_doc_id = c_manual ]-source exp = 'M' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ rel_doc_id = c_manual ]-rel_kind exp = `Sözleşme` ).
    cl_abap_unit_assert=>assert_equals( act = lt[ rel_doc_id = c_back ]-source exp = 'M' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ rel_doc_id = c_same ]-source exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ rel_doc_id = c_folder ]-source exp = 'C' ).
  ENDMETHOD.

  METHOD related_hides_invisible.
    DATA(lt) = zcl_dh_doc_access=>related( iv_doc = c_doc iv_user = 'ALICE' ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt[ rel_doc_id = c_hidden ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt[ rel_doc_id = c_trash ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt[ rel_doc_id = c_doc ] ) ) ).
  ENDMETHOD.
ENDCLASS.
