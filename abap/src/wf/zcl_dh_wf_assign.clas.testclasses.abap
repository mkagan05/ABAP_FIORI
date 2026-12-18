CLASS ltcl_assign DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_s1 TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_u1 TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_u2 TYPE zdh_uuid VALUE '000000000000000000000000000000B2',
               c_u3 TYPE zdh_uuid VALUE '000000000000000000000000000000B3',
               c_r1 TYPE zdh_uuid VALUE '000000000000000000000000000000C1',
               c_r2 TYPE zdh_uuid VALUE '000000000000000000000000000000C2',
               c_r9 TYPE zdh_uuid VALUE '000000000000000000000000000000C9'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS resolve
      IMPORTING iv_assign TYPE zdh_wf_assign_kind
                iv_org    TYPE zdh_uuid
                iv_role   TYPE zdh_uuid OPTIONAL
                iv_uname  TYPE syuname OPTIONAL
                iv_prev   TYPE syuname OPTIONAL
      RETURNING VALUE(rt) TYPE zcl_dh_wf_assign=>tt_assignee.
    METHODS names
      IMPORTING it_list   TYPE zcl_dh_wf_assign=>tt_assignee
      RETURNING VALUE(rv) TYPE string.
    METHODS unit_manager FOR TESTING.
    METHODS role_in_doc_org FOR TESTING.
    METHODS role_with_incl_sub_parent FOR TESTING.
    METHODS sector_manager FOR TESTING.
    METHODS specific_user FOR TESTING.
    METHODS prev_actor_manager FOR TESTING.
    METHODS fallback_unit_manager FOR TESTING.
    METHODS fallback_owner FOR TESTING.
    METHODS subst_active_resolved FOR TESTING.
    METHODS subst_expired_not_resolved FOR TESTING.
    METHODS role_scope_all_holder FOR TESTING.
    METHODS prev_actor_home_unit FOR TESTING.
ENDCLASS.

