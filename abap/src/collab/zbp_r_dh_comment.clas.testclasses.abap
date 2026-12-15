"! Yorum (plan M3 Ruling 15): yazan oturum kullanıcısı; boş yorum 109; bahsedilene bildirim.
CLASS ltcl_comment DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    " 7.57: yöntem parametresi RESPONSE FOR … ile doğrudan tiplenemez.
    TYPES ty_reported TYPE RESPONSE FOR REPORTED LATE zr_dh_comment.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create
      IMPORTING iv_text     TYPE string
                iv_mentions TYPE string OPTIONAL
      RETURNING VALUE(rs)   TYPE ty_reported.
    METHODS comment_notifies_mention FOR TESTING.
    METHODS comment_empty_109 FOR TESTING.
ENDCLASS.

CLASS ltcl_comment IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_COMMENT' ) ( 'ZR_DH_COMMENT' ) ( 'ZDH_NOTIF' ) ( 'ZDH_DOC' ) ( 'ZDH_FOLLOW' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc title = 'Fatura 4711' doctype = 'ZFI_INV' status = 'A' ) ).
    lt_vis = VALUE #( docid = c_doc ( uname = sy-uname ) ( uname = 'BOB' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD create.
    MODIFY ENTITIES OF zr_dh_comment ENTITY Comment
      CREATE FIELDS ( DocId Text Mentions )
      WITH VALUE #( ( %cid = 'C1' DocId = c_doc Text = iv_text Mentions = iv_mentions ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_comment FAILED DATA(ls_failed) REPORTED rs.
    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD comment_notifies_mention.
    DATA(ls_reported) = create( iv_text = `@Bob tutarı kontrol eder misin?` iv_mentions = `BOB` ).
    cl_abap_unit_assert=>assert_initial( ls_reported-comment ).
    SELECT SINGLE uname, text FROM zdh_comment WHERE doc_id = @c_doc INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-uname exp = sy-uname msg = 'Yazan sunucuda doldurulur' ).
    SELECT SINGLE kind FROM zdh_notif WHERE uname = 'BOB' INTO @DATA(lv_kind).
    cl_abap_unit_assert=>assert_equals( act = lv_kind exp = 'MENTION' ).
  ENDMETHOD.

  METHOD comment_empty_109.
    DATA(ls_reported) = create( `   ` ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-comment[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '109' ).
    SELECT COUNT(*) FROM zdh_comment INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 0 ).
  ENDMETHOD.
ENDCLASS.
