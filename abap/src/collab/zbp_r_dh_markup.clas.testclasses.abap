"! İşaret davranışı (plan M4 Ruling 1, Review Focus 3): belgeyi gören ekler, yalnız sahibi değiştirir,
"! sahibi ya da yönetici siler.
CLASS ltcl_markup_bo DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    " 7.57: yöntem parametresi RESPONSE FOR … ile doğrudan tiplenemez.
    TYPES ty_reported TYPE RESPONSE FOR REPORTED LATE zr_dh_markup.
    CONSTANTS: c_doc   TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_hide  TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_bobs  TYPE zdh_uuid VALUE '000000000000000000000000000000E9'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create
      IMPORTING iv_doc      TYPE zdh_uuid DEFAULT c_doc
                iv_geom     TYPE string DEFAULT `{"x":0.1,"y":0.1,"w":0.2,"h":0.05}`
      RETURNING VALUE(rs)   TYPE ty_reported.
    METHODS msgno
      IMPORTING is_reported TYPE ty_reported
      RETURNING VALUE(rv)   TYPE symsgno.
    METHODS create_sets_author FOR TESTING.
    METHODS invisible_doc_create_040 FOR TESTING.
    METHODS invalid_geom_130 FOR TESTING.
    METHODS owner_updates_text FOR TESTING.
    METHODS update_other_131 FOR TESTING.
    METHODS delete_other_131 FOR TESTING.
    METHODS admin_deletes_other FOR TESTING.
ENDCLASS.

CLASS ltcl_markup_bo IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_MARKUP' ) ( 'ZR_DH_MARKUP' ) ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_mark TYPE STANDARD TABLE OF zdh_markup WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( doctype = 'ZFI_INV' status = 'A' cur_ver = 1
                      ( doc_id = c_doc title = 'Fatura 4711' ) ( doc_id = c_hide title = 'Gizli' ) ).
    lt_vis = VALUE #( docid = c_doc ( uname = sy-uname ) ( uname = 'BOB' ) ).
    lt_mark = VALUE #( ( mark_id = c_bobs doc_id = c_doc ver_no = 1 page_no = 1 kind = 'N' geom = `{"x":0.5,"y":0.5}`
                         color = '#FFD400' text = `Bob'un notu` created_by = 'BOB' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_mark ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD create.
    MODIFY ENTITIES OF zr_dh_markup ENTITY Markup
      CREATE FIELDS ( DocId VerNo PageNo Kind Geom Color )
      WITH VALUE #( ( %cid = 'M1' DocId = iv_doc VerNo = 1 PageNo = 1 Kind = 'H' Geom = iv_geom Color = '#FFD400' ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_markup FAILED DATA(ls_failed) REPORTED rs.
    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD msgno.
    LOOP AT is_reported-markup INTO DATA(ls_rep) WHERE %msg IS BOUND.
      DATA(lo_msg) = CAST if_t100_message( ls_rep-%msg ).
      rv = lo_msg->t100key-msgno.
      RETURN.
    ENDLOOP.
  ENDMETHOD.

  METHOD create_sets_author.
    cl_abap_unit_assert=>assert_initial( create( )-markup ).
    SELECT SINGLE created_by, created_at FROM zdh_markup WHERE doc_id = @c_doc AND kind = 'H' INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-created_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_not_initial( ls_row-created_at ).
  ENDMETHOD.

  METHOD invisible_doc_create_040.
    cl_abap_unit_assert=>assert_equals( act = msgno( create( iv_doc = c_hide ) ) exp = '040' ).
    SELECT COUNT(*) FROM zdh_markup WHERE doc_id = @c_hide INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 0 ).
  ENDMETHOD.

  METHOD invalid_geom_130.
    cl_abap_unit_assert=>assert_equals( act = msgno( create( iv_geom = `{"x":2,"y":0,"w":0.1,"h":0.1}` ) ) exp = '130' ).
  ENDMETHOD.

  METHOD owner_updates_text.
    create( ).
    SELECT SINGLE mark_id FROM zdh_markup WHERE doc_id = @c_doc AND kind = 'H' INTO @DATA(lv_id).
    MODIFY ENTITIES OF zr_dh_markup ENTITY Markup
      UPDATE FIELDS ( Text ) WITH VALUE #( ( MarkId = lv_id Text = `KDV tutarı kontrol edilsin` ) )
      FAILED DATA(ls_failed).
    COMMIT ENTITIES.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE text FROM zdh_markup WHERE mark_id = @lv_id INTO @DATA(lv_text).
    cl_abap_unit_assert=>assert_equals( act = lv_text exp = `KDV tutarı kontrol edilsin` ).
  ENDMETHOD.

  METHOD update_other_131.
    " Yönetici bile başkasının işaretini değiştiremez (yalnız silebilir).
    zcl_dh_auth=>set_admin_double( abap_true ).
    MODIFY ENTITIES OF zr_dh_markup ENTITY Markup
      UPDATE FIELDS ( Text ) WITH VALUE #( ( MarkId = c_bobs Text = `değişti` ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-markup ).
    DATA(lo_msg) = CAST if_t100_message( ls_reported-markup[ 1 ]-%msg ).
    cl_abap_unit_assert=>assert_equals( act = lo_msg->t100key-msgno exp = '131' ).
  ENDMETHOD.

  METHOD delete_other_131.
    MODIFY ENTITIES OF zr_dh_markup ENTITY Markup
      DELETE FROM VALUE #( ( MarkId = c_bobs ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-markup ).
    DATA(lo_msg) = CAST if_t100_message( ls_reported-markup[ 1 ]-%msg ).
    cl_abap_unit_assert=>assert_equals( act = lo_msg->t100key-msgno exp = '131' ).
  ENDMETHOD.

  METHOD admin_deletes_other.
    zcl_dh_auth=>set_admin_double( abap_true ).
    MODIFY ENTITIES OF zr_dh_markup ENTITY Markup
      DELETE FROM VALUE #( ( MarkId = c_bobs ) ) FAILED DATA(ls_failed).
    COMMIT ENTITIES.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT COUNT(*) FROM zdh_markup WHERE mark_id = @c_bobs INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 0 ).
  ENDMETHOD.
ENDCLASS.
