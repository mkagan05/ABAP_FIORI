CLASS ltcl_doctype_text DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: tt_t002  TYPE STANDARD TABLE OF t002 WITH EMPTY KEY,
           tt_pref  TYPE STANDARD TABLE OF zdh_user_pref WITH EMPTY KEY,
           tt_dtype TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY,
           tt_text  TYPE STANDARD TABLE OF zdh_dtypet WITH EMPTY KEY.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_texts IMPORTING it_text TYPE tt_text.
    METHODS read_text RETURNING VALUE(rv) TYPE zdh_text.
    METHODS user_pref_uz_returns_uz_text FOR TESTING.
    METHODS missing_uz_falls_back_en FOR TESTING.
    METHODS missing_all_returns_techname FOR TESTING.
    "! T002'deki öteki diller (ve istemciler) satırı çoğaltmaz: tür başına tek satır.
    METHODS one_row_per_type FOR TESTING.
ENDCLASS.

CLASS ltcl_doctype_text IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_DOCTYPETEXT'
                                              i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    DATA(lt_t002) = VALUE tt_t002( ( spras = sy-langu laiso = 'EN' ) ).
    DATA(lt_pref) = VALUE tt_pref( ( uname = sy-uname lang = 'uz' ) ).
    DATA(lt_dtype) = VALUE tt_dtype( ( doctype = 'INVOICE' active = abap_true ) ).
    go_env->insert_test_data( i_data = lt_t002 ).
    go_env->insert_test_data( i_data = lt_pref ).
    go_env->insert_test_data( i_data = lt_dtype ).
  ENDMETHOD.

  METHOD given_texts.
    go_env->insert_test_data( i_data = it_text ).
  ENDMETHOD.

  METHOD read_text.
    SELECT SINGLE text FROM zi_dh_doctypetext WHERE doctype = 'INVOICE' INTO @rv.
  ENDMETHOD.

  METHOD user_pref_uz_returns_uz_text.
    given_texts( VALUE #( doctype = 'INVOICE' ( lang = 'uz' text = 'Hisob-faktura' )
                                              ( lang = 'en' text = 'Invoice' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = read_text( ) exp = 'Hisob-faktura' ).
  ENDMETHOD.

  METHOD missing_uz_falls_back_en.
    given_texts( VALUE #( doctype = 'INVOICE' ( lang = 'en' text = 'Invoice' ) ( lang = 'tr' text = 'Fatura' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = read_text( ) exp = 'Invoice' ).
  ENDMETHOD.

  METHOD missing_all_returns_techname.
    cl_abap_unit_assert=>assert_equals( act = read_text( ) exp = 'INVOICE' ).
  ENDMETHOD.

  METHOD one_row_per_type.
    DATA(lv_other) = COND spras( WHEN sy-langu = 'Q' THEN 'W' ELSE 'Q' ).
    go_env->insert_test_data( i_data = VALUE tt_t002( ( spras = lv_other laiso = 'XX' ) ) ).
    SELECT COUNT(*) FROM zi_dh_doctypetext WHERE doctype = 'INVOICE' INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
  ENDMETHOD.
ENDCLASS.

"! ZI_DH_UserLang: tercih yoksa ZDH_CONFIG DEFAULT_LANG (ZCL_DH_LANGUAGE ile aynı sıra).
CLASS ltcl_user_lang DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: tt_t002 TYPE STANDARD TABLE OF t002 WITH EMPTY KEY,
           tt_pref TYPE STANDARD TABLE OF zdh_user_pref WITH EMPTY KEY,
           tt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    CLASS-DATA go_env TYPE REF TO if_cds_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS read_lang RETURNING VALUE(rv) TYPE zdh_lang.
    METHODS config_default_lang_no_pref FOR TESTING.
    METHODS pref_wins_over_config FOR TESTING.
ENDCLASS.

CLASS ltcl_user_lang IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_cds_test_environment=>create( i_for_entity = 'ZI_DH_USERLANG' i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    go_env->insert_test_data( i_data = VALUE tt_t002( ( spras = sy-langu laiso = 'EN' ) ) ).
    go_env->insert_test_data( i_data = VALUE tt_conf( ( conf_key = 'DEFAULT_LANG' conf_value = 'uz' ) ) ).
  ENDMETHOD.

  METHOD read_lang.
    SELECT SINGLE lang FROM zi_dh_userlang INTO @rv.
  ENDMETHOD.

  METHOD config_default_lang_no_pref.
    cl_abap_unit_assert=>assert_equals( act = read_lang( ) exp = 'uz' ).
  ENDMETHOD.

  METHOD pref_wins_over_config.
    go_env->insert_test_data( i_data = VALUE tt_pref( ( uname = sy-uname lang = 'ru' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = read_lang( ) exp = 'ru' ).
  ENDMETHOD.
ENDCLASS.
