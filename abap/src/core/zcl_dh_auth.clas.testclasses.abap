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
           tt_grant      TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY,
           tt_ulock      TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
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
    METHODS locked_with_grant_hidden FOR TESTING.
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

  METHOD locked_with_grant_hidden.
    " Kilitli kişi iç paylaşımla da göremez (kilit her yolu kapatır).
    DATA(lt_grant) = VALUE tt_grant( ( doc_id = c_doc uname = c_user perm = 'D' valid_to = sy-datum ) ).
    DATA(lt_lock) = VALUE tt_ulock( ( uname = c_user locked_by = 'ADMIN' ) ).
    go_env->insert_test_data( i_data = lt_grant ).
    go_env->insert_test_data( i_data = lt_lock ).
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
    METHODS locked_grant_no_download FOR TESTING.
    METHODS grant_download_allows_dw FOR TESTING.
ENDCLASS.

CLASS ltcl_doc_action IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZI_DH_USERSCOPE' ) ( 'ZDH_DOC' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_USER_LOCK' ) ) ).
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

  METHOD grant_download_allows_dw.
    grant( 'D' ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>get( c_user )->can_doc( iv_doc_id = c_doc iv_action = 'DW' ) ).
  ENDMETHOD.

  METHOD locked_grant_no_download.
    DATA lt_lock TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    grant( 'D' ).
    lt_lock = VALUE #( ( uname = c_user locked_by = 'ADMIN' ) ).
    go_env->insert_test_data( lt_lock ).
    DATA(lo_auth) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'DW' ) ).
    cl_abap_unit_assert=>assert_false( lo_auth->can_doc( iv_doc_id = c_doc iv_action = 'RD' ) ).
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

"! Yetki açıklaması, matris, uygulama izinleri ve alan kuralları (plan M7a Ruling 4–6).
"! Kapsam görünümü satırları doğrudan verilir (görünümün kuralları ltcl_scope'ta).
CLASS ltcl_explain DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_user TYPE syuname VALUE 'ALICE',
               c_r1   TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_r2   TYPE zdh_uuid VALUE '000000000000000000000000000000E2',
               c_u1   TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_u3   TYPE zdh_uuid VALUE '000000000000000000000000000000B3',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    "! R1 kapsam O (ALICE ana birimi U1), ZFI_INV/RD; kapsam görünümü U1 satırı.
    METHODS given_r1_own_unit IMPORTING iv_conf TYPE zdh_conf_level DEFAULT '4'.
    METHODS given_doc IMPORTING iv_org  TYPE zdh_uuid
                                iv_conf TYPE zdh_conf_level DEFAULT '1'.
    METHODS steps
      IMPORTING iv_action TYPE zdh_action DEFAULT 'RD'
                iv_doc    TYPE zdh_uuid OPTIONAL
      RETURNING VALUE(rt) TYPE zcl_dh_auth=>tt_step.
    METHODS explain_allowed_seven_steps FOR TESTING.
    METHODS explain_locked_first FOR TESTING.
    METHODS explain_no_role_perm FOR TESTING.
    METHODS explain_out_of_scope_doc FOR TESTING.
    METHODS explain_conf_level FOR TESTING.
    METHODS explain_grant_overrides_scope FOR TESTING.
    METHODS explain_no_home_unit FOR TESTING.
    METHODS explain_expired_role_no_perm FOR TESTING.
    "! M7a: açıklama zorlamayla aynı: D izni indirmeyi kapsar; engelli klasördeki belge görünmez.
    METHODS explain_grant_download FOR TESTING.
    METHODS explain_folder_blocked FOR TESTING.
    "! M8: hukuki kilit silmeyi engeller (adım 2 F, HOLD); okuma etkilenmez.
    METHODS explain_hold_blocks_delete FOR TESTING.
    METHODS matrix_cells_and_sources FOR TESTING.
    METHODS matrix_locked_marks_cells FOR TESTING.
    METHODS app_allowed_legacy_and_union FOR TESTING.
    METHODS app_value_max_over_roles FOR TESTING.
    "! Rol ekranı tüm izinleri kaldırılan alana NONE (0) yazar: alan ayarlı kalır, hiçbir kod izinli değil.
    METHODS app_area_none_marker_denies FOR TESTING.
    METHODS field_rule_most_permissive FOR TESTING.
    METHODS field_rule_all_restricted FOR TESTING.
ENDCLASS.