CLASS ltcl_assign IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' )
                                                                           ( 'ZDH_USER_ROLE' ) ( 'ZDH_SUBST' )
                                                                           ( 'ZI_DH_ROLECOVER' ) ( 'ZDH_USER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    " S1 (sektör, SECMGR) > U1 (UNITMGR) > U3 ; S1 > U2 (yöneticisiz).
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_role TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_org = VALUE #( ( org_id = c_s1 kind = 'S' code = 'S1' manager = 'SECMGR' )
                      ( org_id = c_u1 parent_id = c_s1 kind = 'U' code = 'U1' manager = 'UNITMGR' )
                      ( org_id = c_u2 parent_id = c_s1 kind = 'U' code = 'U2' )
                      ( org_id = c_u3 parent_id = c_u1 kind = 'U' code = 'U3' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_s1 org_id = c_s1 depth = 0 )
                       ( ancestor_id = c_u1 org_id = c_u1 depth = 0 )
                       ( ancestor_id = c_s1 org_id = c_u1 depth = 1 )
                       ( ancestor_id = c_u2 org_id = c_u2 depth = 0 )
                       ( ancestor_id = c_s1 org_id = c_u2 depth = 1 )
                       ( ancestor_id = c_u3 org_id = c_u3 depth = 0 )
                       ( ancestor_id = c_u1 org_id = c_u3 depth = 1 )
                       ( ancestor_id = c_s1 org_id = c_u3 depth = 2 ) ).
    lt_role = VALUE #( ( uname = 'ALICE' role_id = c_r1 org_id = c_u1 incl_sub = abap_false )
                       ( uname = 'BOB' role_id = c_r1 org_id = c_u1 incl_sub = abap_true )
                       ( uname = 'CAROL' role_id = c_r1 org_id = c_s1 incl_sub = abap_true )
                       ( uname = 'DAVE' role_id = c_r1 org_id = c_u2 incl_sub = abap_false )
                       ( uname = 'ERIN' role_id = c_r9 org_id = c_u1 incl_sub = abap_false ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_role ).
    " ZI_DH_RoleCover'ın bu atamalar için verdiği satırlar (B kapsamı; süresi geçen/kilitli olan görünümde elenir).
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    lt_cover = VALUE #( ( uname = 'ALICE' roleid = c_r1 orgid = c_u1 )
                        ( uname = 'BOB' roleid = c_r1 orgid = c_u1 )
                        ( uname = 'BOB' roleid = c_r1 orgid = c_u3 )
                        ( uname = 'CAROL' roleid = c_r1 orgid = c_s1 )
                        ( uname = 'CAROL' roleid = c_r1 orgid = c_u1 )
                        ( uname = 'CAROL' roleid = c_r1 orgid = c_u2 )
                        ( uname = 'CAROL' roleid = c_r1 orgid = c_u3 )
                        ( uname = 'DAVE' roleid = c_r1 orgid = c_u2 )
                        ( uname = 'ERIN' roleid = c_r9 orgid = c_u1 ) ).
    go_env->insert_test_data( lt_cover ).
  ENDMETHOD.

  METHOD resolve.
    rt = zcl_dh_wf_assign=>resolve( is_step       = VALUE #( assign_kind = iv_assign role_id = iv_role uname = iv_uname )
                                    iv_org        = iv_org
                                    iv_prev_actor = iv_prev
                                    iv_owner      = 'OWNER' ).
  ENDMETHOD.

  METHOD names.
    rv = concat_lines_of( table = VALUE string_table( FOR a IN it_list ( CONV #( a-assignee ) ) ) sep = `,` ).
  ENDMETHOD.

  METHOD unit_manager.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'unitmgr' iv_org = c_u1 ) ) exp = `UNITMGR` ).
  ENDMETHOD.

  METHOD role_in_doc_org.
    " DAVE başka birimde; CAROL sektörden alt birimleri kapsar.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'role' iv_org = c_u1 iv_role = c_r1 ) )
                                        exp = `ALICE,BOB,CAROL` ).
  ENDMETHOD.

  METHOD role_with_incl_sub_parent.
    " U3, U1'in altında: ALICE alt birimleri kapsamaz.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'role' iv_org = c_u3 iv_role = c_r1 ) )
                                        exp = `BOB,CAROL` ).
  ENDMETHOD.

  METHOD sector_manager.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'sector' iv_org = c_u3 ) ) exp = `SECMGR` ).
  ENDMETHOD.

  METHOD specific_user.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'user' iv_org = c_u1 iv_uname = 'FRANK' ) )
                                        exp = `FRANK` ).
  ENDMETHOD.

  METHOD prev_actor_manager.
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'prev' iv_org = c_u2 iv_prev = 'ERIN' ) )
                                        exp = `UNITMGR` ).
  ENDMETHOD.

  METHOD fallback_unit_manager.
    DATA(lt_list) = resolve( iv_assign = 'role' iv_org = c_u1 iv_role = c_r2 ).
    cl_abap_unit_assert=>assert_equals( act = names( lt_list ) exp = `UNITMGR` ).
    cl_abap_unit_assert=>assert_not_initial( lt_list[ 1 ]-note ).
  ENDMETHOD.

  METHOD fallback_owner.
    DATA(lt_list) = resolve( iv_assign = 'role' iv_org = c_u2 iv_role = c_r2 ).
    cl_abap_unit_assert=>assert_equals( act = names( lt_list ) exp = `OWNER` ).
    cl_abap_unit_assert=>assert_not_initial( lt_list[ 1 ]-note ).
  ENDMETHOD.

  METHOD subst_active_resolved.
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_subst = VALUE #( ( uname = 'UNITMGR' date_from = '20261208' date_to = '20261214' subst = 'SUBUSER' ) ).
    go_env->insert_test_data( lt_subst ).
    " Görev asıl kişide kalır; vekil okuma ve karar anında (ZI_DH_TaskVisible, can_decide) çözülür.
    " Böylece asıl kişi görmeye devam eder, süre bitince vekil görmez (Review Focus 1).
    DATA(lt_list) = resolve( iv_assign = 'unitmgr' iv_org = c_u1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_list[ 1 ]-assignee exp = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_list[ 1 ]-orig_assignee exp = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_assign=>substitute( iv_uname = 'UNITMGR' iv_date = '20261209' ) exp = 'SUBUSER' ).
  ENDMETHOD.

  METHOD subst_expired_not_resolved.
    DATA lt_subst TYPE STANDARD TABLE OF zdh_subst WITH EMPTY KEY.
    lt_subst = VALUE #( ( uname = 'UNITMGR' date_from = '20261201' date_to = '20261208' subst = 'SUBUSER' ) ).
    go_env->insert_test_data( lt_subst ).
    DATA(lt_list) = resolve( iv_assign = 'unitmgr' iv_org = c_u1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_list[ 1 ]-assignee exp = 'UNITMGR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_list[ 1 ]-orig_assignee exp = 'UNITMGR' ).
  ENDMETHOD.

  METHOD role_scope_all_holder.
    " GINA'nın atama satırı başka birimde ama kapsamı "Tümü": kapsam görünümü U1'i de verir.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    lt_cover = VALUE #( ( uname = 'GINA' roleid = c_r1 orgid = c_u1 scope = 'A' ) ).
    go_env->insert_test_data( lt_cover ).
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'role' iv_org = c_u1 iv_role = c_r1 ) )
                                        exp = `ALICE,BOB,CAROL,GINA` ).
  ENDMETHOD.

  METHOD prev_actor_home_unit.
    " HANK'in rolü yok; ana birimi kişi kaydında (ZDH_USER) U1.
    DATA lt_user TYPE STANDARD TABLE OF zdh_user WITH EMPTY KEY.
    lt_user = VALUE #( ( uname = 'HANK' org_id = c_u1 ) ).
    go_env->insert_test_data( lt_user ).
    cl_abap_unit_assert=>assert_equals( act = names( resolve( iv_assign = 'prev' iv_org = c_u2 iv_prev = 'HANK' ) )
                                        exp = `UNITMGR` ).
  ENDMETHOD.
ENDCLASS.
