"! Görünürlük: ZI_DH_DocVisible üzerinden, alttaki tablolar CDS test ortamında taklit edilir.
CLASS ltcl_visibility DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: tt_user_role  TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY,
           tt_perm       TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY,
           tt_flat       TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY,
           tt_doc        TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY,
           tt_folder_doc TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY,
           tt_eff        TYPE STANDARD TABLE OF zdh_folder_eff WITH EMPTY KEY,
           tt_role       TYPE STANDARD TABLE OF zdh_role WITH EMPTY KEY,
           tt_grant      TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    CONSTANTS: c_user   TYPE syuname VALUE 'DH_TESTER',
               c_role   TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_org_a  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_org_b  TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_doc    TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_fold1  TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_fold2  TYPE zdh_uuid VALUE '000000000000000000000000000000F2'.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    "! Birim ağacı A > B; belge B biriminde, INVOICE, gizlilik 1. Kullanıcıya rol atanmaz.
    METHODS given_doc_in_unit_b.
    METHODS given_role_at
      IMPORTING iv_org      TYPE zdh_uuid
                iv_incl_sub TYPE abap_boolean
                iv_conf     TYPE zdh_conf_level DEFAULT '4'
                iv_doctype  TYPE zdh_doctype DEFAULT 'INVOICE'.
    METHODS can_read RETURNING VALUE(rv) TYPE abap_bool.
    METHODS no_role_sees_nothing FOR TESTING.
    METHODS incl_sub_sees_child_unit FOR TESTING.
    METHODS no_incl_sub_misses_child FOR TESTING.
    METHODS conf_level_above_user_hidden FOR TESTING.
    METHODS blocked_plus_open_visible FOR TESTING.
    METHODS only_blocked_folder_hidden FOR TESTING.
    METHODS wildcard_doctype_perm FOR TESTING.
    " Belgeye özel izin (plan M3 Ruling 5, Review Focus 5)
    METHODS grant_makes_visible FOR TESTING.
    METHODS grant_expired_not_visible FOR TESTING.
ENDCLASS.

CLASS ltcl_visibility IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_DOCVISIBLE'
                                              i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    given_doc_in_unit_b( ).
  ENDMETHOD.

  METHOD given_doc_in_unit_b.
    DATA(lt_flat) = VALUE tt_flat( ( ancestor_id = c_org_a org_id = c_org_a depth = 0 )
                                   ( ancestor_id = c_org_a org_id = c_org_b depth = 1 )
                                   ( ancestor_id = c_org_b org_id = c_org_b depth = 0 ) ).
    DATA(lt_doc) = VALUE tt_doc( ( doc_id = c_doc doctype = 'INVOICE' org_id = c_org_b conf_level = '1' status = 'A' ) ).
    DATA(lt_role) = VALUE tt_role( ( role_id = c_role code = 'CLERK' ) ).
    go_env->insert_test_data( i_data = lt_flat ).
    go_env->insert_test_data( i_data = lt_doc ).
    go_env->insert_test_data( i_data = lt_role ).
  ENDMETHOD.

  METHOD given_role_at.
    DATA(lt_ur) = VALUE tt_user_role( ( uname = c_user role_id = c_role org_id = iv_org
                                        incl_sub = iv_incl_sub conf_level = iv_conf ) ).
    DATA(lt_perm) = VALUE tt_perm( ( role_id = c_role doctype = iv_doctype action = 'RD' ) ).
    go_env->insert_test_data( i_data = lt_ur ).
    go_env->insert_test_data( i_data = lt_perm ).
  ENDMETHOD.

  METHOD can_read.
    rv = zcl_dh_auth=>get( c_user )->can_read( c_doc ).
  ENDMETHOD.

  METHOD no_role_sees_nothing.
    cl_abap_unit_assert=>assert_false( can_read( ) ).
  ENDMETHOD.

  METHOD incl_sub_sees_child_unit.
    given_role_at( iv_org = c_org_a iv_incl_sub = abap_true ).
    cl_abap_unit_assert=>assert_true( can_read( ) ).
  ENDMETHOD.

  METHOD no_incl_sub_misses_child.
    given_role_at( iv_org = c_org_a iv_incl_sub = abap_false ).
    cl_abap_unit_assert=>assert_false( can_read( ) ).
  ENDMETHOD.

  METHOD conf_level_above_user_hidden.
    given_role_at( iv_org = c_org_b iv_incl_sub = abap_false iv_conf = '0' ).
    cl_abap_unit_assert=>assert_false( can_read( ) ).
  ENDMETHOD.

  METHOD blocked_plus_open_visible.
    given_role_at( iv_org = c_org_b iv_incl_sub = abap_false ).
    DATA(lt_fd) = VALUE tt_folder_doc( ( folder_id = c_fold1 doc_id = c_doc ) ( folder_id = c_fold2 doc_id = c_doc ) ).
    DATA(lt_eff) = VALUE tt_eff( ( folder_id = c_fold1 principal_kind = 'R' principal = 'CLERK' blocked = abap_true ) ).
    go_env->insert_test_data( i_data = lt_fd ).
    go_env->insert_test_data( i_data = lt_eff ).
    cl_abap_unit_assert=>assert_true( can_read( ) ).
  ENDMETHOD.

  METHOD only_blocked_folder_hidden.
    given_role_at( iv_org = c_org_b iv_incl_sub = abap_false ).
    DATA(lt_fd) = VALUE tt_folder_doc( ( folder_id = c_fold1 doc_id = c_doc ) ).
    DATA(lt_eff) = VALUE tt_eff( ( folder_id = c_fold1 principal_kind = 'R' principal = 'CLERK' blocked = abap_true ) ).
    go_env->insert_test_data( i_data = lt_fd ).
    go_env->insert_test_data( i_data = lt_eff ).
    cl_abap_unit_assert=>assert_false( can_read( ) ).
  ENDMETHOD.

  METHOD wildcard_doctype_perm.
    given_role_at( iv_org = c_org_b iv_incl_sub = abap_false iv_doctype = '*' ).
    cl_abap_unit_assert=>assert_true( can_read( ) ).
  ENDMETHOD.

  METHOD grant_makes_visible.
    " Rolü yok, belge engelli klasörde: izin yine de gösterir (paylaşan bilerek verdi).
    DATA(lt_grant) = VALUE tt_grant( ( doc_id = c_doc uname = c_user perm = 'V' valid_to = sy-datum ) ).
    DATA(lt_fd) = VALUE tt_folder_doc( ( folder_id = c_fold1 doc_id = c_doc ) ).
    go_env->insert_test_data( i_data = lt_grant ).
    go_env->insert_test_data( i_data = lt_fd ).
    cl_abap_unit_assert=>assert_true( can_read( ) ).
  ENDMETHOD.

  METHOD grant_expired_not_visible.
    DATA(lt_grant) = VALUE tt_grant( ( doc_id = c_doc uname = c_user perm = 'E' valid_to = sy-datum - 1 ) ).
    go_env->insert_test_data( i_data = lt_grant ).
    cl_abap_unit_assert=>assert_false( can_read( ) ).
  ENDMETHOD.