CLASS ltcl_explain IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_USER' ) ( 'ZDH_USER_LOCK' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_PERM' ) ( 'ZI_DH_ROLECOVER' )
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_FLD_RULE' ) ( 'ZDH_ROLE_APP' ) ( 'ZDH_DTYPE' )
      ( 'ZDH_FOLDER_DOC' ) ( 'ZI_DH_FOLDERBLOCKED' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dt TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_dt = VALUE #( ( doctype = 'ZFI_INV' ) ( doctype = 'ZHR_CV' ) ).
    go_env->insert_test_data( lt_dt ).
  ENDMETHOD.

  METHOD given_r1_own_unit.
    DATA lt_user TYPE STANDARD TABLE OF zdh_user WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    lt_user = VALUE #( ( uname = c_user org_id = c_u1 ) ).
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'O' conf_level = iv_conf ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' ) ).
    lt_cover = VALUE #( ( uname = c_user roleid = c_r1 orgid = c_u1 conflevel = iv_conf scope = 'O' ) ).
    go_env->insert_test_data( lt_user ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    go_env->insert_test_data( lt_cover ).
  ENDMETHOD.

  METHOD given_doc.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' org_id = iv_org conf_level = iv_conf status = 'A' ) ).
    go_env->insert_test_data( lt_doc ).
  ENDMETHOD.

  METHOD steps.
    rt = zcl_dh_auth=>get( c_user )->explain( iv_doctype = 'ZFI_INV' iv_action = iv_action iv_doc_id = iv_doc ).
  ENDMETHOD.

  METHOD explain_allowed_seven_steps.
    given_r1_own_unit( ).
    given_doc( c_u1 ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 7 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 3 ]-result exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'P' ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_locked_first.
    DATA lt_lock TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    given_r1_own_unit( ).
    lt_lock = VALUE #( ( uname = c_user locked_by = 'ADMIN' ) ).
    go_env->insert_test_data( lt_lock ).
    DATA(lt) = steps( ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-detail exp = `LOCKED` ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_no_role_perm.
    given_r1_own_unit( ).
    DATA(lt) = steps( iv_action = 'DL' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 3 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 3 ]-detail exp = `NOPERM` ).
    " Belge verilmedi: 2, 4, 5, 6 uygulanmaz.
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'N' ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_out_of_scope_doc.
    given_r1_own_unit( ).
    given_doc( c_u3 ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-detail exp = `SCOPE` ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_conf_level.
    given_r1_own_unit( '2' ).
    given_doc( iv_org = c_u1 iv_conf = '3' ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 5 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 5 ]-detail exp = `CONF` ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_grant_overrides_scope.
    DATA lt_grant TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    given_r1_own_unit( ).
    given_doc( c_u3 ).
    lt_grant = VALUE #( ( doc_id = c_doc uname = c_user perm = 'V' valid_to = '99991231' ) ).
    go_env->insert_test_data( lt_grant ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 6 ]-result exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 6 ]-detail exp = `GRANT:V` ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>decide( lt ) ).
    " Özel izin silmeyi kapsamaz.
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( steps( iv_action = 'DL' iv_doc = c_doc ) ) ).
  ENDMETHOD.

  METHOD explain_grant_download.
    DATA lt_grant TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    given_r1_own_unit( ).
    given_doc( c_u3 ).
    lt_grant = VALUE #( ( doc_id = c_doc uname = c_user perm = 'D' valid_to = '99991231' ) ).
    go_env->insert_test_data( lt_grant ).
    DATA(lt) = steps( iv_action = 'DW' iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 6 ]-result exp = 'P' ).
    cl_abap_unit_assert=>assert_true( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_folder_blocked.
    DATA lt_fd TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY.
    DATA lt_blk TYPE STANDARD TABLE OF zi_dh_folderblocked WITH EMPTY KEY.
    given_r1_own_unit( ).
    given_doc( c_u1 ).
    lt_fd = VALUE #( ( folder_id = '000000000000000000000000000000F1' doc_id = c_doc ) ).
    lt_blk = VALUE #( ( folderid = '000000000000000000000000000000F1' uname = c_user ) ).
    go_env->insert_test_data( lt_fd ).
    go_env->insert_test_data( lt_blk ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-detail exp = `FOLDER` ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt ) ).
  ENDMETHOD.

  METHOD explain_hold_blocks_delete.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    given_r1_own_unit( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' org_id = c_u1 conf_level = '1' status = 'A' hold = abap_true ) ).
    go_env->insert_test_data( lt_doc ).
    DATA(lt_dl) = steps( iv_action = 'DL' iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt_dl[ 2 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt_dl[ 2 ]-detail exp = `HOLD` ).
    cl_abap_unit_assert=>assert_false( zcl_dh_auth=>decide( lt_dl ) ).
    DATA(lt_rd) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt_rd[ 2 ]-result exp = 'P' ).
  ENDMETHOD.

  METHOD explain_no_home_unit.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'O' conf_level = '4' ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    given_doc( c_u1 ).
    DATA(lt) = steps( iv_doc = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-result exp = 'F' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-detail exp = `NOHOME` ).
  ENDMETHOD.

  METHOD explain_expired_role_no_perm.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' valid_to = '20200101' ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    DATA(lt) = steps( ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 3 ]-result exp = 'F' ).
  ENDMETHOD.

  METHOD matrix_cells_and_sources.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'O' )
                     ( uname = c_user role_id = c_r2 scope = 'A' ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' )
                       ( role_id = c_r2 doctype = 'ZFI_INV' action = 'RD' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    DATA(lt) = zcl_dh_auth=>get( c_user )->matrix( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 18 ).
    DATA(ls_rd) = lt[ doctype = 'ZFI_INV' action = 'RD' ].
    cl_abap_unit_assert=>assert_true( ls_rd-allowed ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_rd-sources ) exp = 2 ).
    cl_abap_unit_assert=>assert_false( lt[ doctype = 'ZFI_INV' action = 'DL' ]-allowed ).
    cl_abap_unit_assert=>assert_false( lt[ doctype = 'ZHR_CV' action = 'RD' ]-allowed ).
  ENDMETHOD.

  METHOD matrix_locked_marks_cells.
    DATA lt_lock TYPE STANDARD TABLE OF zdh_user_lock WITH EMPTY KEY.
    given_r1_own_unit( ).
    lt_lock = VALUE #( ( uname = c_user locked_by = 'ADMIN' ) ).
    go_env->insert_test_data( lt_lock ).
    DATA(lt) = zcl_dh_auth=>get( c_user )->matrix( ).
    DATA(ls_rd) = lt[ doctype = 'ZFI_INV' action = 'RD' ].
    cl_abap_unit_assert=>assert_false( ls_rd-allowed ).
    cl_abap_unit_assert=>assert_true( ls_rd-locked ).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_rd-sources ) exp = 1 ).
  ENDMETHOD.

  METHOD app_allowed_legacy_and_union.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' ) ( uname = c_user role_id = c_r2 scope = 'A' ) ).
    go_env->insert_test_data( lt_ur ).
    DATA(lo) = zcl_dh_auth=>get( c_user ).
    " Satır yok: eski davranış (Ruling 5).
    cl_abap_unit_assert=>assert_false( lo->has_area( 'SHARE' ) ).
    cl_abap_unit_assert=>assert_equals( act = lo->app_allowed( iv_area = 'SHARE' iv_code = 'EXT' ) exp = abap_undefined ).
    lt_app = VALUE #( ( role_id = c_r1 area = 'SHARE' code = 'INT' value = 1 )
                      ( role_id = c_r2 area = 'SHARE' code = 'LINK' value = 1 ) ).
    go_env->insert_test_data( lt_app ).
    cl_abap_unit_assert=>assert_true( lo->has_area( 'SHARE' ) ).
    cl_abap_unit_assert=>assert_equals( act = lo->app_allowed( iv_area = 'SHARE' iv_code = 'LINK' ) exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = lo->app_allowed( iv_area = 'SHARE' iv_code = 'EXT' ) exp = abap_false ).
  ENDMETHOD.

  METHOD app_area_none_marker_denies.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' ) ).
    lt_app = VALUE #( ( role_id = c_r1 area = 'REG' code = 'NONE' value = 0 ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_app ).
    DATA(lo) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_true( lo->has_area( 'REG' ) ).
    cl_abap_unit_assert=>assert_equals( act = lo->app_allowed( iv_area = 'REG' iv_code = 'I' ) exp = abap_false ).
  ENDMETHOD.

  METHOD app_value_max_over_roles.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' ) ( uname = c_user role_id = c_r2 scope = 'A' ) ).
    lt_app = VALUE #( ( role_id = c_r1 area = 'SHARE' code = 'MAXDAYS' value = 7 )
                      ( role_id = c_r2 area = 'SHARE' code = 'MAXDAYS' value = 30 ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_app ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_auth=>get( c_user )->app_value( iv_area = 'SHARE' iv_code = 'MAXDAYS' )
                                        exp = 30 ).
  ENDMETHOD.

  METHOD field_rule_most_permissive.
    DATA lt_rule TYPE STANDARD TABLE OF zdh_fld_rule WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' ) ( uname = c_user role_id = c_r2 scope = 'A' ) ).
    lt_rule = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' fieldname = 'IBAN' fld_rule = 'M' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_rule ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_auth=>get( c_user )->field_rule( iv_doctype = 'ZFI_INV' iv_field = 'IBAN' ) ).
  ENDMETHOD.

  METHOD field_rule_all_restricted.
    DATA lt_rule TYPE STANDARD TABLE OF zdh_fld_rule WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = c_user role_id = c_r1 scope = 'A' ) ( uname = c_user role_id = c_r2 scope = 'A' ) ).
    lt_rule = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' fieldname = 'IBAN' fld_rule = 'H' )
                       ( role_id = c_r2 doctype = 'ZFI_INV' fieldname = 'IBAN' fld_rule = 'M' ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_rule ).
    DATA(lo) = zcl_dh_auth=>get( c_user ).
    cl_abap_unit_assert=>assert_equals( act = lo->field_rule( iv_doctype = 'ZFI_INV' iv_field = 'IBAN' ) exp = 'M' ).
    " 7. adım alan kurallarını listeler, engellemez.
    DATA(lt) = lo->explain( iv_doctype = 'ZFI_INV' iv_action = 'RD' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 7 ]-detail exp = `FIELDS:IBAN=M` ).
  ENDMETHOD.
