CLASS ltcl_folder DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_parent TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_child  TYPE zdh_uuid VALUE '000000000000000000000000000000F2',
               c_missing TYPE zdh_uuid VALUE '000000000000000000000000000000FF',
               c_doc    TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS folder_delete_nonempty_fails FOR TESTING.
    METHODS folder_move_into_child_fails FOR TESTING.
    METHODS move_missing_target_fails FOR TESTING.
    METHODS create_with_acl_writes_eff FOR TESTING.
ENDCLASS.

CLASS ltcl_folder IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FOLDER' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDERT' ) ( 'ZDH_FOLDER_DOC' ) ( 'ZDH_FOLDER_EFF' )
      ( 'ZDH_ROLE' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    lt_folder = VALUE #( ( folder_id = c_parent code = 'P' )
                         ( folder_id = c_child parent_id = c_parent code = 'C' ) ).
    go_env->insert_test_data( lt_folder ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD folder_delete_nonempty_fails.
    DATA lt_fd TYPE STANDARD TABLE OF zdh_folder_doc WITH EMPTY KEY.
    lt_fd = VALUE #( ( folder_id = c_child doc_id = c_doc ) ).
    go_env->insert_test_data( lt_fd ).

    MODIFY ENTITIES OF zr_dh_folder ENTITY Folder
      DELETE FROM VALUE #( ( FolderId = c_child ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_not_initial( ls_failed-folder ).
    cl_abap_unit_assert=>assert_equals(
      act = CAST if_t100_message( ls_reported-folder[ 1 ]-%msg )->t100key-msgno exp = '041' ).
  ENDMETHOD.

  METHOD folder_move_into_child_fails.
    MODIFY ENTITIES OF zr_dh_folder ENTITY Folder
      EXECUTE move FROM VALUE #( ( FolderId = c_parent %param-NewParent = c_child ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_not_initial( ls_failed-folder ).
    cl_abap_unit_assert=>assert_equals(
      act = CAST if_t100_message( ls_reported-folder[ 1 ]-%msg )->t100key-msgno exp = '043' ).
  ENDMETHOD.

  METHOD move_missing_target_fails.
    " Olmayan üst klasöre taşıma reddedilir (klasör ağaçtan kopmasın).
    MODIFY ENTITIES OF zr_dh_folder ENTITY Folder
      EXECUTE move FROM VALUE #( ( FolderId = c_child %param-NewParent = c_missing ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_not_initial( ls_failed-folder ).
    cl_abap_unit_assert=>assert_equals(
      act = CAST if_t100_message( ls_reported-folder[ 1 ]-%msg )->t100key-msgno exp = '043' ).
  ENDMETHOD.

  METHOD create_with_acl_writes_eff.
    MODIFY ENTITIES OF zr_dh_folder ENTITY Folder
      CREATE FIELDS ( ParentId Code ) WITH VALUE #( ( %cid = 'N' ParentId = c_parent Code = 'NEW' ) )
      CREATE BY \_FolderAcl FIELDS ( PrincipalKind Principal Effect Inherit )
        WITH VALUE #( ( %cid_ref = 'N' %target = VALUE #( ( %cid = 'A' PrincipalKind = 'R' Principal = 'CLERK'
                                                          Effect = 'D' Inherit = abap_true ) ) ) )
      MAPPED DATA(ls_mapped) FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_folder FAILED DATA(ls_commit_failed).
    cl_abap_unit_assert=>assert_initial( ls_commit_failed ).

    DATA(lv_new) = ls_mapped-folder[ 1 ]-FolderId.
    SELECT SINGLE parent_id FROM zdh_folder WHERE folder_id = @lv_new INTO @DATA(lv_parent).
    cl_abap_unit_assert=>assert_equals( act = lv_parent exp = c_parent ).
    SELECT SINGLE blocked FROM zdh_folder_eff
      WHERE folder_id = @lv_new AND principal_kind = 'R' AND principal = 'CLERK'
      INTO @DATA(lv_blocked).
    cl_abap_unit_assert=>assert_equals( act = lv_blocked exp = abap_true ).
    " Erişim kuralı değişikliği denetlenir (kim, hangi klasöre, hangi kural).
    SELECT COUNT(*) FROM zdh_audit
      WHERE obj_type = 'CFG' AND action = 'CREATE' AND obj_id = @lv_new AND detail LIKE 'FolderAcl %'
      INTO @DATA(lv_acl_logs).
    cl_abap_unit_assert=>assert_equals( act = lv_acl_logs exp = 1 ).
  ENDMETHOD.
ENDCLASS.
