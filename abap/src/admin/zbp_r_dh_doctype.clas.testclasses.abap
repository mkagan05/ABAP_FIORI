CLASS ltcl_doctype DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! INVOICE2 türünü bir indeks alanıyla oluşturur ve kaydeder; mesaj numaralarını döner.
    METHODS create_type
      IMPORTING iv_vlist  TYPE zdh_vlist_id
      EXPORTING ev_ok     TYPE abap_bool
                et_msgnos TYPE string_table.
    METHODS doctype_field_vlist_must_exist FOR TESTING.
    METHODS doctype_field_known_vlist_ok FOR TESTING.
    METHODS non_admin_cannot_change_040 FOR TESTING.
    METHODS config_change_is_audited FOR TESTING.
ENDCLASS.

CLASS ltcl_doctype IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DTYPE' ) ( 'ZDH_DTFLD' ) ( 'ZDH_DUPKEY' ) ( 'ZDH_DTYPET' ) ( 'ZDH_DTFLDT' )
      ( 'ZDH_REPO' ) ( 'ZDH_VLIST' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    DATA lt_vlist TYPE STANDARD TABLE OF zdh_vlist WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    lt_repo = VALUE #( ( repo_id = 'CS' storage_kind = 'CS' active = abap_true ) ).
    lt_vlist = VALUE #( ( vlist = 'CITIES' ) ).
    go_env->insert_test_data( lt_repo ).
    go_env->insert_test_data( lt_vlist ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD create_type.
    CLEAR: ev_ok, et_msgnos.
    MODIFY ENTITIES OF zr_dh_doctype
      ENTITY DocType
        CREATE FIELDS ( Doctype RepoId Active ) WITH VALUE #( ( %cid = 'T' Doctype = 'INVOICE2' RepoId = 'CS'
                                                                Active = abap_true ) )
        CREATE BY \_DocTypeField FIELDS ( Fieldname Ftype Flen Vlist )
          WITH VALUE #( ( %cid_ref = 'T' %target = VALUE #( ( %cid = 'F' Fieldname = 'CITY' Ftype = 'C'
                                                              Flen = 60 Vlist = iv_vlist ) ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    LOOP AT ls_reported-doctype INTO DATA(ls_rd) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rd-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    IF ls_failed IS NOT INITIAL.
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_doctype FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-doctypefield INTO DATA(ls_rf) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rf-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    LOOP AT ls_cr-doctype INTO DATA(ls_rt) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rt-%msg )->t100key-msgno TO et_msgnos.
    ENDLOOP.
    ev_ok = xsdbool( ls_cf IS INITIAL ).
  ENDMETHOD.

  METHOD doctype_field_vlist_must_exist.
    create_type( EXPORTING iv_vlist = 'NOPE' IMPORTING ev_ok = DATA(lv_ok) et_msgnos = DATA(lt_msgnos) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `044` table = lt_msgnos ).
  ENDMETHOD.

  METHOD doctype_field_known_vlist_ok.
    create_type( EXPORTING iv_vlist = 'CITIES' IMPORTING ev_ok = DATA(lv_ok) ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    SELECT SINGLE vlist FROM zdh_dtfld WHERE doctype = 'INVOICE2' AND fieldname = 'CITY' INTO @DATA(lv_vlist).
    cl_abap_unit_assert=>assert_equals( act = lv_vlist exp = 'CITIES' ).
  ENDMETHOD.

  METHOD non_admin_cannot_change_040.
    zcl_dh_auth=>set_admin_double( abap_false ).
    create_type( EXPORTING iv_vlist = 'CITIES' IMPORTING ev_ok = DATA(lv_ok) et_msgnos = DATA(lt_msgnos) ).
    cl_abap_unit_assert=>assert_false( lv_ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `040` table = lt_msgnos ).
  ENDMETHOD.

  METHOD config_change_is_audited.
    " Yönetim değişiklikleri denetim günlüğüne: nesne türü CFG, ayrıntıda varlık ve anahtar.
    DATA lv_ok TYPE abap_bool.
    DATA lt_msgnos TYPE string_table.
    create_type( EXPORTING iv_vlist = '' IMPORTING ev_ok = lv_ok et_msgnos = lt_msgnos ).
    cl_abap_unit_assert=>assert_true( lv_ok ).
    SELECT detail FROM zdh_audit WHERE obj_type = 'CFG' AND action = 'CREATE' INTO TABLE @DATA(lt_rows).
    DATA(lt_detail) = VALUE string_table( FOR ls_row IN lt_rows ( CONV string( ls_row-detail ) ) ).
    cl_abap_unit_assert=>assert_table_contains( line = `DocType INVOICE2` table = lt_detail ).
    cl_abap_unit_assert=>assert_table_contains( line = `DocTypeField INVOICE2/CITY` table = lt_detail ).
  ENDMETHOD.
ENDCLASS.
