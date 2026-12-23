"! Takip (plan M3 Ruling 14): kişi yalnız kendi adına, yalnız belge (D) ya da klasör (F) takip eder.
CLASS ltcl_follow DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS follow
      IMPORTING iv_user       TYPE syuname
                iv_kind       TYPE zdh_follow-obj_kind DEFAULT 'D'
      RETURNING VALUE(rv_msg) TYPE symsgno.
    METHODS follow_only_own FOR TESTING.
    METHODS follow_kind_d_or_f FOR TESTING.
ENDCLASS.

CLASS ltcl_follow IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FOLLOW' ) ( 'ZR_DH_FOLLOW' ) ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc title = 'Fatura' status = 'A' ) ).
    lt_vis = VALUE #( ( docid = c_doc uname = sy-uname ) ( docid = c_doc uname = 'OTHER' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD follow.
    MODIFY ENTITIES OF zr_dh_follow ENTITY Follow
      CREATE FIELDS ( Uname ObjKind ObjId )
      WITH VALUE #( ( %cid = 'F' Uname = iv_user ObjKind = iv_kind ObjId = c_doc ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_follow FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    IF ls_failed IS NOT INITIAL.
      rv_msg = ls_reported-follow[ 1 ]-%msg->if_t100_message~t100key-msgno.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD follow_only_own.
    cl_abap_unit_assert=>assert_equals( act = follow( 'OTHER' ) exp = '040' ).
    cl_abap_unit_assert=>assert_initial( follow( sy-uname ) ).
    SELECT COUNT(*) FROM zdh_follow WHERE uname = @sy-uname INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
  ENDMETHOD.

  METHOD follow_kind_d_or_f.
    cl_abap_unit_assert=>assert_equals( act = follow( iv_user = sy-uname iv_kind = 'X' ) exp = '040' ).
  ENDMETHOD.
ENDCLASS.
