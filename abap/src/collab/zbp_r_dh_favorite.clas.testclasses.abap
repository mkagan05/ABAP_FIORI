"! Favori (plan M3 Ruling 14): kişi yalnız kendi favorisini ekler.
CLASS ltcl_favorite DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS fav_only_own FOR TESTING.
ENDCLASS.

CLASS ltcl_favorite IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_FAV' ) ( 'ZR_DH_FAVORITE' ) ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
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

  METHOD fav_only_own.
    MODIFY ENTITIES OF zr_dh_favorite ENTITY Favorite
      CREATE FIELDS ( Uname DocId ) WITH VALUE #( ( %cid = 'X' Uname = 'OTHER' DocId = c_doc ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_favorite FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-favorite ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-favorite[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '040' ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    MODIFY ENTITIES OF zr_dh_favorite ENTITY Favorite
      CREATE FIELDS ( Uname DocId ) WITH VALUE #( ( %cid = 'M' Uname = sy-uname DocId = c_doc ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_favorite FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE @abap_true FROM zdh_fav WHERE uname = @sy-uname AND doc_id = @c_doc INTO @DATA(lv_saved).
    cl_abap_unit_assert=>assert_true( lv_saved ).
  ENDMETHOD.
ENDCLASS.
