CLASS ltcl_repo DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create_repo
      IMPORTING iv_kind    TYPE zdh_storage_kind
      EXPORTING ev_ok      TYPE abap_bool
                et_msgnos  TYPE string_table.
    METHODS db_storage_in_production_022 FOR TESTING.
    METHODS cs_storage_in_production_ok FOR TESTING.
ENDCLASS.

CLASS ltcl_repo IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_REPO' ) ( 'T000' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_t000 TYPE STANDARD TABLE OF t000 WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    lt_t000 = VALUE #( ( mandt = sy-mandt cccategory = 'P' ) ).
    go_env->insert_test_data( lt_t000 ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD create_repo.
    CLEAR: ev_ok, et_msgnos.
    MODIFY ENTITIES OF zr_dh_repo ENTITY Repo
      CREATE FIELDS ( RepoId StorageKind Active )
        WITH VALUE #( ( %cid = 'R' RepoId = 'T1' StorageKind = iv_kind Active = abap_true ) )
      FAILED DATA(ls_failed).
    IF ls_failed IS NOT INITIAL.
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_repo FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-repo INTO DATA(ls_r) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_r-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    ev_ok = xsdbool( ls_cf IS INITIAL ).
  ENDMETHOD.

  METHOD db_storage_in_production_022.
    create_repo( EXPORTING iv_kind = 'DB' IMPORTING ev_ok = DATA(lv_ok) et_msgnos = DATA(lt_msgnos) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `022` table = lt_msgnos ).
  ENDMETHOD.

  METHOD cs_storage_in_production_ok.
    create_repo( EXPORTING iv_kind = 'CS' IMPORTING ev_ok = DATA(lv_ok) ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
  ENDMETHOD.
ENDCLASS.