ENDCLASS.

"! Belge düzeyinde işlem: kapsam ya da geçerli izin (V/D → RD, E → RD UP CH).
CLASS ltcl_doc_action DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_user TYPE syuname VALUE 'DH_TESTER',
               c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS grant
      IMPORTING iv_perm     TYPE zdh_share_perm
                iv_valid_to TYPE d DEFAULT '99991231'.
    METHODS grant_edit_allows_upload FOR TESTING.
    METHODS grant_view_no_upload FOR TESTING.
    METHODS grant_expired_no_read FOR TESTING.
    METHODS grant_never_deletes FOR TESTING.
    METHODS scope_still_counts FOR TESTING.
ENDCLASS.

CLASS ltcl_doc_action IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZI_DH_USERSCOPE' ) ( 'ZDH_DOC' ) ( 'ZDH_DOC_GRANT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'INVOICE' org_id = c_org conf_level = '1' status = 'A' ) ).
    go_env->insert_test_data( lt_doc ).
  ENDMETHOD.

  METHOD grant.
    DATA lt_grant TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    lt_grant = VALUE #( ( doc_id = c_doc uname = c_user perm = iv_perm valid_to = iv_valid_to ) ).
    go_env->insert_test_data( lt_grant ).
  ENDMETHOD.

  METHOD grant_edit_allows_upload.
    grant( 'E' ).
    DATA(lo_auth) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_true( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'UP' ) ).
    cl_abap_unit_assert=>assert_true( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'CH' ) ).
    cl_abap_unit_assert=>assert_true( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'RD' ) ).
  ENDMETHOD.

  METHOD grant_view_no_upload.
    grant( 'V' ).
    DATA(lo_auth) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_true( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'RD' ) ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'UP' ) ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'CH' ) ).
  ENDMETHOD.

  METHOD grant_expired_no_read.
    DATA(lv_yesterday) = CONV d( sy-datum - 1 ).
    grant( iv_perm = 'E' iv_valid_to = lv_yesterday ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>get( c_user )->can_doc( iv_doc_id = c_doc iv_action = 'RD' ) ).
  ENDMETHOD.

  METHOD grant_never_deletes.
    grant( 'E' ).
    DATA(lo_auth) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'DL' ) ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'SH' ) ).
  ENDMETHOD.

  METHOD scope_still_counts.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    lt_scope = VALUE #( ( uname = c_user doctype = '*' action = 'DL' orgid = c_org conflevel = '4' ) ).
    go_env->insert_test_data( lt_scope ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>get( c_user )->can_doc( iv_doc_id = c_doc iv_action = 'DL' ) ).
  ENDMETHOD.