ENDCLASS.

"! ZC_DH_DocIndexMasked ve ZI_DH_UserFieldRule (plan M7a Task 7, Ruling 6): maske son 4 karakteri açık bırakır;
"! kuralsız bir rol alanı serbest bırakır (maskeli satır yok).
CLASS ltcl_mask DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_r1  TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_r2  TYPE zdh_uuid VALUE '000000000000000000000000000000B2'.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given IMPORTING iv_value TYPE csequence iv_roles TYPE i DEFAULT 1.
    METHODS masked RETURNING VALUE(rt) TYPE string_table.
    METHODS field_rule_mask_last4 FOR TESTING.
    METHODS field_rule_mask_short_value FOR TESTING.
    METHODS field_rule_mask_free_role FOR TESTING.
ENDCLASS.

CLASS ltcl_mask IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZC_DH_DOCINDEXMASKED'
                                              i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD given.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_dt TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_rule TYPE STANDARD TABLE OF zdh_fld_rule WITH EMPTY KEY.
    lt_idx = VALUE #( ( doc_id = c_doc fieldname = 'IBAN' value_c = iv_value ) ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' ) ).
    lt_dt = VALUE #( ( doctype = 'ZFI_INV' ) ).
    lt_ur = VALUE #( ( uname = sy-uname role_id = c_r1 ) ).
    IF iv_roles > 1.
      APPEND VALUE #( uname = sy-uname role_id = c_r2 ) TO lt_ur.
    ENDIF.
    lt_rule = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' fieldname = 'IBAN' fld_rule = 'M' ) ).
    go_env->insert_test_data( lt_idx ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_dt ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_rule ).
  ENDMETHOD.

  METHOD masked.
    SELECT ValueMasked FROM zc_dh_docindexmasked WHERE DocId = @c_doc INTO TABLE @rt.
  ENDMETHOD.

  METHOD field_rule_mask_last4.
    given( `1234567890` ).
    cl_abap_unit_assert=>assert_equals( act = masked( ) exp = VALUE string_table( ( `****7890` ) ) ).
  ENDMETHOD.

  METHOD field_rule_mask_short_value.
    given( `123` ).
    cl_abap_unit_assert=>assert_equals( act = masked( ) exp = VALUE string_table( ( `****` ) ) ).
  ENDMETHOD.

  METHOD field_rule_mask_free_role.
    " İkinci rolde kural yok: en serbest kazanır, alan maskelenmez (Review Focus 4).
    given( iv_value = `1234567890` iv_roles = 2 ).
    cl_abap_unit_assert=>assert_initial( masked( ) ).
  ENDMETHOD.
ENDCLASS.
