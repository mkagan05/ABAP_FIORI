"! Sürüm etiketi (plan M4 Ruling 7): nihai adımlı akış sürerken ara sürüm v<son nihai>.<ara+1>,
"! değilse ana sürüm v<en büyük ana+1>.0; etiketsiz eski sürüm n, vn.0 sayılır.
CLASS ltcl_label DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS versions IMPORTING it TYPE string_table.
    METHODS final_flow IMPORTING iv_status TYPE zdh_wf_inst_status DEFAULT 'R'.
    METHODS major_when_no_final_flow FOR TESTING.
    METHODS first_interim_v0_1 FOR TESTING.
    METHODS interim_increments FOR TESTING.
    METHODS legacy_rows_without_label FOR TESTING.
    METHODS ended_flow_is_major FOR TESTING.
    METHODS after_final_interim_v1_1 FOR TESTING.
    METHODS file_kinds FOR TESTING.
    METHODS display_label_falls_back FOR TESTING.
ENDCLASS.

CLASS ltcl_label IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC_VER' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_STEP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD versions.
    " "etiket[:I][:L]" sırayla sürüm 1, 2, … olur; boş etiket eski satırdır.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lv_no TYPE i.
    LOOP AT it INTO DATA(lv_spec).
      lv_no += 1.
      SPLIT lv_spec AT ':' INTO TABLE DATA(lt_part).
      APPEND VALUE #( doc_id = c_doc ver_no = lv_no ver_label = VALUE #( lt_part[ 1 ] OPTIONAL )
                      is_interim = xsdbool( line_exists( lt_part[ table_line = `I` ] ) )
                      is_locked  = xsdbool( line_exists( lt_part[ table_line = `L` ] ) ) ) TO lt_ver.
    ENDLOOP.
    go_env->insert_test_data( lt_ver ).
  ENDMETHOD.

  METHOD final_flow.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    lt_inst = VALUE #( ( inst_id = '000000000000000000000000000000A1' flow_id = 'WF02' ver = 1
                         doc_id = c_doc status = iv_status ) ).
    lt_step = VALUE #( flow_id = 'WF02' ver = 1 ( step_id = 's1' kind = 'review' ) ( step_id = 's6' kind = 'final' ) ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_step ).
  ENDMETHOD.

  METHOD major_when_no_final_flow.
    versions( VALUE #( ( `v1.0` ) ( `v2.0` ) ) ).
    DATA(ls) = zcl_dh_version=>next_label( c_doc ).
    cl_abap_unit_assert=>assert_equals( act = ls-label exp = 'v3.0' ).
    cl_abap_unit_assert=>assert_false( ls-interim ).
  ENDMETHOD.

  METHOD first_interim_v0_1.
    versions( VALUE #( ( `v1.0` ) ) ).
    final_flow( ).
    DATA(ls) = zcl_dh_version=>next_label( c_doc ).
    cl_abap_unit_assert=>assert_equals( act = ls-label exp = 'v0.1' ).
    cl_abap_unit_assert=>assert_true( ls-interim ).
  ENDMETHOD.

  METHOD interim_increments.
    versions( VALUE #( ( `v1.0` ) ( `v0.1:I` ) ( `v0.2:I` ) ( `v0.3:I` ) ( `v0.4:I` ) ) ).
    final_flow( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>next_label( c_doc )-label exp = 'v0.5' ).
  ENDMETHOD.

  METHOD legacy_rows_without_label.
    versions( VALUE #( ( `` ) ( `` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>next_label( c_doc )-label exp = 'v3.0' ).
  ENDMETHOD.

  METHOD ended_flow_is_major.
    versions( VALUE #( ( `v1.0` ) ( `v0.1:I` ) ) ).
    final_flow( 'C' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>next_label( c_doc )-label exp = 'v2.0' ).
  ENDMETHOD.

  METHOD file_kinds.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `Sözleşme.DOCX` ) exp = 'DOCX' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `a.xlsx` ) exp = 'XLSX' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `a.pptx` ) exp = 'PPTX' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `a.pdf` ) exp = 'PDF' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `scan.TIFF` ) exp = 'IMAGE' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `foto.jpeg` ) exp = 'IMAGE' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `plan.dwg` ) exp = 'OTHER' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>file_kind( `adsiz` ) exp = 'OTHER' ).
  ENDMETHOD.

  METHOD display_label_falls_back.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>display_label( iv_label = '' iv_ver = 3 ) exp = 'v3' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>display_label( iv_label = 'v0.4' iv_ver = 5 ) exp = 'v0.4' ).
  ENDMETHOD.

  METHOD after_final_interim_v1_1.
    versions( VALUE #( ( `v0.1:I` ) ( `v1.0:L` ) ) ).
    final_flow( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>next_label( c_doc )-label exp = 'v1.1' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>final_label( c_doc ) exp = 'v2.0' ).
  ENDMETHOD.
ENDCLASS.

"! Sunucu tarafı sürüm yazımı (write): eşzamanlı yazımda depoda sahipsiz içerik kalmaz.
CLASS ltd_store DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
    DATA mt_deleted TYPE string_table.
ENDCLASS.

CLASS ltd_store IMPLEMENTATION.
  METHOD zif_dh_storage~create.
    rv_storage_id = `S1`.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    CLEAR rv_content.
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    APPEND iv_storage_id TO mt_deleted.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_write DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D2'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS teardown.
    METHODS conflict_removes_stored FOR TESTING.
ENDCLASS.

CLASS ltcl_write IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_storage_factory=>clear_test_doubles( ).
  ENDMETHOD.

  METHOD conflict_removes_stored.
    " Eşzamanlı bir yazım sürüm 2'yi almış (belge hâlâ 1 gösteriyor): yazılamayan sürümün az önce depoya
    " konan içeriği geri silinir, belge ilerlemez, 133 döner.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'CONTRACT' cur_ver = 1 ) ).
    lt_ver = VALUE #( doc_id = c_doc repo_id = 'R1' ( ver_no = 1 ) ( ver_no = 2 ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    DATA(lo_store) = NEW ltd_store( ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'R1' io_storage = lo_store ).
    TRY.
        zcl_dh_version=>write( iv_doc = c_doc iv_file_name = `a.docx` iv_content = 'CAFE'
                               iv_user = sy-uname iv_now = 20260101000000 ).
        cl_abap_unit_assert=>fail( `133 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '133' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = lo_store->mt_deleted exp = VALUE string_table( ( `S1` ) ) ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @c_doc INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 1 ).
  ENDMETHOD.
ENDCLASS.