ENDCLASS.

"! İşlem yetkisi: ZI_DH_UserScope doğrudan taklit edilir.
CLASS ltcl_action DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_user TYPE syuname VALUE 'DH_TESTER',
               c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS can_upload_with_perm FOR TESTING.
    METHODS wildcard_allows_any_doctype FOR TESTING.
    METHODS check_raises_040 FOR TESTING.
ENDCLASS.

CLASS ltcl_action IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZI_DH_USERSCOPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_scope = VALUE #( ( uname = c_user doctype = 'INVOICE' action = 'UP' orgid = c_org conflevel = '4' )
                        ( uname = c_user doctype = '*' action = 'RD' orgid = c_org conflevel = '4' ) ).
    go_env->insert_test_data( lt_scope ).
  ENDMETHOD.

  METHOD can_upload_with_perm.
    DATA(lo_auth) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_true( lo_auth->can( iv_action = 'UP' iv_doctype = 'INVOICE' iv_org_id = c_org ) ).
    cl_abap_unit_assert=>assert_false( lo_auth->can( iv_action = 'UP' iv_doctype = 'CONTRACT' iv_org_id = c_org ) ).
  ENDMETHOD.

  METHOD wildcard_allows_any_doctype.
    cl_abap_unit_assert=>assert_true(
      zcl_dh_auth=>get( c_user )->can( iv_action = 'RD' iv_doctype = 'CONTRACT' iv_org_id = c_org ) ).
  ENDMETHOD.

  METHOD check_raises_040.
    TRY.
        zcl_dh_auth=>get( c_user )->check( iv_action = 'DL' iv_doctype = 'INVOICE' iv_org_id = c_org ).
        cl_abap_unit_assert=>fail( 'expected 040' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '040' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_admin DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS teardown.
    METHODS admin_double_wins FOR TESTING.
ENDCLASS.

CLASS ltcl_admin IMPLEMENTATION.
  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD admin_double_wins.
    zcl_dh_auth=>set_admin_double( abap_true ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>get( 'NOBODY' )->is_admin( ) ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>get( 'NOBODY' )->is_admin( ) ).
  ENDMETHOD.
ENDCLASS.

"! M7a Task 1: kapsam türleri, geçerlilik ve kilit (ZI_DH_UserScope).
"! Birimler: S1 sektörü altında U1, U2; S2 sektörü altında U3. Kişinin ana birimi U1.
CLASS ltcl_scope DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: tt_user_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY,
           tt_perm      TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY,
           tt_flat      TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY,
           tt_org       TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY,
           tt_user      TYPE STANDARD TABLE OF zdh_user WITH EMPTY KEY,
           tt_lock      TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    CONSTANTS: c_user TYPE syuname VALUE 'ALICE',
               c_role TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_s1   TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_u1   TYPE zdh_uuid VALUE '000000000000000000000000000000A2',
               c_u2   TYPE zdh_uuid VALUE '000000000000000000000000000000A3',
               c_s2   TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_u3   TYPE zdh_uuid VALUE '000000000000000000000000000000B2'.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_orgs.
    METHODS assign
      IMPORTING iv_scope TYPE zdh_scope
                iv_org   TYPE zdh_uuid OPTIONAL
                iv_sub   TYPE abap_boolean DEFAULT abap_false
                iv_from  TYPE d OPTIONAL
                iv_to    TYPE d OPTIONAL.
    METHODS home IMPORTING iv_org TYPE zdh_uuid DEFAULT c_u1.
    METHODS orgs RETURNING VALUE(rt) TYPE string_table.
    METHODS scope_own_unit FOR TESTING.
    METHODS scope_own_sector FOR TESTING.
    METHODS scope_all FOR TESTING.
    METHODS scope_specific_incl_sub FOR TESTING.
    METHODS scope_expired FOR TESTING.
    METHODS scope_not_started FOR TESTING.
    METHODS scope_locked FOR TESTING.
    METHODS scope_own_unit_no_home FOR TESTING.
ENDCLASS.

CLASS ltcl_scope IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_USERSCOPE'
                                              i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    given_orgs( ).
  ENDMETHOD.

  METHOD given_orgs.
    go_env->clear_doubles( ).
    DATA(lt_org) = VALUE tt_org( ( org_id = c_s1 kind = 'S' ) ( org_id = c_u1 parent_id = c_s1 kind = 'U' )
                                 ( org_id = c_u2 parent_id = c_s1 kind = 'U' ) ( org_id = c_s2 kind = 'S' )
                                 ( org_id = c_u3 parent_id = c_s2 kind = 'U' ) ).
    DATA(lt_flat) = VALUE tt_flat( ( ancestor_id = c_s1 org_id = c_s1 depth = 0 )
                                   ( ancestor_id = c_s1 org_id = c_u1 depth = 1 )
                                   ( ancestor_id = c_s1 org_id = c_u2 depth = 1 )
                                   ( ancestor_id = c_u1 org_id = c_u1 depth = 0 )
                                   ( ancestor_id = c_u2 org_id = c_u2 depth = 0 )
                                   ( ancestor_id = c_s2 org_id = c_s2 depth = 0 )
                                   ( ancestor_id = c_s2 org_id = c_u3 depth = 1 )
                                   ( ancestor_id = c_u3 org_id = c_u3 depth = 0 ) ).
    DATA(lt_perm) = VALUE tt_perm( ( role_id = c_role doctype = 'ZFI_INV' action = 'RD' ) ).
    go_env->insert_test_data( i_data = lt_org ).
    go_env->insert_test_data( i_data = lt_flat ).
    go_env->insert_test_data( i_data = lt_perm ).
  ENDMETHOD.

  METHOD assign.
    DATA(lt_ur) = VALUE tt_user_role( ( uname = c_user role_id = c_role org_id = iv_org incl_sub = iv_sub
                                        conf_level = '2' scope = iv_scope valid_from = iv_from valid_to = iv_to ) ).
    go_env->insert_test_data( i_data = lt_ur ).
  ENDMETHOD.

  METHOD home.
    DATA(lt_user) = VALUE tt_user( ( uname = c_user org_id = iv_org ) ).
    go_env->insert_test_data( i_data = lt_user ).
  ENDMETHOD.

  METHOD orgs.
    SELECT DISTINCT orgid FROM zi_dh_userscope WHERE uname = @c_user ORDER BY orgid INTO TABLE @DATA(lt_ids).
    rt = VALUE #( FOR ls IN lt_ids ( CONV string( ls-orgid ) ) ).
  ENDMETHOD.

  METHOD scope_own_unit.
    home( ).
    assign( 'O' ).
    cl_abap_unit_assert=>assert_equals( act = orgs( ) exp = VALUE string_table( ( CONV #( c_u1 ) ) ) ).
  ENDMETHOD.

  METHOD scope_own_sector.
    home( ).
    assign( 'S' ).
    cl_abap_unit_assert=>assert_equals(
      act = orgs( ) exp = VALUE string_table( ( CONV #( c_s1 ) ) ( CONV #( c_u1 ) ) ( CONV #( c_u2 ) ) ) ).
  ENDMETHOD.

  METHOD scope_all.
    home( ).
    assign( 'A' ).
    cl_abap_unit_assert=>assert_equals( act = lines( orgs( ) ) exp = 5 ).
  ENDMETHOD.

  METHOD scope_specific_incl_sub.
    assign( iv_scope = 'B' iv_org = c_s2 iv_sub = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = orgs( ) exp = VALUE string_table( ( CONV #( c_s2 ) ) ( CONV #( c_u3 ) ) ) ).
    " Boş kapsam eski kayıtlar içindir: B gibi davranır.
    given_orgs( ).
    assign( iv_scope = ' ' iv_org = c_s2 iv_sub = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = lines( orgs( ) ) exp = 2 ).
  ENDMETHOD.

  METHOD scope_expired.
    home( ).
    assign( iv_scope = 'A' iv_from = '20200101' iv_to = CONV d( sy-datum - 1 ) ).
    cl_abap_unit_assert=>assert_initial( orgs( ) ).
  ENDMETHOD.

  METHOD scope_not_started.
    home( ).
    assign( iv_scope = 'A' iv_from = CONV d( sy-datum + 1 ) ).
    cl_abap_unit_assert=>assert_initial( orgs( ) ).
  ENDMETHOD.

  METHOD scope_locked.
    home( ).
    assign( 'A' ).
    DATA(lt_lock) = VALUE tt_lock( ( uname = c_user locked_by = 'ADMIN' reason = 'İzinli' ) ).
    go_env->insert_test_data( i_data = lt_lock ).
    cl_abap_unit_assert=>assert_initial( orgs( ) ).
  ENDMETHOD.

  METHOD scope_own_unit_no_home.
    assign( 'O' ).
    cl_abap_unit_assert=>assert_initial( orgs( ) ).
  ENDMETHOD.
ENDCLASS.
