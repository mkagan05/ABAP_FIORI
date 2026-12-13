CLASS ltcl_check DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS check_no_levels_160 FOR TESTING.
    METHODS check_empty_name_161 FOR TESTING.
    METHODS check_unknown_placeholder_162 FOR TESTING.
    METHODS check_upper_placeholder_ok FOR TESTING.
    METHODS check_unknown_sub_type_163 FOR TESTING.
    METHODS check_duplicate_subfolder_164 FOR TESTING.
ENDCLASS.

CLASS ltcl_check IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_DTYPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_type = VALUE #( ( doctype = 'ZFI_INV' ) ( doctype = 'ZLG_CTR' ) ).
    go_env->insert_test_data( lt_type ).
  ENDMETHOD.

  METHOD check_no_levels_160.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_issues ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-msgno exp = '160' ).
  ENDMETHOD.

  METHOD check_empty_name_161.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #( ( seq = 1 name = `` pattern = `Arşiv` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-msgno exp = '161' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-level exp = 1 ).
  ENDMETHOD.

  METHOD check_unknown_placeholder_162.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #( ( seq = 1 name = `İl` pattern = `{Şehir}` meta = `İl;Bölge` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_issues ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-msgno exp = '162' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-v1 exp = `Şehir` ).
  ENDMETHOD.

  METHOD check_upper_placeholder_ok.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #(
      ( seq = 1 name = `Şirket` pattern = `{Şirket adı} ({Şirket kodu})` meta = `Şirket kodu;Şirket adı` )
      ( seq = 2 name = `İl` pattern = `{İl} · {Şirket kodu}` meta = `İl` ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_issues ).
  ENDMETHOD.

  METHOD check_unknown_sub_type_163.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #(
      ( seq = 1 name = `Sözleşme` pattern = `{No}` meta = `No`
        auto_sub = `[{"name":"Faturalar","types":["ZFI_INV","ZXX_NONE"]}]` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_issues ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-msgno exp = '163' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-v1 exp = `ZXX_NONE` ).
  ENDMETHOD.

  METHOD check_duplicate_subfolder_164.
    DATA(lt_issues) = zcl_dh_cab_tpl=>check( VALUE #(
      ( seq = 1 name = `Proje` pattern = `{Kod}` meta = `Kod`
        auto_sub = `[{"name":"Çizimler","types":[]},{"name":"Çizimler","types":[]}]` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-msgno exp = '164' ).
    cl_abap_unit_assert=>assert_equals( act = lt_issues[ 1 ]-v1 exp = `Çizimler` ).
  ENDMETHOD.
ENDCLASS.
